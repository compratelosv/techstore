-- Reporte agrupado: un solo envío puede cubrir varios productos del pedido.
-- Cada producto conserva su propio cálculo (descuento, opciones), pero comparten
-- un group_id para que Gerencia vea un caso y lo apruebe de una vez.
alter table public.ts_incidents add column if not exists group_id uuid;
create index if not exists ts_incidents_group_idx on public.ts_incidents (group_id);

create or replace function public.ts_incident_create_group(
  p_items uuid[], p_severity text, p_description text, p_photo_path text default null
) returns jsonb language plpgsql security definer set search_path to 'public','pg_temp' as $f$
declare
  v_group uuid := gen_random_uuid();
  v_inc ts_incidents;
  v_res jsonb := '[]'::jsonb;
  v_it uuid;
  v_ord uuid;
begin
  if coalesce(array_length(p_items, 1), 0) = 0 then
    raise exception 'Marcá al menos un producto';
  end if;

  select order_id into v_ord from ts_order_items where id = p_items[1];
  if v_ord is null then raise exception 'La línea del pedido no existe'; end if;
  if exists (select 1 from ts_order_items where id = any(p_items) and order_id <> v_ord) then
    raise exception 'Los productos deben ser del mismo pedido';
  end if;

  foreach v_it in array p_items loop
    -- reutiliza las validaciones y el cálculo de descuento de siempre
    v_inc := ts_incident_create(v_it, p_severity, p_description, p_photo_path);
    update ts_incidents set group_id = v_group where id = v_inc.id;
    insert into ts_incident_items (incident_id, order_item_id, qty_damaged, severity)
      select v_inc.id, v_it, coalesce(q.qty, 1), p_severity::ts_incident_severity
      from ts_order_items q where q.id = v_it
      on conflict (incident_id, order_item_id) do nothing;
    v_res := v_res || jsonb_build_object('id', v_inc.id, 'code', v_inc.code, 'product_name', v_inc.product_name);
  end loop;

  return jsonb_build_object('group_id', v_group, 'productos', array_length(p_items, 1), 'casos', v_res);
end $f$;

grant execute on function public.ts_incident_create_group(uuid[], text, text, text) to authenticated;

-- Historial por línea: un caso resuelto no impide reportar de nuevo.
-- La unicidad se aplica solo a los casos vivos.
alter table public.ts_incidents drop constraint if exists ts_incidents_order_item_id_key;
drop index if exists public.ts_incidents_item_live_uidx;
create unique index ts_incidents_item_live_uidx on public.ts_incidents (order_item_id)
  where status not in ('resuelto', 'anulado');

-- El aviso del transportista cuenta grupos, no casos sueltos
create or replace function public.ts_courier_open_incidents()
returns jsonb language sql stable security definer set search_path to 'public','pg_temp' as $f$
  select coalesce(jsonb_agg(jsonb_build_object(
    'order_id', i.order_id, 'incident_id', i.id, 'group_id', i.group_id,
    'code', i.code, 'product_name', i.product_name, 'status', i.status,
    'severity', i.severity, 'requires_approval', coalesce(i.requires_approval, false)
  ) order by i.created_at), '[]'::jsonb)
  from public.ts_incidents i
  join public.ts_orders o on o.id = i.order_id
  where o.courier_id = auth.uid()
    and i.status not in ('resuelto', 'anulado');
$f$;
