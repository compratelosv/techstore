-- 2026-12-01 · Cierre automático de inasistencias sin reagendar (24 horas)
--
-- Si el cliente no eligió nueva fecha dentro de las 24 horas del aviso, el
-- pedido se cancela, el producto vuelve al inventario y el reembolso queda
-- pendiente.
--
-- RETENCIÓN: 20% solo si ya había reagendado una vez antes (política publicada
-- en el checkout: "si tampoco llegas a la nueva cita, se cancela con un cargo
-- del 20%"). El primer abandono devuelve el 100%.
-- Para cambiarla: la línea `v_ret := case when ... 0.20 ...`.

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
        where m.order_id = o.id
          and m.action = 'reagenda_obligatoria'
          and m.action_due_at < now()
      )
    for update of o
  loop
    -- devolver el producto al inventario
    for v_item in select * from ts_order_items where order_id = v_r.id loop
      update ts_products set stock = stock + v_item.qty where id = v_item.product_id;
      insert into ts_inventory_movements (product_id, delta, reason, order_id, note, user_id)
      values (v_item.product_id, v_item.qty, 'cancelacion', v_r.id,
              'No reagendó en 24 horas · ' || v_r.code, null);
    end loop;

    v_total := coalesce(v_r.total, 0);
    v_ret := case when coalesce(v_r.reschedule_count, 0) >= 1
                  then round(v_total * 0.20, 2) else 0 end;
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
            'Cancelado automáticamente: no eligió nueva fecha en 24 horas' ||
            case when v_ret > 0 then ' · retención del 20%' else ' · devolución completa' end,
            null);

    v_codigos := array_append(v_codigos, v_r.code);
    v_n := v_n + 1;
  end loop;

  return jsonb_build_object('cancelados', v_n, 'pedidos', to_jsonb(v_codigos));
end $$;

grant execute on function public.ts_expire_no_show_windows() to authenticated;

-- Cron asociado (no_agent, America/El_Salvador):
--   9968b939e62e · "Cierre de inasistencias" · */15 * * * * · expire_no_show.py
