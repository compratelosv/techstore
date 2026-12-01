-- 2026-12-02 · Tarifa por inasistencia, segunda inasistencia y bandeja del panel
--
-- Reemplaza la retención anterior (20% solo si había reagendado) por la regla
-- del CEO: el costo es el viaje, no el valor del pedido.
--   · pedidos de menos de $50  → 20%
--   · pedidos de $50 en adelante → $10 fijos
--   · nunca retiene más que el total del pedido
--
-- Además: la segunda inasistencia cancela en el acto, y el panel gana su
-- función de lectura de la bandeja. ts_messages entra a la publicación de
-- tiempo real (sin eso el panel no se enteraba de nada).

-- ---------------------------------------------------------------------------
-- 1. Tarifa de inasistencia y formateo de dinero
-- ---------------------------------------------------------------------------
create or replace function public.ts_no_show_fee(p_total numeric)
returns numeric
language sql immutable
as $$
  select least(
    coalesce(p_total, 0),
    case when coalesce(p_total, 0) < 50 then round(coalesce(p_total, 0) * 0.20, 2)
         else 10.00 end
  );
$$;

comment on function public.ts_no_show_fee(numeric) is
  'Retencion por inasistencia: 20% si el pedido es menor a $50, tarifa plana de $10 desde $50. Nunca supera el total.';

create or replace function public.ts_dinero(p numeric)
returns text language sql immutable
as $$ select '$' || to_char(coalesce(p,0), 'FM999,999,990.00'); $$;

-- ---------------------------------------------------------------------------
-- 2. Marcar inasistencia: la primera abre 24 h, la segunda cancela en el acto
-- ---------------------------------------------------------------------------
create or replace function public.ts_mark_no_show(p_order_id uuid)
returns ts_orders
language plpgsql security definer set search_path to 'public','pg_temp'
as $$
declare
  v_order ts_orders;
  v_antes ts_order_status;
  v_body text;
  v_item record;
  v_fee numeric(10,2);
  v_dev numeric(10,2);
  v_previas int;
begin
  if not ts_is_staff() then
    raise exception 'Solo el personal marca inasistencias' using errcode = '42501';
  end if;

  select * into v_order from ts_orders where id = p_order_id for update;
  if not found then raise exception 'Pedido no encontrado'; end if;
  if v_order.status not in ('pagado','en_preparacion','listo','en_ruta') then
    raise exception 'Ese pedido no está pendiente de entrega';
  end if;
  v_antes := v_order.status;
  v_previas := coalesce(v_order.no_show_count, 0);

  update ts_orders set status = 'no_show', no_show_count = no_show_count + 1, updated_at = now()
   where id = p_order_id returning * into v_order;

  insert into ts_order_events (order_id, from_status, to_status, note, user_id)
  values (p_order_id, v_antes, 'no_show', 'Cliente no se presentó', auth.uid());

  -- segunda inasistencia: ya no hay otra ventana, se cancela y se cobra la tarifa
  if v_previas >= 1 then
    for v_item in select * from ts_order_items where order_id = v_order.id loop
      update ts_products set stock = stock + v_item.qty where id = v_item.product_id;
      insert into ts_inventory_movements (product_id, delta, reason, order_id, note, user_id)
      values (v_item.product_id, v_item.qty, 'cancelacion', v_order.id,
              'Segunda inasistencia · ' || v_order.code, auth.uid());
    end loop;

    v_fee := ts_no_show_fee(v_order.total);
    v_dev := greatest(coalesce(v_order.total, 0) - v_fee, 0);

    update ts_orders set
      status = 'cancelado',
      cancelled_at = now(),
      cancel_reason = 'No llegó a la cita reagendada',
      refund_retained = v_fee,
      refund_amount = v_dev,
      refund_status = case when v_dev > 0 and payment_method = 'tarjeta' then 'pendiente' else null end,
      updated_at = now()
    where id = p_order_id returning * into v_order;

    insert into ts_order_events (order_id, from_status, to_status, note, user_id)
    values (p_order_id, 'no_show', 'cancelado',
            'Cancelado: no llegó a la cita reagendada · retención ' || ts_dinero(v_fee),
            auth.uid());

    if v_order.user_id is not null then
      insert into ts_messages (user_id, order_id, kind, title, body, channel, dedupe_key)
      values (
        v_order.user_id, v_order.id, 'pedido_cancelado', 'Tu pedido fue cancelado',
        'No llegaste a la cita de ' || v_order.code || ' que habías reagendado, así que el pedido quedó cancelado. ' ||
        'Te devolvemos ' || ts_dinero(v_dev) || ' y retenemos ' || ts_dinero(v_fee) ||
        ' por los gastos de la entrega y el retorno del paquete.',
        'web', 'cancel2-' || v_order.id || '-' || v_order.no_show_count
      )
      on conflict (dedupe_key) do nothing;
    end if;

    v_body := 'Tu pedido ' || v_order.code || ' quedó cancelado por no recibirlo en la cita reagendada.';
    insert into ts_outbound_messages (user_id, order_id, channel, template, phone, body, status)
    values (v_order.user_id, v_order.id, 'whatsapp', 'no_show_cancelado',
            v_order.customer_phone, v_body, 'simulado');

    return v_order;
  end if;

  -- primera inasistencia: 24 horas para elegir otro día
  v_body := 'Lamentamos que no pudieras llegar, ' || coalesce(v_order.customer_name,'') ||
            '. Puedes reagendar tu paquete aquí: ' || v_order.code;
  insert into ts_outbound_messages (user_id, order_id, channel, template, phone, body, status)
  values (v_order.user_id, v_order.id, 'whatsapp', 'no_show_reagendar',
          v_order.customer_phone, v_body, 'simulado');

  if v_order.user_id is not null then
    insert into ts_messages (user_id, order_id, kind, title, body, action, action_due_at,
                             channel, dedupe_key)
    values (
      v_order.user_id, v_order.id, 'reagenda_obligatoria',
      'No llegaste a tu cita',
      'Tu pedido ' || v_order.code || ' quedó sin entregar. Elegí un nuevo día de entrega: tenés 24 horas. ' ||
      'Podés tomar cualquier miércoles o sábado que tenga cupo libre, en la hora y el punto que quieras. ' ||
      'Si no elegís, el pedido se cancela y se descuenta ' || ts_dinero(ts_no_show_fee(v_order.total)) ||
      ' por los gastos de la entrega.',
      'reagenda_obligatoria',
      now() + interval '24 hours',
      'web',
      'noshow-' || v_order.id || '-' || coalesce(v_order.no_show_count, 0)
    )
    on conflict (dedupe_key) do nothing;
  end if;

  return v_order;
end $$;

-- ---------------------------------------------------------------------------
-- 3. Barrido de las 24 horas: cancela, devuelve stock y cobra la tarifa
-- ---------------------------------------------------------------------------
create or replace function public.ts_expire_no_show_windows()
returns jsonb
language plpgsql security definer set search_path to 'public','pg_temp'
as $$
declare
  v_n int := 0;
  v_r record;
  v_item record;
  v_ret numeric(10,2);
  v_total numeric(10,2);
  v_dev numeric(10,2);
  v_codigos text[] := '{}';
begin
  if auth.uid() is not null and not ts_is_staff() then
    raise exception 'Solo el personal' using errcode = '42501';
  end if;

  for v_r in
    select o.* from ts_orders o
    where o.status = 'no_show'
      and exists (
        select 1 from ts_messages m
        where m.order_id = o.id and m.action = 'reagenda_obligatoria' and m.action_due_at < now()
      )
    for update of o
  loop
    for v_item in select * from ts_order_items where order_id = v_r.id loop
      update ts_products set stock = stock + v_item.qty where id = v_item.product_id;
      insert into ts_inventory_movements (product_id, delta, reason, order_id, note, user_id)
      values (v_item.product_id, v_item.qty, 'cancelacion', v_r.id,
              'No reagendó en 24 horas · ' || v_r.code, null);
    end loop;

    v_total := coalesce(v_r.total, 0);
    v_ret := ts_no_show_fee(v_total);
    v_dev := greatest(v_total - v_ret, 0);

    update ts_orders set
      status = 'cancelado',
      cancelled_at = now(),
      cancel_reason = 'No reagendó dentro de las 24 horas',
      refund_retained = v_ret,
      refund_amount = v_dev,
      refund_status = case when v_dev > 0 and payment_method = 'tarjeta' then 'pendiente' else null end,
      updated_at = now()
    where id = v_r.id;

    update ts_messages
    set action_result = 'vencido_sin_reagenda', action_at = now(), read_at = coalesce(read_at, now())
    where order_id = v_r.id and action = 'reagenda_obligatoria' and action_result is null;

    insert into ts_order_events (order_id, from_status, to_status, note, user_id)
    values (v_r.id, v_r.status, 'cancelado',
            'Cancelado automáticamente: no eligió nueva fecha en 24 horas · retención ' ||
            ts_dinero(v_ret), null);

    v_codigos := array_append(v_codigos, v_r.code);
    v_n := v_n + 1;
  end loop;

  return jsonb_build_object('cancelados', v_n, 'pedidos', to_jsonb(v_codigos));
end $$;

grant execute on function public.ts_expire_no_show_windows() to authenticated;

-- ---------------------------------------------------------------------------
-- 4. El panel ve la bandeja del cliente
-- ---------------------------------------------------------------------------
create or replace function public.ts_admin_messages(
  p_limit int default 80,
  p_solo_pendientes boolean default false
) returns jsonb
language plpgsql security definer set search_path to 'public','pg_temp'
as $$
begin
  if not ts_is_staff() then
    raise exception 'Solo el personal ve la bandeja' using errcode = '42501';
  end if;

  return coalesce((
    select jsonb_agg(t)
    from (
      select m.id, m.kind, m.title, m.body, m.action, m.action_result,
             m.action_due_at, m.created_at,
             (m.read_at is not null) as leido,
             o.code as order_code, o.customer_name, o.customer_phone,
             p.email
      from ts_messages m
      left join ts_orders o on o.id = m.order_id
      left join ts_profiles p on p.id = m.user_id
      where (not p_solo_pendientes or (m.action is not null and m.action_result is null))
      order by m.created_at desc
      limit greatest(coalesce(p_limit, 80), 1)
    ) t
  ), '[]'::jsonb);
end $$;

grant execute on function public.ts_admin_messages(int, boolean) to authenticated;

-- ---------------------------------------------------------------------------
-- 5. Tiempo real: sin esto el panel no se enteraba de un mensaje nuevo
-- ---------------------------------------------------------------------------
do $$
begin
  if not exists (
    select 1 from pg_publication_tables
    where pubname = 'supabase_realtime' and tablename = 'ts_messages'
  ) then
    alter publication supabase_realtime add table public.ts_messages;
  end if;
end $$;

-- Cron asociado: 9968b939e62e · "Cierre de inasistencias" · */15 * * * *
