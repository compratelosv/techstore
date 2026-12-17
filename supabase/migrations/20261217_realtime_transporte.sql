-- Tiempo real en el portal de transporte (/transporte/).
--
-- Supabase Realtime filtra los eventos por RLS: si el transportista no puede
-- hacer SELECT de la fila, no recibe su evento (aunque el canal diga SUBSCRIBED).
-- La política ts_orders_read cubre dueño/manager/cajero, pero NO al transportista;
-- por eso el portal no se enteraba de los cambios hasta recargar a mano.
--
-- Acá se le permite leer SOLO los pedidos que le están asignados (courier_id).

drop policy if exists ts_orders_courier_read on public.ts_orders;

create policy ts_orders_courier_read on public.ts_orders
  for select to authenticated
  using (courier_id = auth.uid() and ts_is_courier());
