-- Añade client_confirm / client_confirmed_at a la ruta del transportista (2026-12-17).
-- El portal de transporte usa ts_courier_route_v2 → ts_courier_route. Con esto el
-- frontend ve el estado de confirmación de cada pedido de la jornada.

create or replace function public.ts_courier_route(p_scope text default 'today')
returns jsonb
language plpgsql security definer set search_path = 'public','pg_temp'
as $$
declare v_estados ts_payment_status[];
begin
  if not ts_is_courier() then raise exception 'No autorizado' using errcode='42501'; end if;
  -- solo los pagos efectivamente cobrados cuentan
  v_estados := array['aprobado']::ts_payment_status[];
  return coalesce((
    select jsonb_agg(o || jsonb_build_object(
             'saldo', greatest(coalesce(t.cod_amount, t.total, 0)
                        - coalesce((select sum(p.amount) from ts_payments p
                                     where p.order_id = t.id and p.status = any(v_estados)),0), 0),
             'hora', (select to_char(s.start_time,'HH24:MI') from ts_delivery_slots s where s.id = t.slot_id),
             'fecha', (select to_char(s.slot_date,'DD/MM') from ts_delivery_slots s where s.id = t.slot_id),
             'client_confirm', t.client_confirm,
             'client_confirmed_at', t.client_confirmed_at)
           order by (select s.slot_date from ts_delivery_slots s where s.id = t.slot_id), t.code)
    from jsonb_array_elements(public.ts_courier_orders(p_scope)) o
    join ts_orders t on t.id = (o->>'id')::uuid
  ), '[]'::jsonb);
end
$$;
