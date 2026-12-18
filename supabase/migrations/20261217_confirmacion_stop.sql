-- Añade client_confirm / client_confirmed_at al detalle de parada del transportista (2026-12-17).
-- El portal usa ts_courier_stop para abrir el detalle de un pedido; con esto muestra la
-- respuesta del cliente (confirmado / no_asiste / sin responder).

create or replace function public.ts_courier_stop(p_order uuid)
returns jsonb
language plpgsql security definer set search_path = 'public','pg_temp'
as $$
declare v_o ts_orders; v_p ts_profiles; v_slot jsonb; v_cobrado numeric;
begin
  select * into v_o from ts_orders where id = p_order;
  if not found then raise exception 'Pedido no encontrado'; end if;
  if not ((ts_is_courier() and v_o.courier_id = auth.uid()) or ts_is_staff()) then
    raise exception 'Ese pedido no está asignado a vos' using errcode='42501';
  end if;
  select * into v_p from ts_profiles where id = v_o.user_id;
  select jsonb_build_object('fecha', s.slot_date, 'hora', to_char(s.start_time,'HH24:MI'),
                            'hora_fin', to_char(s.end_time,'HH24:MI'))
    into v_slot from ts_delivery_slots s where s.id = v_o.slot_id;
  select coalesce(sum(amount),0) into v_cobrado from ts_payments
   where order_id = p_order and status = 'aprobado';
  return jsonb_build_object(
    'id', v_o.id, 'code', v_o.code, 'status', v_o.status::text,
    'client_confirm', v_o.client_confirm, 'client_confirmed_at', v_o.client_confirmed_at,
    'total', v_o.total, 'cod_amount', coalesce(nullif(v_o.cod_amount,0), v_o.total),
    'cobrado', v_cobrado, 'payment_method', v_o.payment_method,
    'delivery_method', v_o.delivery_method,
    'customer_name', coalesce(v_p.full_name, v_o.customer_name),
    'phone', coalesce(nullif(v_o.customer_phone,''), v_p.phone),
    'address', coalesce(nullif(v_o.ship_line1,''), v_p.address),
    'city', v_o.ship_city, 'dept', v_o.ship_department, 'notes', v_o.ship_notes,
    'slot', v_slot,
    'pickup_point', (select jsonb_build_object(
                        'id', pp.id, 'name', pp.name, 'address', pp.address,
                        'lat', pp.lat, 'lng', pp.lng, 'maps_url', pp.maps_url)
                       from ts_pickup_points pp where pp.id = v_o.pickup_point_id),
    'zone', (select z.name from ts_shipping_zones z where z.id = v_o.zone_id),
    'items', (select coalesce(jsonb_agg(jsonb_build_object('name',i.name,'qty',i.qty,'sku',i.sku)),'[]'::jsonb)
                from ts_order_items i where i.order_id = p_order),
    'packages', (select coalesce(jsonb_agg(
                    jsonb_build_object('id', pk.id, 'seq', pk.seq, 'qr_code', pk.qr_code,
                      'label', coalesce(pk.label, 'Bulto ' || pk.seq),
                      'scanned', exists(select 1 from ts_delivery_scans s
                                        where s.package_id = pk.id and s.phase = 'carga'))
                    order by pk.seq), '[]'::jsonb)
                 from ts_packages pk where pk.order_id = p_order),
    'scan_carga', ts_order_scan_state(p_order, 'carga'),
    'scan_entrega', ts_order_scan_state(p_order, 'entrega')
  );
end
$$;
