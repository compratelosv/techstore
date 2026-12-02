-- Bandeja de entrada de WhatsApp.
-- Guarda lo que el cliente escribe, aunque todavía no exista una pantalla para leerlo.
-- No se reutiliza ts_messages: ahí user_id es obligatorio y el remitente puede no ser
-- un usuario registrado de la tienda.

create table if not exists public.ts_wa_inbox (
  id uuid primary key default gen_random_uuid(),
  phone text not null,
  name text,
  body text,
  kind text default 'text',
  provider_id text,
  order_id uuid references public.ts_orders(id) on delete set null,
  read_at timestamptz,
  raw jsonb,
  created_at timestamptz not null default now()
);

-- Meta puede reenviar el mismo evento: el wamid evita duplicados.
create unique index if not exists ts_wa_inbox_provider_idx
  on public.ts_wa_inbox (provider_id) where provider_id is not null;

create index if not exists ts_wa_inbox_created_idx
  on public.ts_wa_inbox (created_at desc);

create index if not exists ts_wa_inbox_phone_idx
  on public.ts_wa_inbox (phone);

alter table public.ts_wa_inbox enable row level security;

-- Solo el personal lee la bandeja. Los clientes no ven nada: la escritura la hace
-- la Edge Function con service_role, que salta RLS.
drop policy if exists ts_wa_inbox_staff_read on public.ts_wa_inbox;
create policy ts_wa_inbox_staff_read on public.ts_wa_inbox
  for select to authenticated using (public.ts_is_staff());

drop policy if exists ts_wa_inbox_staff_update on public.ts_wa_inbox;
create policy ts_wa_inbox_staff_update on public.ts_wa_inbox
  for update to authenticated using (public.ts_is_staff()) with check (public.ts_is_staff());

grant select, update on public.ts_wa_inbox to authenticated;

comment on table public.ts_wa_inbox is
  'Mensajes entrantes de WhatsApp (webhook de Meta). Solo el personal los lee.';
