-- 2026-12-01 · Reagendar y cancelar desde la cuenta del cliente
--
-- Dos acciones desde la ficha del pedido en "Mis pedidos":
--   · cambiar la fecha (una sola vez por pedido, con motivo obligatorio)
--   · cancelar (devuelve stock; si pagó con tarjeta, reembolso pendiente)

-- ---------------------------------------------------------------------------
-- 1. Columnas de control
-- ---------------------------------------------------------------------------
alter table public.ts_orders add column if not exists voluntary_reschedules integer not null default 0;
alter table public.ts_orders add column if not exists reschedule_reason text;
alter table public.ts_orders add column if not exists refund_status text;
alter table public.ts_orders add column if not exists refund_amount numeric(10,2);
alter table public.ts_orders add column if not exists cancel_reason text;

comment on column public.ts_orders.voluntary_reschedules is
  'Cambios de fecha pedidos por el cliente. Límite: 1. No cuenta la reagenda obligatoria por no-show.';
comment on column public.ts_orders.refund_status is
  'pendiente | pagado. Solo aplica cuando el cobro fue con tarjeta.';

-- ---------------------------------------------------------------------------
-- 2. Reagendar (la franja la decide el cupo elegido, nunca el perfil)
--    El bloque (mañana/tarde) es de la CITA: al reagendar se elige libre.
-- ---------------------------------------------------------------------------
create or replace function public.ts_my_reschedule_order(
  p_order_id uuid,
  p_slot_id uuid,
  p_reason text
) returns jsonb
language plpgsql security definer set search_path to 'public','pg_temp'
as $$
declare
  v_uid uuid := auth.uid();
  v_order ts_orders;
  v_slot ts_delivery_slots;
  v_motivo text := nullif(trim(coalesce(p_reason,'')),'');
  v_antes text;
begin
  if v_uid is null then raise exception 'Inicia sesión primero' using errcode = '28000'; end if;

  select * into v_order from ts_orders where id = p_order_id and user_id = v_uid for update;
  if not found then
    raise exception 'Ese pedido no es de tu cuenta' using errcode = '42501';
  end if;

  if v_order.status in ('entregado','cancelado','reembolsado') then
    raise exception 'Ese pedido ya está cerrado';
  end if;
  if v_order.status = 'en_ruta' then
    raise exception 'El pedido ya va en camino. Escribinos por WhatsApp para resolverlo.';
  end if;

  if coalesce(v_order.voluntary_reschedules,0) >= 1 then
    raise exception 'Ya usaste tu cambio de fecha para este pedido. Si tenés un problema, escribinos por WhatsApp.';
  end if;

  if v_motivo is null or length(v_motivo) < 4 then
    raise exception 'Contanos por qué necesitás cambiar la fecha';
  end if;
  if length(v_motivo) > 300 then
    raise exception 'El motivo es demasiado largo';
  end if;

  select * into v_slot from ts_delivery_slots where id = p_slot_id;
  if not found then raise exception 'Esa franja no existe'; end if;

  v_antes := case when v_order.slot_id is null then 'sin cita'
                  else (select to_char(s.start_time,'HH24:MI') || ' del ' || to_char(s.slot_date,'DD/MM')
                        from ts_delivery_slots s where s.id = v_order.slot_id) end;

  -- valida cupo y regla del punto, y mueve la cita
  perform ts_book_slot(p_order_id, p_slot_id, null, null);

  update ts_orders
  set voluntary_reschedules = coalesce(voluntary_reschedules,0) + 1,
      reschedule_reason = v_motivo,
      updated_at = now()
  where id = p_order_id;

  insert into ts_order_events (order_id, from_status, to_status, note, user_id)
  values (p_order_id, v_order.status, v_order.status,
          'Reagendado por el cliente: ' || v_antes || ' → ' ||
          to_char(v_slot.start_time,'HH24:MI') || ' del ' || to_char(v_slot.slot_date,'DD/MM') ||
          ' · Motivo: ' || v_motivo, v_uid);

  return jsonb_build_object(
    'ok', true,
    'code', v_order.code,
    'nueva_fecha', v_slot.slot_date,
    'nueva_hora', to_char(v_slot.start_time,'HH24:MI'),
    'punto', (select name from ts_pickup_points where id = v_slot.point_id),
    'reagendas_usadas', coalesce(v_order.voluntary_reschedules,0) + 1
  );
end $$;

grant execute on function public.ts_my_reschedule_order(uuid, uuid, text) to authenticated;

-- ---------------------------------------------------------------------------
-- 3. Cancelar
--    No se puede si ya salió a ruta ni si está cerrado.
--    Reembolso: queda 'pendiente' y se ejecutará cuando Wompi esté conectado.
-- ---------------------------------------------------------------------------
create or replace function public.ts_my_cancel_order(
  p_order_id uuid,
  p_reason text default null
) returns jsonb
language plpgsql security definer set search_path to 'public','pg_temp'
as $$
declare
  v_uid uuid := auth.uid();
  v_order ts_orders;
  v_item record;
  v_reembolso numeric(10,2) := 0;
  v_stock int := 0;
  v_motivo text := nullif(trim(coalesce(p_reason,'')),'');
begin
  if v_uid is null then raise exception 'Inicia sesión primero' using errcode = '28000'; end if;

  select * into v_order from ts_orders where id = p_order_id and user_id = v_uid for update;
  if not found then
    raise exception 'Ese pedido no es de tu cuenta' using errcode = '42501';
  end if;

  if v_order.status in ('entregado','cancelado','reembolsado') then
    raise exception 'Ese pedido ya está cerrado';
  end if;
  if v_order.status = 'en_ruta' then
    raise exception 'El pedido ya va en camino. Escribinos por WhatsApp para resolverlo.';
  end if;

  for v_item in select * from ts_order_items where order_id = v_order.id loop
    update ts_products set stock = stock + v_item.qty where id = v_item.product_id;
    insert into ts_inventory_movements (product_id, delta, reason, order_id, note, user_id)
    values (v_item.product_id, v_item.qty, 'cancelacion', v_order.id,
            'Cancelado por el cliente · ' || v_order.code, v_uid);
    v_stock := v_stock + v_item.qty;
  end loop;

  if v_order.payment_method = 'tarjeta'
     and v_order.status in ('pagado','en_preparacion','listo','no_show') then
    v_reembolso := coalesce(v_order.total, 0);
  end if;

  update ts_orders set
    status = 'cancelado',
    cancelled_at = now(),
    cancel_reason = v_motivo,
    refund_retained = 0,
    refund_amount = v_reembolso,
    refund_status = case when v_reembolso > 0 then 'pendiente' else null end,
    updated_at = now()
  where id = p_order_id returning * into v_order;

  insert into ts_order_events (order_id, from_status, to_status, note, user_id)
  values (p_order_id, v_order.status, 'cancelado',
          'Cancelado por el cliente' || coalesce(': ' || v_motivo, ''), v_uid);

  return jsonb_build_object(
    'ok', true,
    'code', v_order.code,
    'stock_devuelto', v_stock,
    'reembolso', v_reembolso,
    'reembolso_pendiente', v_reembolso > 0
  );
end $$;

grant execute on function public.ts_my_cancel_order(uuid, text) to authenticated;
