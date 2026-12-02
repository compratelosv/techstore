-- 2026-12-02 · Fase automática desde el acta y oferta editable por el CEO
-- Aplicado en Supabase (hnpjkaiylibjnrqgfiku) y verificado con prueba transaccional.

-- 1) La fase del caso y el área responsable salen del acta vigente, no del reportante.
--    Si el pedido no tiene actas todavía, se deduce del estado del pedido.
create or replace function public.ts_incident_create(p_item uuid, p_severity text, p_description text, p_photo_path text default null)
returns ts_incidents language plpgsql security definer set search_path to 'public','pg_temp' as $function$
declare v_it record; v_ord record; v_cfg jsonb; v_pct numeric := 0; v_cap numeric; v_inc ts_incidents; v_func boolean;
        v_cust uuid; v_phase public.ts_custody_phase; v_area text;
begin
  if p_severity not in ('leve','moderado','grave','no_funcional') then raise exception 'Gravedad no válida'; end if;
  if coalesce(trim(p_description),'') = '' then raise exception 'Describe el daño'; end if;

  select * into v_it from ts_order_items where id = p_item;
  if not found then raise exception 'La línea del pedido no existe'; end if;
  select * into v_ord from ts_orders where id = v_it.order_id;

  if not ts_is_staff() and v_ord.courier_id is distinct from auth.uid() then
    raise exception 'Solo el personal o el transportista asignado reporta contingencias' using errcode='42501';
  end if;

  if v_ord.status in ('entregado','cancelado','reembolsado') then
    raise exception 'El pedido ya está en estado %', v_ord.status;
  end if;
  if exists (select 1 from ts_incidents where order_item_id = p_item and status not in ('resuelto','anulado')) then
    raise exception 'Esa línea ya tiene una contingencia abierta';
  end if;

  v_cfg := ts_incident_cfg();
  v_func := p_severity <> 'no_funcional';
  if v_func then v_pct := coalesce((v_cfg->>p_severity)::numeric, 0); end if;

  select contingency_cap into v_cap from ts_products where id = v_it.product_id;
  if v_cap is not null and v_pct > v_cap then v_pct := v_cap; end if;

  insert into ts_incidents (order_id, order_item_id, product_id, sku, product_name, qty,
      severity, functional, description, unit_price, discount_pct, discount_amount, reported_by)
  values (v_it.order_id, v_it.id, v_it.product_id, v_it.sku, v_it.name, v_it.qty,
      p_severity::ts_incident_severity, v_func, p_description, v_it.unit_price, v_pct,
      round(v_it.unit_price * v_it.qty * v_pct / 100.0, 2), auth.uid())
  returning * into v_inc;

  -- la fase y la responsabilidad salen del acta vigente, no de quien reporta
  select c.id, c.phase, c.to_area into v_cust, v_phase, v_area
    from ts_custody c where c.order_id = v_it.order_id
    order by c.signed_at desc limit 1;
  if v_phase is null then
    if v_ord.status = 'en_ruta' then
      v_phase := 'en_ruta'; v_area := 'transporte';
    else
      v_phase := 'bodega_interna'; v_area := 'bodega';
    end if;
  end if;
  update ts_incidents set phase = v_phase, custody_id = v_cust, area_responsable = v_area
   where id = v_inc.id;
  v_inc.phase := v_phase;

  if p_photo_path is not null then
    insert into ts_incident_docs (incident_id, kind, file_path, uploaded_by)
    values (v_inc.id, 'foto', p_photo_path, auth.uid());
  end if;

  insert into ts_incident_events (incident_id, to_status, note, user_id)
  values (v_inc.id, 'reportado', 'Daño ' || p_severity || ': ' || p_description, auth.uid());
  return v_inc;
end $function$;

-- 2) El gerente ajusta la oferta antes de enviarla: p_options reemplaza la lista calculada.
--    Si cambia el descuento, ese número manda también en ts_incidents (pct y monto).
drop function if exists public.ts_incident_offer(uuid);

create function public.ts_incident_offer(p_id uuid, p_options jsonb default null)
returns jsonb language plpgsql security definer set search_path to 'public','pg_temp' as $f$
declare i ts_incidents; v_snap jsonb; v_desc jsonb; v_limite timestamptz; v_dia date; v_tok uuid;
begin
  if not ts_is_staff() then raise exception 'Solo el personal' using errcode='42501'; end if;
  select * into i from ts_incidents where id = p_id for update;
  if not found then raise exception 'No encontrado'; end if;

  if i.status::text = 'reportado' and not coalesce(i.requires_approval, false) then
    if not exists (select 1 from ts_incident_docs where incident_id = p_id) then
      raise exception 'Sube la foto del daño antes de enviarlo al cliente';
    end if;
    update ts_incidents set authorized_by = auth.uid(), authorized_at = now() where id = p_id;
    select * into i from ts_incidents where id = p_id;
  elsif i.status::text <> 'autorizado' and i.status::text <> 'notificado' then
    raise exception 'El caso no está autorizado (está en %)', i.status;
  end if;

  if p_options is null then
    v_snap := coalesce(nullif(i.offer_snapshot, '{}'::jsonb), ts_incident_options(p_id));
  else
    if jsonb_typeof(p_options) <> 'array' or jsonb_array_length(p_options) = 0 then
      raise exception 'La oferta necesita al menos una opción';
    end if;
    if jsonb_array_length(p_options) > 6 then raise exception 'Máximo 6 opciones'; end if;
    if exists (select 1 from jsonb_array_elements(p_options) e
               where not (e ? 'action') or not (e ? 'label')) then
      raise exception 'Cada opción necesita acción y texto';
    end if;
    v_snap := ts_incident_options(p_id) || jsonb_build_object('options', p_options);
    select e into v_desc from jsonb_array_elements(p_options) e where e->>'action' = 'descuento' limit 1;
    if v_desc is not null then
      v_snap := v_snap || jsonb_build_object(
        'pct', coalesce((v_desc->>'pct')::numeric, (v_snap->>'pct')::numeric),
        'monto', coalesce((v_desc->>'monto')::numeric, (v_snap->>'monto')::numeric));
      update ts_incidents set
        discount_pct = coalesce((v_desc->>'pct')::numeric, discount_pct),
        discount_amount = coalesce((v_desc->>'monto')::numeric, discount_amount)
      where id = p_id;
    end if;
  end if;

  v_dia := (now() at time zone 'America/El_Salvador')::date;
  v_limite := ((ts_next_delivery_day(v_dia) + time '23:59:59') at time zone 'America/El_Salvador');

  -- el enlace que recibe el cliente (esta fila es la que lee ts_incident_public)
  insert into ts_incident_offers (incident_id, options)
  values (p_id, coalesce(v_snap->'options', '[]'::jsonb))
  returning token into v_tok;

  update ts_incidents set status='notificado'::ts_incident_status, offered_at=now(),
    expires_at=v_limite, offer_snapshot = v_snap where id = p_id;

  insert into ts_order_events(order_id, note, user_id)
  values (i.order_id, 'Opciones ofrecidas al cliente · ' || i.product_name ||
          ' · vence ' || to_char(v_limite at time zone 'America/El_Salvador','DD/MM HH24:MI'), auth.uid());

  return jsonb_build_object('ok',true,'token',v_tok,'expires_at',v_limite,'options',v_snap);
end $f$;

grant execute on function public.ts_incident_offer(uuid, jsonb) to authenticated;

-- 3) La bandeja de Gerencia entrega también group_id, phase y area_responsable
--    (antes el panel tenía que ir a buscar el grupo por separado).
create or replace function public.ts_admin_incidents(p_scope text default 'abiertos')
returns jsonb language plpgsql security definer set search_path to 'public','pg_temp' as $f$
begin
  if not ts_is_staff() then raise exception 'Solo el personal' using errcode='42501'; end if;
  return coalesce((
    select jsonb_agg(jsonb_build_object(
      'id', i.id, 'code', i.code, 'order_code', o.code, 'product_name', i.product_name,
      'sku', i.sku, 'severity', i.severity, 'description', i.description,
      'status', i.status, 'customer_action', i.customer_action,
      'compensation_mode', i.compensation_mode, 'discount_pct', i.discount_pct,
      'discount_amount', i.discount_amount, 'refund_amount', i.refund_amount,
      'coupon_code', i.coupon_code,
      'requires_approval', i.requires_approval, 'approval_reason', i.approval_reason,
      'customer', o.customer_name, 'phone', o.customer_phone,
      'courier', p.full_name, 'notes', i.notes,
      'units_damaged', i.units_damaged, 'liquidation_pct', i.liquidation_pct,
      'stock_hoy', pr.stock, 'kind', pr.product_kind, 'damaged_price', pr.damaged_price,
      'photos', i.notes, 'cash_paid_at', i.cash_paid_at,
      'expires_at', i.expires_at, 'offered_at', i.offered_at,
      'created_at', i.created_at, 'resolved_at', i.resolved_at,
      'group_id', i.group_id, 'phase', i.phase, 'area_responsable', i.area_responsable,
      'options', i.offer_snapshot) order by i.created_at desc)
    from ts_incidents i
    join ts_orders o on o.id = i.order_id
    left join ts_profiles p on p.id = i.reported_by
    left join ts_products pr on pr.id = i.product_id
    where case p_scope
      when 'abiertos' then i.status in ('reportado','esperando_datos','necesita_datos','autorizado','notificado','decidido','esperando_stock')
      when 'aprobacion' then i.status in ('reportado','esperando_datos','necesita_datos') and i.requires_approval
      when 'cerrados' then i.status in ('resuelto','anulado')
      when 'efectivo' then i.compensation_mode = 'efectivo' and i.cash_paid_at is null
      else true end
  ), '[]'::jsonb);
end $f$;

-- 4) Dos funciones llamadas ts_incident_decide convivían (una por token, la del cliente;
--    otra por id, la de la cuenta). La segunda tenía p_pago con DEFAULT, así que la llamada
--    con dos argumentos era AMBIGUA y fallaba con «function ... is not unique».
--    Se recreó sin DEFAULT: 2 argumentos → versión por token; 3 → versión por id.
drop function if exists public.ts_incident_decide(uuid, text, text);

create function public.ts_incident_decide(p_id uuid, p_action text, p_pago text)
returns jsonb language plpgsql security definer set search_path to 'public','pg_temp' as $function$
declare i ts_incidents; v_opts jsonb; v_monto numeric; v_pct int; v_ok boolean := false;
begin
  select * into i from ts_incidents where id = p_id for update;
  if not found then raise exception 'No encontrado'; end if;
  if not (ts_is_staff() or exists (select 1 from ts_orders o where o.id = i.order_id and o.user_id = auth.uid())) then
    raise exception 'No autorizado' using errcode='42501';
  end if;
  if i.status::text not in ('notificado','decidido') then
    raise exception 'El caso no está en oferta (está en %)', i.status;
  end if;

  v_opts := coalesce(i.offer_snapshot, '{}'::jsonb);
  select true into v_ok from jsonb_array_elements(coalesce(v_opts->'options','[]'::jsonb)) e
   where e->>'action' = p_action limit 1;
  if not coalesce(v_ok,false) then raise exception 'Esa opción no se le ofreció al cliente'; end if;
  if p_action = 'descuento' and coalesce(p_pago,'') not in ('efectivo','transferencia','cupon') then
    raise exception 'Elegí cómo recibir el descuento: efectivo, transferencia o cupón';
  end if;

  v_pct := coalesce((v_opts->>'pct')::int, ts_incident_compensation(i.severity));
  v_monto := coalesce((v_opts->>'monto')::numeric,
    round(coalesce(i.unit_price,0) * v_pct / 100.0, 2));

  update ts_incidents set
    customer_action = p_action::ts_incident_action,
    compensation_mode = case when p_action='descuento' then p_pago else null end,
    discount_pct = case when p_action='descuento' then v_pct else discount_pct end,
    discount_amount = case when p_action='descuento' then v_monto else discount_amount end,
    status = 'decidido'::ts_incident_status, decided_at = now()
   where id = p_id;

  insert into ts_order_events(order_id, note, user_id)
  values (i.order_id, 'El cliente eligió: ' || p_action ||
          case when p_action='descuento' then ' (' || p_pago || ')' else '' end ||
          ' · ' || i.product_name, auth.uid());

  return jsonb_build_object('ok',true,'action',p_action,'monto',v_monto,'mode',p_pago,
    'requiere_pago_en_mano', p_action='descuento' and p_pago='efectivo');
end $function$;

grant execute on function public.ts_incident_decide(uuid, text, text) to authenticated;
