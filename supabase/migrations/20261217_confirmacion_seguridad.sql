-- Cierra el acceso público a las funciones del flujo de confirmación (2026-12-17).
-- Las RPC de WhatsApp (ts_client_confirm, ts_reschedule_from_wa, ts_slots_reagenda_wa)
-- solo deben ser ejecutables por el webhook (service_role). ts_wa_confirmaciones la
-- dispara el cron (postgres). ts_jornada_resumen la lee el transportista autenticado.

revoke execute on function public.ts_client_confirm(uuid, text) from public, anon, authenticated;
revoke execute on function public.ts_reschedule_from_wa(uuid, uuid) from public, anon, authenticated;
revoke execute on function public.ts_slots_reagenda_wa(uuid) from public, anon, authenticated;
revoke execute on function public.ts_wa_confirmaciones(text) from public, anon, authenticated;
revoke execute on function public.ts_jornada_resumen(uuid, date, text) from public, anon;

grant execute on function public.ts_client_confirm(uuid, text) to service_role;
grant execute on function public.ts_reschedule_from_wa(uuid, uuid) to service_role;
grant execute on function public.ts_slots_reagenda_wa(uuid) to service_role;
grant execute on function public.ts_wa_confirmaciones(text) to service_role;
grant execute on function public.ts_jornada_resumen(uuid, date, text) to authenticated, service_role;

-- ts_jornada_resumen: solo el propio transportista o staff puede ver su jornada.
create or replace function public.ts_jornada_resumen(p_courier_id uuid, p_fecha date, p_bloque text default null)
returns jsonb
language plpgsql stable security definer set search_path = 'public','pg_temp'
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
    and o.status not in ('cancelado','reembolsado','devuelto');
  return jsonb_build_object('courier_id', p_courier_id, 'fecha', p_fecha, 'bloque', p_bloque,
    'total', coalesce(v_total,0), 'confirmados', coalesce(v_conf,0), 'no_asisten', coalesce(v_no,0), 'sin_responder', coalesce(v_sin,0),
    'decision', case when coalesce(v_conf,0) >= 1 then 'sale' else 'no_sale' end);
end
$$;
