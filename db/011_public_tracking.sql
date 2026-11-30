-- ============================================================
-- 011 — Rastreo público de un pedido
-- Permite al cliente ver el estado de su envío sin iniciar sesión,
-- exigiendo el código del pedido y el teléfono con el que compró.
-- No expone nombre, dirección ni montos.
-- ============================================================

create or replace function ts_track_public(p_code text, p_phone text)
returns jsonb
language plpgsql stable security definer set search_path = public, pg_temp as $$
declare
  v_order ts_orders;
  v_ship ts_shipments;
  v_eventos jsonb;
  v_falta int;
begin
  if coalesce(btrim(p_code), '') = '' or coalesce(btrim(p_phone), '') = '' then
    return jsonb_build_object('error', 'Faltan el código y el teléfono');
  end if;

  select * into v_order from ts_orders where upper(code) = upper(btrim(p_code));
  if not found then
    return jsonb_build_object('error', 'No encontramos un pedido con ese código');
  end if;

  -- Solo se comparan dígitos, tomando los últimos 8: tolera espacios, guiones
  -- y el prefijo del país.
  if right(regexp_replace(coalesce(v_order.customer_phone, ''), '\D', '', 'g'), 8)
     <> right(regexp_replace(p_phone, '\D', '', 'g'), 8)
  then
    return jsonb_build_object('error', 'El teléfono no coincide con el pedido');
  end if;

  select * into v_ship from ts_shipments
   where order_id = v_order.id and guia is not null
   order by created_at desc limit 1;

  if v_ship.id is not null then
    select coalesce(
             jsonb_agg(jsonb_build_object(
               'codigo', e.codigo, 'estatus', e.estatus,
               'fecha', e.fecha, 'observaciones', e.observaciones
             ) order by e.fecha), '[]'::jsonb)
      into v_eventos
      from ts_shipment_events e where e.shipment_id = v_ship.id;
  else
    v_eventos := '[]'::jsonb;
  end if;

  select count(*) into v_falta from ts_order_items where order_id = v_order.id;

  return jsonb_build_object(
    'code', v_order.code,
    'status', v_order.status,
    'fulfillment', v_order.fulfillment,
    'delivery_method', v_order.delivery_method,
    'created_at', v_order.created_at,
    'ready_at', v_order.ready_at,
    'delivered_at', v_order.delivered_at,
    'items_count', v_falta,
    'guia', v_ship.guia,
    'carrier', case when v_ship.guia is not null then 'C807' else null end,
    'status_label', v_ship.status_label,
    'tracking_url', v_ship.tracking_url,
    'eta_min', v_ship.eta_min,
    'eta_max', v_ship.eta_max,
    'events', v_eventos
  );
end $$;

revoke all on function ts_track_public(text, text) from public;
grant execute on function ts_track_public(text, text) to anon, authenticated;
