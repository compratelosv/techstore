-- La cita de entrega deja de ser un texto fijo y viaja con el pedido.
-- Aditivo: solo agrega la clave 'entrega' al JSON que ya devolvía el RPC.
--
-- Antes el panel del cliente escribía "Retiro en tienda (Metrocentro / Plaza Merliot)"
-- sin importar cuál de los dos puntos era, y no decía ni el día ni la hora.
create or replace function public.ts_my_order_tracking(p_order_id uuid)
returns jsonb
language plpgsql
security definer
set search_path to 'public', 'pg_temp'
as $function$
declare v_uid uuid := auth.uid(); v_o ts_orders; v_items jsonb; v_ev jsonb; v_pkgs jsonb;
begin
  if v_uid is null then raise exception 'Inicia sesión primero' using errcode='28000'; end if;
  select * into v_o from ts_orders where id = p_order_id and user_id = v_uid;
  if not found then raise exception 'Ese pedido no es tuyo' using errcode='42501'; end if;

  select coalesce(jsonb_agg(jsonb_build_object(
           'name', i.name, 'sku', i.sku, 'qty', i.qty,
           'unit_price', i.unit_price, 'line_total', i.line_total,
           'product_id', i.product_id,
           'stock', (select p.stock from ts_products p where p.id = i.product_id),
           'active', (select p.active from ts_products p where p.id = i.product_id))
         order by i.name), '[]'::jsonb)
    into v_items from ts_order_items i where i.order_id = p_order_id;

  select coalesce(jsonb_agg(jsonb_build_object('from', e.from_status::text, 'to', e.to_status::text,
           'note', e.note, 'at', e.created_at) order by e.created_at), '[]'::jsonb)
    into v_ev from ts_order_events e where e.order_id = p_order_id;

  select coalesce(jsonb_agg(jsonb_build_object(
           'seq', pk.seq, 'label', coalesce(pk.label,'Bulto '||pk.seq),
           'qr_code', pk.qr_code,
           'items', (select coalesce(jsonb_agg(jsonb_build_object('name', i.name, 'qty', i.qty) order by i.name), '[]'::jsonb)
                       from ts_package_items pi join ts_order_items i on i.id = pi.order_item_id
                      where pi.package_id = pk.id))
           order by pk.seq), '[]'::jsonb)
    into v_pkgs from ts_packages pk where pk.order_id = p_order_id;

  return jsonb_build_object(
    'id', v_o.id, 'code', v_o.code, 'status', v_o.status::text,
    'total', v_o.total, 'subtotal', v_o.subtotal, 'discount', v_o.discount,
    'shipping_cost', v_o.shipping_cost, 'fulfillment', v_o.fulfillment::text,
    'created_at', v_o.created_at, 'paid_at', v_o.paid_at,
    'preparing_at', v_o.preparing_at, 'ready_at', v_o.ready_at,
    'delivered_at', v_o.delivered_at, 'cancelled_at', v_o.cancelled_at,
    'ship_line1', v_o.ship_line1, 'ship_city', v_o.ship_city,
    'entrega', case
      when v_o.slot_id is null then jsonb_build_object('tipo', v_o.fulfillment::text)
      else (
        select jsonb_build_object(
                 'tipo', v_o.fulfillment::text,
                 'fecha', s.slot_date,
                 'desde', to_char(s.start_time, 'HH24:MI'),
                 'hasta', to_char(s.end_time, 'HH24:MI'),
                 'punto', p.name,
                 'direccion', p.address)
          from ts_delivery_slots s
          left join ts_pickup_points p on p.id = coalesce(v_o.pickup_point_id, s.point_id)
         where s.id = v_o.slot_id)
    end,
    'items', v_items, 'events', v_ev, 'packages', v_pkgs);
end $function$;

-- ---------------------------------------------------------------------------
-- Fechas y horas en castellano, sin depender del locale del servidor
-- ---------------------------------------------------------------------------
create or replace function public.ts_fecha_hablada(p date)
returns text language sql immutable set search_path to 'public', 'pg_temp' as $$
  select case when p is null then null else
    (array['domingo','lunes','martes','miércoles','jueves','viernes','sábado'])[extract(dow from p)::int + 1]
    || ' ' || extract(day from p)::int || ' de '
    || (array['enero','febrero','marzo','abril','mayo','junio','julio',
              'agosto','septiembre','octubre','noviembre','diciembre'])[extract(month from p)::int]
  end
$$;

create or replace function public.ts_hora_hablada(p time)
returns text language sql immutable set search_path to 'public', 'pg_temp' as $$
  select case when p is null then null else
    (case when extract(hour from p)::int % 12 = 0 then 12 else extract(hour from p)::int % 12 end)::text
    || ':' || lpad(extract(minute from p)::int::text, 2, '0')
    || case when extract(hour from p) >= 12 then ' p.m.' else ' a.m.' end
  end
$$;

-- ---------------------------------------------------------------------------
-- ts_place_order guardaba la nota "Pedido creado · cita 2026-12-05 14:00".
-- Se cambia solo esa frase; si no aparece, aborta sin tocar la función.
-- ---------------------------------------------------------------------------
do $$
declare v_def text; v_new text;
begin
  select pg_get_functiondef(p.oid) into v_def
    from pg_proc p join pg_namespace n on n.oid = p.pronamespace
   where n.nspname = 'public' and p.proname = 'ts_place_order';

  v_new := replace(v_def,
    $t$' · cita ' || v_slot.slot_date || ' ' || to_char(v_slot.start_time,'HH24:MI')$t$,
    $r$' · entrega ' || ts_fecha_hablada(v_slot.slot_date) || ', ' || ts_hora_hablada(v_slot.start_time)$r$);

  if v_new = v_def then
    raise exception 'No se encontró la frase de la cita: no se tocó la función';
  end if;

  execute v_new;
end $$;
