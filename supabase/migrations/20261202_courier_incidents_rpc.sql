-- El transportista necesita ver las contingencias abiertas de SUS pedidos para
-- saber que una ficha está bloqueada. No se abre la tabla ts_incidents (la
-- política solo deja pasar a personal y al cliente dueño): se expone por función
-- únicamente lo mínimo para avisar y bloquear.
create or replace function public.ts_courier_open_incidents()
returns jsonb language sql stable security definer set search_path to 'public','pg_temp' as $f$
  select coalesce(jsonb_agg(jsonb_build_object(
    'order_id', i.order_id,
    'incident_id', i.id,
    'code', i.code,
    'product_name', i.product_name,
    'status', i.status,
    'severity', i.severity,
    'requires_approval', coalesce(i.requires_approval, false)
  ) order by i.created_at), '[]'::jsonb)
  from public.ts_incidents i
  join public.ts_orders o on o.id = i.order_id
  where o.courier_id = auth.uid()
    and i.status not in ('resuelto', 'anulado');
$f$;

grant execute on function public.ts_courier_open_incidents() to authenticated;
