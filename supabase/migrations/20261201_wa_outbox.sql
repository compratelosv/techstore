-- El buzón de salida pasa a registrar el resultado real del proveedor.
-- Aditivo: no toca las filas existentes.

alter table public.ts_outbound_messages
  add column if not exists provider_id text,
  add column if not exists error text,
  add column if not exists sent_at timestamptz,
  add column if not exists attempts integer not null default 0,
  add column if not exists template_lang text default 'es';

create index if not exists ts_outbound_messages_status_idx
  on public.ts_outbound_messages (status, created_at desc);

create index if not exists ts_outbound_messages_provider_idx
  on public.ts_outbound_messages (provider_id);

comment on column public.ts_outbound_messages.status is
  'sin_configurar | enviado | entregado | leido | error';
comment on column public.ts_outbound_messages.provider_id is
  'wamid que devuelve Meta; sirve para casar los avisos del webhook';
