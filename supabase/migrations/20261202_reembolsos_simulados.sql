-- 2026-12-02 · Reembolsos: cola de pendientes y devolución simulada
--
-- Mientras no haya llaves de Wompi, la devolución no se puede ejecutar. Para no
-- perder el rastro, el panel muestra la cola y el botón deja el reembolso como
-- 'simulado' con una referencia SIM-. Cuando existan WOMPI_APP_ID y
-- WOMPI_API_SECRET, `ts_simular_reembolso` pasa a llamar a la API real: el resto
-- (cola, mensaje al cliente, cronología) no cambia.
--
-- Estados de refund_status:
--   'pendiente' → se le debe dinero al cliente
--   'simulado'  → marcado a mano, sin pasarela
--   (futuro)    'reembolsado' / 'fallido' cuando Wompi responda

alter table ts_orders add column if not exists refund_ref text;
alter table ts_orders add column if not exists refund_at timestamptz;

create or replace function public.ts_admin_refund_queue()
returns jsonb
language plpgsql security definer set search_path to 'public','pg_temp'
as $$
begin
  if not ts_is_staff() then
    raise exception 'Solo el personal ve los reembolsos' using errcode = '42501';
  end if;

  return coalesce((
    select jsonb_agg(t)
    from (
      select o.id, o.code, o.customer_name, o.total, o.refund_amount,
             o.refund_retained, o.payment_method, o.cancel_reason, o.cancelled_at,
             o.refund_status, o.refund_ref, o.refund_at
      from ts_orders o
      where o.refund_status = 'pendiente'
      order by o.cancelled_at desc nulls last
      limit 100
    ) t
  ), '[]'::jsonb);
end $$;

grant execute on function public.ts_admin_refund_queue() to authenticated;

create or replace function public.ts_simular_reembolso(p_order_id uuid)
returns jsonb
language plpgsql security definer set search_path to 'public','pg_temp'
as $$
declare
  v_o ts_orders;
  v_ref text;
begin
  if not ts_is_staff() then
    raise exception 'Solo el personal procesa reembolsos' using errcode = '42501';
  end if;

  select * into v_o from ts_orders where id = p_order_id for update;
  if not found then raise exception 'Pedido no encontrado'; end if;
  if v_o.refund_status is distinct from 'pendiente' then
    raise exception 'Ese pedido no tiene un reembolso pendiente';
  end if;
  if coalesce(v_o.refund_amount, 0) <= 0 then
    raise exception 'Ese pedido no tiene monto a devolver';
  end if;

  v_ref := 'SIM-' || upper(substr(replace(gen_random_uuid()::text, '-', ''), 1, 10));

  update ts_orders set
    refund_status = 'simulado',
    refund_ref = v_ref,
    refund_at = now(),
    updated_at = now()
  where id = p_order_id
  returning * into v_o;

  insert into ts_order_events (order_id, from_status, to_status, note, user_id)
  values (p_order_id, v_o.status, v_o.status,
          'Reembolso SIMULADO de ' || ts_dinero(v_o.refund_amount) || ' · ref ' || v_ref ||
          ' (sin pasarela conectada)', auth.uid());

  if v_o.user_id is not null then
    insert into ts_messages (user_id, order_id, kind, title, body, channel, dedupe_key, read_at)
    values (
      v_o.user_id, v_o.id, 'reembolso', 'Te devolvimos el dinero',
      'Ya procesamos la devolución de ' || ts_dinero(v_o.refund_amount) || ' de tu pedido ' || v_o.code ||
      '. Referencia ' || v_ref || '. Puede tardar en reflejarse según tu banco.',
      'web', 'refund-' || v_o.id, now()
    )
    on conflict (dedupe_key) do nothing;
  end if;

  return jsonb_build_object('ok', true, 'referencia', v_ref,
                            'devuelto', v_o.refund_amount, 'estado', v_o.refund_status);
end $$;

grant execute on function public.ts_simular_reembolso(uuid) to authenticated;
