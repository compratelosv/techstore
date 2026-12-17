-- =====================================================================
-- 2026-12-17 · Huecos 2 y 3: estado 'devuelto' + motivo 'averia'
-- Recrea ts_set_order_status con la máquina ampliada y reingresa stock
-- con motivo 'devolucion' al marcar devuelto. Añade 'devuelto' a todas las
-- listas de "pedido cerrado" y cambia el motivo de sustitución por
-- contingencia de 'ajuste' a 'averia'.
-- NOTA: los valores 'devuelto' (ts_order_status) y 'averia' (ts_movement_reason)
-- se añadieron con ALTER TYPE en la base viva antes de esta migración.
-- =====================================================================

CREATE OR REPLACE FUNCTION public.ts_set_order_status(p_order_id uuid, p_status ts_order_status, p_note text DEFAULT NULL::text)
 RETURNS ts_orders
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
declare
  v_order ts_orders;
  v_allowed ts_order_status[];
  v_item record;
  v_uid uuid := auth.uid();
  v_from ts_order_status;
begin
  if not ts_is_staff() then
    raise exception 'Solo el personal puede cambiar el estado' using errcode = '42501';
  end if;

  select * into v_order from ts_orders where id = p_order_id for update;
  if not found then raise exception 'Pedido no encontrado'; end if;
  if v_order.status = p_status then return v_order; end if;
  v_from := v_order.status;

  v_allowed := case v_order.status
    when 'pendiente_pago' then array['pagado','cancelado']::ts_order_status[]
    when 'pagado'         then array['en_preparacion','cancelado','reembolsado','devuelto']::ts_order_status[]
    when 'en_preparacion' then array['listo','cancelado','devuelto']::ts_order_status[]
    when 'listo'          then array['en_ruta','entregado','cancelado','devuelto']::ts_order_status[]
    when 'en_ruta'        then array['entregado','cancelado','devuelto']::ts_order_status[]
    when 'entregado'      then array['reembolsado','devuelto']::ts_order_status[]
    when 'devuelto'       then array['reembolsado']::ts_order_status[]
    else array[]::ts_order_status[]
  end;

  if not (p_status = any(v_allowed)) then
    raise exception 'Transicion no permitida: % -> %', v_order.status, p_status;
  end if;

  if p_status = 'entregado' and coalesce(v_order.channel, 'online') <> 'pos' then
    raise exception 'Ese pedido se cierra con el acta firmada por el cliente. Usá el botón "Entregar con firma".';
  end if;

  if p_status in ('cancelado','reembolsado','devuelto')
     and v_order.status in ('pagado','en_preparacion','listo','en_ruta','entregado') then
    for v_item in select * from ts_order_items where order_id = v_order.id loop
      update ts_products set stock = stock + v_item.qty where id = v_item.product_id;
      insert into ts_inventory_movements (product_id, delta, reason, order_id, note, user_id)
      values (v_item.product_id, v_item.qty,
              case when p_status = 'devuelto' then 'devolucion' else 'cancelacion' end::ts_movement_reason,
              v_order.id,
              'Reingreso por ' || p_status || ' de ' || v_order.code, v_uid);
    end loop;
  end if;

  update ts_orders set
    status = p_status,
    preparing_at = case when p_status = 'en_preparacion' then now() else preparing_at end,
    ready_at     = case when p_status = 'listo' then now() else ready_at end,
    delivered_at = case when p_status = 'entregado' then now() else delivered_at end,
    cancelled_at = case when p_status in ('cancelado','reembolsado') then now() else cancelled_at end,
    returned_at  = case when p_status = 'devuelto' then now() else returned_at end
  where id = v_order.id returning * into v_order;

  insert into ts_order_events (order_id, from_status, to_status, note, user_id)
  values (v_order.id, v_from, p_status, p_note, v_uid);

  return v_order;
end $function$;

-- Añade 'devuelto' a todas las funciones con la lista de pedido cerrado
DO $$
DECLARE r record; d text;
BEGIN
  FOR r IN
    SELECT p.oid, pg_get_functiondef(p.oid) AS def
    FROM pg_proc p
    WHERE p.pronamespace = 'public'::regnamespace
      AND position($old$'entregado','cancelado','reembolsado'$old$ in p.prosrc) > 0
      AND position($new$'entregado','cancelado','reembolsado','devuelto'$new$ in p.prosrc) = 0
  LOOP
    d := replace(r.def,
      $old$'entregado','cancelado','reembolsado'$old$,
      $new$'entregado','cancelado','reembolsado','devuelto'$new$);
    IF d <> r.def THEN EXECUTE d; END IF;
  END LOOP;
END $$;

-- Motivo 'averia' en la sustitución por contingencia (ts_incident_resolve)
DO $$
DECLARE r record; d text;
BEGIN
  FOR r IN
    SELECT p.oid, pg_get_functiondef(p.oid) AS def
    FROM pg_proc p
    WHERE p.pronamespace = 'public'::regnamespace
      AND position($old$'ajuste', 'Sustitucion por contingencia '$old$ in p.prosrc) > 0
  LOOP
    d := replace(r.def,
      $old$'ajuste', 'Sustitucion por contingencia '$old$,
      $new$'averia', 'Sustitucion por contingencia '$new$);
    IF d <> r.def THEN EXECUTE d; END IF;
  END LOOP;
END $$;
