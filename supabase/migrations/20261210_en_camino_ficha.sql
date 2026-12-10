-- 20261210 — Aviso WhatsApp 'en_camino' (sale a ruta con el transportista) + Ficha de entrega
--
-- 1) El disparador ts_wa_order_aviso ahora avisa cuando el pedido pasa a 'en_ruta'
--    (lo dispara ts_courier_scan al escanear todos los bultos de un pedido).
-- 2) ts_handover_sheet() arma la constancia/historial: qué bultos se entregaron
--    (escaneados, fase 'carga') a cada transportista en una fecha.

create or replace function public.ts_wa_order_aviso()
returns trigger language plpgsql security definer set search_path to 'public','pg_temp'
as $$
begin
  if tg_op = 'UPDATE' and new.status is distinct from old.status then
    if new.status = 'pagado' then
      perform public.ts_wa_aviso(new.id, 'compra');
      perform public.ts_wa_aviso(new.id, 'ticket');
    elsif new.status = 'listo' then
      perform public.ts_wa_aviso(new.id, 'listo');
    elsif new.status = 'en_ruta' then
      perform public.ts_wa_aviso(new.id, 'en_camino');
    elsif new.status = 'entregado' then
      perform public.ts_emitir_factura(new.id, 'CF');
      perform public.ts_wa_aviso(new.id, 'entregado');
      perform public.ts_wa_aviso(new.id, 'factura');
    end if;
  end if;
  return new;
end $$;

create or replace function public.ts_handover_sheet(
  p_date date default (now() at time zone 'America/El_Salvador')::date,
  p_courier uuid default null
) returns jsonb language plpgsql stable security definer set search_path to 'public','pg_temp'
as $$
declare v_rows jsonb;
begin
  if not ts_is_staff() then
    raise exception 'Solo el personal ve la ficha' using errcode='42501';
  end if;
  with sc as (
    select s.order_id, s.package_id,
           min(s.created_at) at time zone 'America/El_Salvador' as at
      from ts_delivery_scans s
     where s.phase = 'carga'
       and (s.created_at at time zone 'America/El_Salvador')::date = p_date
     group by s.order_id, s.package_id
  )
  select coalesce(jsonb_agg(ord order by cod), '[]'::jsonb) into v_rows
    from (
      select o.code as cod, o.courier_id,
        jsonb_build_object(
          'courier_id', o.courier_id,
          'courier_name', (select full_name from ts_profiles where id = o.courier_id),
          'order_code', o.code,
          'customer', o.customer_name,
          'total_bultos', (select count(*) from ts_packages where order_id = o.id),
          'scanned_bultos', (select count(*) from sc where sc.order_id = o.id),
          'bultos', (select jsonb_agg(jsonb_build_object(
                       'seq', pk.seq, 'qr_code', pk.qr_code,
                       'scanned_at', to_char(sc.at, 'HH24:MI')) order by pk.seq)
                       from sc join ts_packages pk on pk.id = sc.package_id
                      where sc.order_id = o.id)
        ) as ord
      from ts_orders o
      where (p_courier is null or o.courier_id = p_courier)
        and exists (select 1 from sc where sc.order_id = o.id)
    ) t;
  return jsonb_build_object('date', to_char(p_date, 'YYYY-MM-DD'), 'orders', v_rows);
end $$;

grant execute on function public.ts_handover_sheet(date, uuid) to authenticated;
