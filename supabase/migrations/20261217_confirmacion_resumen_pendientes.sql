-- Corrige ts_jornada_resumen: cuenta solo pedidos pendientes de entregar (listo/en_ruta),
-- igual que el cron ts_wa_confirmaciones. Así el banner en vivo no distorsiona el total
-- con pedidos ya entregados. (2026-12-17)

create or replace function public.ts_jornada_resumen(p_courier_id uuid, p_fecha date, p_bloque text default null)
returns jsonb
language plpgsql stable security definer set search_path to 'public','pg_temp'
as $$
declare
  v_total int; v_conf int; v_no int; v_sin int;
begin
  if not (auth.uid() = p_courier_id or public.ts_is_staff()) then
    raise exception 'No autorizado para ver esta jornada' using errcode = '42501';
  end if;
  select count(*), count(*) filter (where o.client_confirm = 'confirmado'),
         count(*) filter (where o.client_confirm = 'no_asiste'),
         count(*) filter (where o.client_confirm is null)
  into v_total, v_conf, v_no, v_sin
  from ts_orders o join ts_delivery_slots s on s.id = o.slot_id
  where o.courier_id = p_courier_id and s.slot_date = p_fecha
    and (p_bloque is null or ts_slot_block(s.start_time) = p_bloque)
    and o.status in ('listo','en_ruta');
  return jsonb_build_object('courier_id', p_courier_id, 'fecha', p_fecha, 'bloque', p_bloque,
    'total', coalesce(v_total,0), 'confirmados', coalesce(v_conf,0), 'no_asisten', coalesce(v_no,0), 'sin_responder', coalesce(v_sin,0),
    'decision', case when coalesce(v_conf,0) >= 1 then 'sale' else 'no_sale' end);
end
$$;
