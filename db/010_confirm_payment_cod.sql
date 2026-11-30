-- ============================================================
-- 010 — Cobro contra entrega (C807, servicio CCE)
-- Extiende el permiso de ts_confirm_payment al backend para el pago
-- recaudado en la puerta. Sin esto, el webhook de C807 registraba la
-- entrega pero no cobraba ni descontaba stock.
--
-- Generado a partir de la definición VIVA de la función (pg_get_functiondef),
-- cambiando únicamente la comprobación de permisos.
-- ============================================================

CREATE OR REPLACE FUNCTION public.ts_confirm_payment(p_order_id uuid, p_provider text DEFAULT 'simulado'::text, p_reference text DEFAULT NULL::text)
 RETURNS ts_orders
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
declare v_order ts_orders; v_item record; v_prod ts_products; v_uid uuid := auth.uid(); v_session uuid; v_pm text;
begin
  select * into v_order from ts_orders where id = p_order_id for update;
  if not found then raise exception 'Pedido no encontrado'; end if;
  if v_order.status <> 'pendiente_pago' then return v_order; end if;

  if not (
    ts_is_staff()
    or (v_order.user_id = v_uid and p_provider = 'simulado')
    or (auth.role() = 'service_role' and p_provider in ('wompi','contra_entrega'))
  ) then
    raise exception 'No autorizado para confirmar este pago' using errcode = '42501';
  end if;

  if v_order.channel = 'pos' then
    select id into v_session from ts_cash_sessions where opened_by = v_uid and status = 'abierta';
    if v_session is null then raise exception 'Abre la caja antes de cobrar en el punto de venta'; end if;
  end if;

  for v_item in select * from ts_order_items where order_id = v_order.id loop
    update ts_products set stock = stock - v_item.qty
      where id = v_item.product_id and stock >= v_item.qty
      returning * into v_prod;
    if not found then raise exception 'Stock insuficiente de % al confirmar el pago', v_item.name; end if;
    insert into ts_inventory_movements (product_id, delta, reason, order_id, note, user_id)
    values (v_item.product_id, -v_item.qty, 'venta', v_order.id, 'Venta ' || v_order.code, v_uid);
  end loop;

  insert into ts_payments (order_id, provider, status, amount, reference, raw)
  values (v_order.id, p_provider, 'aprobado', v_order.total, p_reference,
          jsonb_build_object('simulado', p_provider = 'simulado'));

  if v_order.promo_id is not null and v_order.discount > 0 then
    insert into ts_promo_redemptions (promo_id, order_id, user_id, amount)
    values (v_order.promo_id, v_order.id, v_order.user_id, v_order.discount);
    update ts_promos set used_count = used_count + 1 where id = v_order.promo_id;
  end if;

  v_pm := case
    when p_provider in ('tarjeta','wompi','card','simulado') then 'tarjeta'
    when p_provider = 'transferencia' then 'transferencia'
    else 'efectivo' end;

  update ts_orders set status = 'pagado', paid_at = now(), cash_session_id = v_session,
         payment_method = v_pm
    where id = v_order.id returning * into v_order;

  insert into ts_order_events (order_id, from_status, to_status, note, user_id)
  values (v_order.id, 'pendiente_pago', 'pagado',
          'Pago confirmado (' || p_provider || ')'
          || case when v_session is not null then ' · caja ' || v_session::text else '' end, v_uid);

  return v_order;
end $function$
;
