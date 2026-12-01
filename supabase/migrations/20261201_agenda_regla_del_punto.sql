-- 2026-12-01 · Agenda con regla del punto
--
-- Regla de negocio: el PRIMERO que agenda una franja (mañana o tarde) de un
-- dia de reparto fija el punto de entrega de esa franja ese dia. Los demas
-- se acomodan a ese punto o eligen otra hora / otro dia.
--
-- Ojo: el bloque (mañana/tarde) pertenece a la CITA, no a la persona.
-- Cuando la cita se cae (reagenda o no-show) el cliente vuelve a elegir
-- libremente cualquier cupo disponible.

-- ---------------------------------------------------------------------------
-- 1. Validacion de cupo + regla del punto
--    p_exclude_order permite que el propio cliente mueva su cita sin
--    bloquearse a si mismo cuando es el unico de esa franja.
-- ---------------------------------------------------------------------------
drop function if exists public.ts_assert_slot_free(uuid);

create or replace function public.ts_assert_slot_free(
  p_slot uuid,
  p_exclude_order uuid default null
) returns ts_delivery_slots
language plpgsql stable security definer set search_path to 'public','pg_temp'
as $$
declare
  v_slot ts_delivery_slots;
  v_lock uuid;
  v_name text;
begin
  select * into v_slot from ts_delivery_slots where id = p_slot;
  if not found then raise exception 'Esa franja de entrega no existe'; end if;

  select o.pickup_point_id into v_lock
  from ts_orders o
  join ts_delivery_slots s on s.id = o.slot_id
  where s.slot_date = v_slot.slot_date
    and ts_slot_block(s.start_time) = ts_slot_block(v_slot.start_time)
    and o.status not in ('cancelado','reembolsado')
    and o.pickup_point_id is not null
    and (p_exclude_order is null or o.id <> p_exclude_order)
  order by o.created_at
  limit 1;

  if v_lock is not null and v_lock <> v_slot.point_id then
    select name into v_name from ts_pickup_points where id = v_lock;
    raise exception 'Esa jornada ya está fijada en % (el primer cliente eligió ese punto). Elige ese punto u otro día.', v_name
      using errcode = '23514';
  end if;
  return v_slot;
end $$;

grant execute on function public.ts_assert_slot_free(uuid, uuid) to authenticated, anon;

-- ---------------------------------------------------------------------------
-- 2. Reserva de cupo (cambio de cita desde el panel o desde el cliente)
-- ---------------------------------------------------------------------------
create or replace function public.ts_book_slot(
  p_order_id uuid, p_slot_id uuid, p_point_id uuid, p_token uuid default null
) returns ts_orders
language plpgsql security definer set search_path to 'public','pg_temp'
as $$
declare
  v_order ts_orders;
  v_slot ts_delivery_slots;
begin
  select * into v_order from ts_orders where id = p_order_id for update;
  if not found then raise exception 'Pedido no encontrado'; end if;

  if not (ts_is_staff() or v_order.user_id = auth.uid()
          or (p_token is not null and p_token = v_order.pickup_token)) then
    raise exception 'No autorizado para cambiar esa cita' using errcode = '42501';
  end if;
  if v_order.status in ('entregado','cancelado','reembolsado') then
    raise exception 'Ese pedido ya está cerrado';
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
    pickup_confirmed_at = null,
    status = case when status = 'no_show' then 'listo'::ts_order_status else status end,
    reschedule_count = case when status = 'no_show' then reschedule_count + 1 else reschedule_count end,
    updated_at = now()
  where id = p_order_id returning * into v_order;

  perform ts_apply_self_courier(v_order.id);

  insert into ts_order_events (order_id, from_status, to_status, note, user_id)
  values (p_order_id, v_order.status, v_order.status,
          'Cita: ' || v_slot.slot_date || ' ' || to_char(v_slot.start_time, 'HH24:MI'), auth.uid());

  return v_order;
end $$;

-- ---------------------------------------------------------------------------
-- 3. Cupos disponibles: se agrega p_include_today para permitir
--    "el mismo dia mas tarde" al reagendar, y se descartan horas ya pasadas.
-- ---------------------------------------------------------------------------
drop function if exists public.ts_slots_available(uuid, integer);

create or replace function public.ts_slots_available(
  p_point uuid default null,
  p_days integer default 21,
  p_include_today boolean default false
) returns jsonb
language plpgsql security definer set search_path to 'public','pg_temp'
as $$
declare
  v_hoy date := (now() at time zone 'America/El_Salvador')::date;
  v_ahora time := (now() at time zone 'America/El_Salvador')::time;
  v_desde date;
begin
  perform ts_generate_slots(greatest(coalesce(p_days,21), 30));

  if p_include_today then v_desde := v_hoy - 1; else v_desde := null; end if;

  return coalesce((
    select jsonb_agg(jsonb_build_object(
      'id', s.id, 'date', s.slot_date,
      'start', to_char(s.start_time,'HH24:MI'),
      'end', to_char(s.end_time,'HH24:MI'),
      'left', s.capacity - s.booked,
      'point_id', s.point_id, 'point_name', p.name,
      'block', ts_slot_block(s.start_time),
      'locked', f.point_id is not null,
      'locked_point', f.point_id) order by s.slot_date, s.start_time)
    from ts_delivery_slots s
    join ts_pickup_points p on p.id = s.point_id
    left join ts_journey_locks() f
      on f.slot_date = s.slot_date and f.bloque = ts_slot_block(s.start_time)
    where s.booked < s.capacity and p.active
      and (p_point is null or s.point_id = p_point)
      and (f.point_id is null or s.point_id = f.point_id)
      and s.slot_date in (select ts_next_delivery_days(2, v_desde))
      and not (s.slot_date = v_hoy and s.start_time <= v_ahora)
  ), '[]'::jsonb);
end $$;

grant execute on function public.ts_slots_available(uuid, integer, boolean) to anon, authenticated;

-- ---------------------------------------------------------------------------
-- 4. Reparacion de cupos
--    El contador `booked` puede desincronizarse si se borran pedidos por SQL
--    (borrar no dispara el trigger de liberacion). La verdad son los pedidos.
-- ---------------------------------------------------------------------------
create or replace function public.ts_recalc_slots() returns integer
language plpgsql security definer set search_path to 'public','pg_temp'
as $$
declare v_filas int;
begin
  update ts_delivery_slots s
  set booked = coalesce((
    select count(*) from ts_orders o
    where o.slot_id = s.id and o.status not in ('cancelado','reembolsado')
  ), 0)
  where s.booked is distinct from coalesce((
    select count(*) from ts_orders o
    where o.slot_id = s.id and o.status not in ('cancelado','reembolsado')
  ), 0);
  get diagnostics v_filas = row_count;
  return v_filas;
end $$;
