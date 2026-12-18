-- 2026-12-17 · Confirmación de llegada del cliente + reagenda por WhatsApp + regla de salida
--
-- Flujo de confirmación de jornada:
--   1. El transportista escanea su jornada en bodega (ts_delivery_scans, phase 'carga').
--   2. A las 07:00 (mañana) / 12:00 (tarde) el cron envía a cada cliente de la jornada
--      un mensaje interactivo con dos opciones (solo una):
--        · «Confirmo que sí llegaré»
--        · «No podré asistir, quiero reagendar»
--   3. El webhook de WhatsApp registra la respuesta:
--        confirmado -> ts_orders.client_confirm = 'confirmado'
--        no_asiste  -> ts_orders.client_confirm = 'no_asiste' + se ofrece reagenda
--   4. La reagenda es obligatoria y solo al siguiente día de entrega (miércoles/sábado)
--      con cupo disponible en el punto de la jornada; si está saturado, el inmediato después.
--   5. Regla de salida: si >= 1 cliente confirma, el transportista sale; si nadie
--      responde, no sale a repartir esa jornada.
--   6. Al salir de verdad, se envía el mensaje «ya va en camino» (plantilla en_camino).

-- ---------------------------------------------------------------------------
-- 1. Estado de confirmación del cliente en el pedido
-- ---------------------------------------------------------------------------
alter table public.ts_orders
  add column if not exists client_confirm text,
  add column if not exists client_confirmed_at timestamptz;

alter table public.ts_orders
  drop constraint if exists ts_orders_client_confirm_check;

alter table public.ts_orders
  add constraint ts_orders_client_confirm_check
  check (client_confirm is null or client_confirm in ('confirmado','no_asiste'));

-- ---------------------------------------------------------------------------
-- 2. Registrar la respuesta del cliente (lo llama el webhook con service role)
-- ---------------------------------------------------------------------------
drop function if exists public.ts_client_confirm(uuid, text);

create or replace function public.ts_client_confirm(
  p_order_id uuid,
  p_respuesta text
) returns jsonb
language plpgsql security definer set search_path to 'public','pg_temp'
as $$
declare
  v_order ts_orders;
  v_resp text := lower(trim(coalesce(p_respuesta,'')));
begin
  if v_resp not in ('confirmado','no_asiste') then
    raise exception 'Respuesta inválida: usa confirmado o no_asiste';
  end if;

  select * into v_order from ts_orders where id = p_order_id for update;
  if not found then raise exception 'Pedido no encontrado'; end if;
  if v_order.status in ('entregado','cancelado','reembolsado','devuelto') then
    raise exception 'El pedido ya está cerrado';
  end if;

  update ts_orders set
    client_confirm = v_resp,
    client_confirmed_at = now(),
    updated_at = now()
  where id = p_order_id;

  insert into ts_order_events (order_id, from_status, to_status, note, user_id)
  values (p_order_id, v_order.status, v_order.status,
          case when v_resp = 'confirmado'
               then 'Cliente confirmó asistencia (WhatsApp)'
               else 'Cliente avisó que no podrá asistir (WhatsApp)' end,
          null);

  return jsonb_build_object('ok', true, 'code', v_order.code, 'respuesta', v_resp);
end $$;

-- Solo el webhook (service role) debe llamarla; no se expone a anon/authenticated.
revoke execute on function public.ts_client_confirm(uuid, text) from public;

-- ---------------------------------------------------------------------------
-- 3. Resumen de la jornada para el portal del transportista (regla de salida)
-- ---------------------------------------------------------------------------
drop function if exists public.ts_jornada_resumen(uuid, date, text);

create or replace function public.ts_jornada_resumen(
  p_courier_id uuid,
  p_fecha date,
  p_bloque text default null
) returns jsonb
language plpgsql stable security definer set search_path to 'public','pg_temp'
as $$
declare
  v_total int; v_conf int; v_no int; v_sin int;
begin
  select
    count(*),
    count(*) filter (where o.client_confirm = 'confirmado'),
    count(*) filter (where o.client_confirm = 'no_asiste'),
    count(*) filter (where o.client_confirm is null)
  into v_total, v_conf, v_no, v_sin
  from ts_orders o
  join ts_delivery_slots s on s.id = o.slot_id
  where o.courier_id = p_courier_id
    and s.slot_date = p_fecha
    and (p_bloque is null or ts_slot_block(s.start_time) = p_bloque)
    and o.status not in ('cancelado','reembolsado','devuelto');

  return jsonb_build_object(
    'courier_id', p_courier_id,
    'fecha', p_fecha,
    'bloque', p_bloque,
    'total', coalesce(v_total, 0),
    'confirmados', coalesce(v_conf, 0),
    'no_asisten', coalesce(v_no, 0),
    'sin_responder', coalesce(v_sin, 0),
    'decision', case when coalesce(v_conf, 0) >= 1 then 'sale' else 'no_sale' end
  );
end $$;

grant execute on function public.ts_jornada_resumen(uuid, date, text) to authenticated;

-- ---------------------------------------------------------------------------
-- 4. Slots con cupo para reagenda desde WhatsApp (siguiente día de entrega)
-- ---------------------------------------------------------------------------
drop function if exists public.ts_slots_reagenda_wa(uuid);

create or replace function public.ts_slots_reagenda_wa(p_order_id uuid)
returns jsonb
language plpgsql security definer set search_path to 'public','pg_temp'
as $$
declare
  v_order ts_orders;
  v_hoy date := (now() at time zone 'America/El_Salvador')::date;
  v_punto uuid;
begin
  select * into v_order from ts_orders where id = p_order_id;
  if not found then raise exception 'Pedido no encontrado'; end if;

  select point_id into v_punto from ts_delivery_slots where id = v_order.slot_id;
  if v_punto is null then v_punto := v_order.pickup_point_id; end if;

  perform ts_generate_slots(35);

  return coalesce((
    select jsonb_agg(x) from (
      select jsonb_build_object(
        'id', s.id,
        'date', s.slot_date,
        'start', to_char(s.start_time,'HH24:MI'),
        'end', to_char(s.end_time,'HH24:MI'),
        'left', s.capacity - s.booked,
        'point_id', s.point_id,
        'point_name', p.name,
        'block', ts_slot_block(s.start_time)
      ) as x
      from ts_delivery_slots s
      join ts_pickup_points p on p.id = s.point_id
      left join ts_journey_locks() f
        on f.slot_date = s.slot_date and f.bloque = ts_slot_block(s.start_time)
      where s.booked < s.capacity and p.active
        and s.point_id = v_punto
        and s.slot_date > v_hoy
        and s.slot_date in (select ts_next_delivery_days(4))
        and (f.point_id is null or f.point_id = v_punto)
      order by s.slot_date, s.start_time
      limit 8
    ) t
  ), '[]'::jsonb);
end $$;

revoke execute on function public.ts_slots_reagenda_wa(uuid) from public;

-- ---------------------------------------------------------------------------
-- 5. Reagendar desde WhatsApp (service role, obligatoria por «no podré asistir»)
-- ---------------------------------------------------------------------------
drop function if exists public.ts_reschedule_from_wa(uuid, uuid);

create or replace function public.ts_reschedule_from_wa(
  p_order_id uuid,
  p_slot_id uuid
) returns jsonb
language plpgsql security definer set search_path to 'public','pg_temp'
as $$
declare
  v_order ts_orders;
  v_slot ts_delivery_slots;
begin
  select * into v_order from ts_orders where id = p_order_id for update;
  if not found then raise exception 'Pedido no encontrado'; end if;
  if v_order.status in ('entregado','cancelado','reembolsado','devuelto') then
    raise exception 'El pedido ya está cerrado';
  end if;

  -- valida existencia, cupo libre y la regla del punto (excluyendo este pedido)
  v_slot := ts_assert_slot_free(p_slot_id, p_order_id);

  select * into v_slot from ts_delivery_slots where id = p_slot_id for update;
  if v_slot.booked >= v_slot.capacity then
    raise exception 'Esa franja ya se ocupó, elige otra';
  end if;

  if v_order.slot_id is not null and v_order.slot_id <> p_slot_id then
    update ts_delivery_slots set booked = greatest(booked - 1, 0) where id = v_order.slot_id;
  end if;
  if v_order.slot_id is distinct from p_slot_id then
    update ts_delivery_slots set booked = booked + 1 where id = p_slot_id;
  end if;

  update ts_orders set
    slot_id = p_slot_id,
    pickup_point_id = v_slot.point_id,
    fulfillment = 'retiro',
    client_confirm = null,
    client_confirmed_at = null,
    reschedule_count = reschedule_count + 1,
    reschedule_reason = 'no_asiste_whatsapp',
    pickup_confirmed_at = null,
    updated_at = now()
  where id = p_order_id returning * into v_order;

  perform ts_apply_self_courier(v_order.id);

  insert into ts_order_events (order_id, from_status, to_status, note, user_id)
  values (p_order_id, v_order.status, v_order.status,
          'Reagendado por WhatsApp: ' || v_slot.slot_date || ' ' || to_char(v_slot.start_time,'HH24:MI'),
          null);

  return jsonb_build_object(
    'ok', true,
    'code', v_order.code,
    'fecha', v_slot.slot_date,
    'hora', to_char(v_slot.start_time,'HH24:MI'),
    'punto', (select name from ts_pickup_points where id = v_slot.point_id)
  );
end $$;

revoke execute on function public.ts_reschedule_from_wa(uuid, uuid) from public;

-- ---------------------------------------------------------------------------
-- 6. Disparar avisos de confirmación a la jornada del día (lo llama el cron)
-- ---------------------------------------------------------------------------
drop function if exists public.ts_wa_confirmaciones(text);

create or replace function public.ts_wa_confirmaciones(p_bloque text default null)
returns integer
language plpgsql security definer set search_path to 'public','pg_temp'
as $$
declare
  r record;
  v_enviados int := 0;
begin
  for r in
    select distinct o.id
    from ts_orders o
    join ts_delivery_slots s on s.id = o.slot_id
    where s.slot_date = (now() at time zone 'America/El_Salvador')::date
      and (p_bloque is null or ts_slot_block(s.start_time) = p_bloque)
      and o.status in ('listo','en_ruta')
      and o.courier_id is not null
      -- el transportista ya registró/escaneó el pedido en bodega
      and exists (select 1 from ts_delivery_scans d where d.order_id = o.id and d.phase = 'carga')
      and not exists (select 1 from ts_outbound_messages m
                       where m.order_id = o.id and m.template = 'confirmacion'
                         and m.created_at::date = current_date)
  loop
    perform public.ts_wa_aviso(r.id, 'confirmacion');
    v_enviados := v_enviados + 1;
  end loop;
  return v_enviados;
end $$;

revoke execute on function public.ts_wa_confirmaciones(text) from public;
