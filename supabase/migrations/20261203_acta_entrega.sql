-- =====================================================================
-- Acta de entrega imprimible + cierre del bucket de entregas
-- Fecha: 2026-12-03
--
-- Contexto: las firmas y fotos de entrega viven en el bucket privado
-- `ts_entregas`, con la ruta `<order_id>/firma-…`, `<order_id>/foto-…`.
-- Las políticas originales solo miraban el bucket, así que CUALQUIER
-- usuario con sesión podía leer cualquier firma si conocía la ruta, y
-- cualquiera podía subir archivos. Aquí se limita a:
--   · personal de la tienda (ts_is_staff)  → todo
--   · el cliente dueño del pedido          → solo sus archivos
--   · el transportista asignado a ese pedido → solo los suyos
-- =====================================================================

-- Los chequeos van en funciones SECURITY DEFINER porque el RLS de
-- `ts_orders` le oculta al transportista los pedidos ya entregados:
-- sin esto, el transportista no podía ver ni su propia firma.
-- =====================================================================

create or replace function ts_puede_ver_entrega(p_ruta text)
returns boolean language sql stable security definer set search_path to 'public','pg_temp' as $$
  select ts_is_staff()
      or exists (
           select 1 from ts_orders o
            where o.id::text = split_part(p_ruta, '/', 1)
              and (o.user_id = auth.uid() or o.courier_id = auth.uid()));
$$;

create or replace function ts_puede_subir_entrega(p_ruta text)
returns boolean language sql stable security definer set search_path to 'public','pg_temp' as $$
  select ts_is_staff()
      or exists (
           select 1 from ts_orders o
            where o.id::text = split_part(p_ruta, '/', 1)
              and o.courier_id = auth.uid());
$$;

grant execute on function ts_puede_ver_entrega(text)   to authenticated;
grant execute on function ts_puede_subir_entrega(text) to authenticated;

drop policy if exists ts_entregas_read   on storage.objects;
drop policy if exists ts_entregas_insert on storage.objects;

create policy ts_entregas_read on storage.objects
for select to authenticated
using (bucket_id = 'ts_entregas' and ts_puede_ver_entrega(objects.name));

create policy ts_entregas_insert on storage.objects
for insert to authenticated
with check (bucket_id = 'ts_entregas' and ts_puede_subir_entrega(objects.name));

-- Comprobado después de aplicar (11 archivos en el bucket):
--   admin 11 · transportista asignado 11 · cliente A 9 · cliente B 2 · ajeno 0
--   cliente subiendo a un pedido ajeno → 42501 (rechazado)
