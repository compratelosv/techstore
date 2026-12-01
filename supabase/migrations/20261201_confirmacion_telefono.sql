-- 2026-12-01 · Confirmación por teléfono desde el panel
--
-- Cuando el cliente no responde el aviso, el transportista lo llama. Si contesta
-- y confirma, se marca desde la agenda del día. Queda registrado cómo confirmó.

alter table public.ts_orders add column if not exists pickup_confirm_channel text;

comment on column public.ts_orders.pickup_confirm_channel is
  'Como confirmó el cliente: cliente (web) | telefono (lo llamó el transportista) | puerta (escaneo).';

create or replace function public.ts_confirm_by_phone(p_order_id uuid, p_note text default null)
returns jsonb
language plpgsql security definer set search_path to 'public','pg_temp'
as $$
declare
  v_o ts_orders;
begin
  if not ts_is_staff() then
    raise exception 'Solo el personal' using errcode = '42501';
  end if;

  select * into v_o from ts_orders where id = p_order_id for update;
  if not found then raise exception 'Ese pedido no existe'; end if;
  if v_o.status in ('entregado','cancelado','reembolsado') then
    raise exception 'Ese pedido ya está cerrado';
  end if;

  update ts_orders
  set pickup_confirmed_at = now(),
      pickup_confirm_channel = 'telefono',
      updated_at = now()
  where id = p_order_id;

  -- el aviso pendiente del cliente queda resuelto: ya no tiene que responder
  update ts_messages
  set action_result = 'confirmado_telefono', action_at = now(), read_at = coalesce(read_at, now())
  where order_id = p_order_id and action = 'confirmar_entrega' and action_result is null;

  insert into ts_order_events (order_id, from_status, to_status, note, user_id)
  values (p_order_id, v_o.status, v_o.status,
          coalesce(nullif(trim(p_note), ''), 'El transportista confirmó por teléfono'), auth.uid());

  return jsonb_build_object('ok', true, 'code', v_o.code);
end $$;

grant execute on function public.ts_confirm_by_phone(uuid, text) to authenticated;

-- La agenda del día ya devuelve customer_phone; el panel ahora lo muestra como
-- enlace tel: y ofrece el botón de confirmación por llamada.
