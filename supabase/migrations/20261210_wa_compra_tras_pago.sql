-- 2026-12-10 — Confirmación de compra por WhatsApp DESPUÉS del pago
-- Antes: ts_wa_order_aviso enviaba 'compra' y 'ticket' en INSERT (al crear el pedido),
--         o sea ANTES de pagar. Ahora se envían cuando el estado pasa a 'pagado'.
create or replace function public.ts_wa_order_aviso()
returns trigger language plpgsql security definer set search_path to 'public','pg_temp'
as $function$
begin
  if tg_op = 'UPDATE' and new.status is distinct from old.status then
    if new.status = 'pagado' then
      perform public.ts_wa_aviso(new.id, 'compra');
      perform public.ts_wa_aviso(new.id, 'ticket');
    elsif new.status = 'listo' then
      perform public.ts_wa_aviso(new.id, 'listo');
    elsif new.status = 'entregado' then
      perform public.ts_emitir_factura(new.id, 'CF');
      perform public.ts_wa_aviso(new.id, 'entregado');
      perform public.ts_wa_aviso(new.id, 'factura');
    end if;
  end if;
  return new;
end $function$;
