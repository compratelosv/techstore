-- Flujo de entrega del transportista: escaneo secuencial (retiro → salir → entrega).
-- Regla de negocio:
--   1. El pedido llega "listo". El transportista SOLO puede escanear bultos (retiro de bodega).
--   2. El escaneo de retiro (fase 'carga') NO cambia el estado: lo deja en 'listo'.
--   3. Con todos los bultos escaneados aparece "Salí hacia el cliente", que marca 'en_ruta'
--      (ts_courier_set_status ya valida que la carga esté completa).
--   4. En 'en_ruta' aparece "Entregar"; el modal exige un segundo escaneo de la etiqueta
--      (fase 'entrega') + foto de prueba + firma. ts_courier_deliver_full valida ese escaneo.

-- 1) El escaneo registra el bulto pero NO promueve a 'en_ruta'.
CREATE OR REPLACE FUNCTION public.ts_courier_scan(p_order_id uuid, p_code text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
declare
  v_order ts_orders; v_code text := upper(trim(coalesce(p_code, '')));
  v_pkg ts_packages; v_state jsonb; v_estado text; v_dup boolean;
  v_fase text; v_por_folio boolean := false; v_n int; v_completo boolean;
begin
  if not ts_is_courier() then raise exception 'Solo el transportista registra escaneos' using errcode = '42501'; end if;
  if not ts_courier_can_scan() then raise exception 'El escaneo está deshabilitado en tu perfil' using errcode = '42501'; end if;
  if v_code = '' then raise exception 'Código vacío'; end if;

  select * into v_order from ts_orders where id = p_order_id;
  if not found then raise exception 'Pedido no encontrado'; end if;
  if v_order.courier_id is distinct from auth.uid() then
    raise exception 'Ese pedido no está asignado a ti' using errcode = '42501';
  end if;
  if v_order.status not in ('listo','en_ruta') then
    raise exception 'El pedido no está en reparto (estado %)', v_order.status;
  end if;

  select count(*) into v_n from ts_packages where order_id = p_order_id;
  if v_n = 0 then perform ts_ensure_package(p_order_id); v_n := 1; end if;
  v_fase := case when v_order.status = 'en_ruta' then 'entrega' else 'carga' end;

  -- el QR del bulto
  select * into v_pkg from ts_packages where order_id = p_order_id and qr_code = v_code;

  -- si el pedido lleva un solo bulto, tambien vale el folio
  if v_pkg.id is null and v_code = upper(v_order.code) then
    if v_n > 1 then
      raise exception 'Este pedido lleva % bultos: escaneá el QR de cada etiqueta', v_n;
    end if;
    select * into v_pkg from ts_packages where order_id = p_order_id order by seq limit 1;
    v_por_folio := true;
  end if;

  if v_pkg.id is null then
    raise exception 'El código % no es el QR de un bulto de este pedido', v_code;
  end if;

  select exists(select 1 from ts_delivery_scans
                 where order_id = p_order_id and package_id = v_pkg.id and phase = v_fase) into v_dup;

  v_state := ts_order_scan_state(p_order_id, v_fase);

  if v_dup then
    return jsonb_build_object('result','duplicate','label', v_pkg.label || ' (' || v_pkg.qr_code || ')',
      'scanned', (v_state->>'scanned')::int, 'required', (v_state->>'required')::int,
      'complete', (v_state->>'scanned')::int >= (v_state->>'required')::int,
      'status', v_order.status::text, 'phase', v_fase);
  end if;

  insert into ts_delivery_scans (order_id, code, package_id, scanned_by, phase)
  values (p_order_id, v_code, v_pkg.id, auth.uid(), v_fase);

  v_state := ts_order_scan_state(p_order_id, v_fase);
  v_completo := (v_state->>'scanned')::int >= (v_state->>'required')::int;
  v_estado := v_order.status::text;

  -- La salida a ruta NO se hace aquí: la hace el botón "Salí" (ts_courier_set_status),
  -- que valida que la carga esté completa. Acá solo queda registrado el bulto.

  return jsonb_build_object('result', case when v_fase='entrega' and v_completo then 'delivery' else 'package' end,
    'label', v_pkg.label || ' (' || v_pkg.qr_code || ')', 'por_folio', v_por_folio,
    'scanned', (v_state->>'scanned')::int, 'required', (v_state->>'required')::int,
    'complete', v_completo, 'status', v_estado, 'phase', v_fase);
end $function$;

-- 2) La entrega exige el escaneo de la etiqueta al entregar (fase 'entrega').
CREATE OR REPLACE FUNCTION public.ts_courier_deliver_full(p_order_id uuid, p_received_by text, p_doc text DEFAULT NULL::text, p_conformidad boolean DEFAULT true, p_notes text DEFAULT NULL::text, p_photo_path text DEFAULT NULL::text, p_signature_path text DEFAULT NULL::text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
declare
  o ts_orders; me uuid := auth.uid(); st text; proof_id uuid; v_state jsonb;
begin
  if me is null then raise exception 'Sesión no válida'; end if;
  if nullif(trim(coalesce(p_received_by,'')),'') is null then raise exception 'Falta quién recibió el pedido'; end if;

  select * into o from ts_orders where id = p_order_id for update;
  if o.id is null then raise exception 'Ese pedido no existe'; end if;
  if o.courier_id is distinct from me then raise exception 'Ese pedido no está asignado a vos'; end if;

  st := o.status::text;
  if st = 'entregado' then raise exception 'Ese pedido ya figura entregado'; end if;
  if st not in ('listo','en_ruta') then raise exception 'Ese pedido todavía no se puede entregar (estado %)', st; end if;

  -- escaneo de la etiqueta al momento de entregar (fase 'entrega')
  v_state := ts_order_scan_state(p_order_id, 'entrega');
  if (v_state->>'scanned')::int < (v_state->>'required')::int then
    raise exception 'Faltan bultos por escanear al entregar (% de %)',
      (v_state->>'scanned')::int, (v_state->>'required')::int;
  end if;

  insert into ts_delivery_proofs(order_id, courier_id, received_by, doc_number, conformidad, notes, photo_path, signature_path)
  values (p_order_id, me, trim(p_received_by), nullif(trim(coalesce(p_doc,'')),''), coalesce(p_conformidad,true),
          nullif(trim(coalesce(p_notes,'')),''), p_photo_path, p_signature_path)
  returning id into proof_id;

  update ts_orders set status='entregado', delivered_at=coalesce(delivered_at, now()), updated_at=now()
   where id=p_order_id;

  return jsonb_build_object('ok',true,'proof_id',proof_id,'status','entregado');
end $function$;

-- 3) La ficha devuelve el progreso de escaneo por fase (carga y entrega).
CREATE OR REPLACE FUNCTION public.ts_courier_stop(p_order uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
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
end $function$;
