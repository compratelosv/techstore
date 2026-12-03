-- =====================================================================
-- MENSAJERIA  ·  4 tablas
-- =====================================================================
-- Generado por `tools/generar_migraciones.py` desde db/ESQUEMA-COMPLETO.sql:
-- el texto es el que devuelve Postgres al describir su propio catálogo.
--
-- Tablas: ts_messages, ts_notifications, ts_wa_inbox, ts_outbound_messages
-- Idempotente sin borrar nada (create ... if not exists y bloques condicionales).
-- =====================================================================


-- ---- funciones que usan estas tablas (RLS y disparadores) ----

CREATE OR REPLACE FUNCTION public.ts_is_staff()
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
  select exists (select 1 from ts_profiles p where p.id = auth.uid()
                 and p.role in ('admin','operador','cajero','vendedor'));

-- ---- tablas ----

CREATE TABLE IF NOT EXISTS public.ts_messages (
  id uuid not null default gen_random_uuid(),
  user_id uuid not null,
  order_id uuid,
  kind text not null,
  title text not null,
  body text not null,
  action text,
  action_due_at timestamp with time zone,
  action_result text,
  action_at timestamp with time zone,
  channel text not null default 'web'::text,
  dedupe_key text,
  read_at timestamp with time zone,
  created_at timestamp with time zone not null default now()
);

CREATE TABLE IF NOT EXISTS public.ts_notifications (
  id uuid not null default gen_random_uuid(),
  order_id uuid,
  user_id uuid,
  channel text not null default 'whatsapp'::text,
  kind text not null,
  to_phone text,
  body text,
  status text not null default 'simulado'::text,
  created_at timestamp with time zone not null default now()
);

CREATE TABLE IF NOT EXISTS public.ts_wa_inbox (
  id uuid not null default gen_random_uuid(),
  phone text not null,
  name text,
  body text,
  kind text default 'text'::text,
  provider_id text,
  order_id uuid,
  read_at timestamp with time zone,
  raw jsonb,
  created_at timestamp with time zone not null default now()
);

CREATE TABLE IF NOT EXISTS public.ts_outbound_messages (
  id uuid not null default gen_random_uuid(),
  user_id uuid,
  order_id uuid,
  channel text not null default 'whatsapp'::text,
  template text,
  phone text,
  body text,
  status text not null default 'simulado'::text,
  created_at timestamp with time zone not null default now(),
  provider_id text,
  error text,
  sent_at timestamp with time zone,
  attempts integer not null default 0,
  template_lang text default 'es'::text
);

-- ---- claves primarias, únicas y de control ----

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_messages_dedupe_key_key'
                 and conrelid = 'public.ts_messages'::regclass) then
    alter table public.ts_messages add constraint ts_messages_dedupe_key_key UNIQUE (dedupe_key);
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_messages_pkey'
                 and conrelid = 'public.ts_messages'::regclass) then
    alter table public.ts_messages add constraint ts_messages_pkey PRIMARY KEY (id);
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_notifications_pkey'
                 and conrelid = 'public.ts_notifications'::regclass) then
    alter table public.ts_notifications add constraint ts_notifications_pkey PRIMARY KEY (id);
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_notifications_status_check'
                 and conrelid = 'public.ts_notifications'::regclass) then
    alter table public.ts_notifications add constraint ts_notifications_status_check CHECK ((status = ANY (ARRAY['simulado'::text, 'enviado'::text, 'fallido'::text])));
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_wa_inbox_pkey'
                 and conrelid = 'public.ts_wa_inbox'::regclass) then
    alter table public.ts_wa_inbox add constraint ts_wa_inbox_pkey PRIMARY KEY (id);
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_outbound_messages_pkey'
                 and conrelid = 'public.ts_outbound_messages'::regclass) then
    alter table public.ts_outbound_messages add constraint ts_outbound_messages_pkey PRIMARY KEY (id);
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_outbound_messages_status_check'
                 and conrelid = 'public.ts_outbound_messages'::regclass) then
    alter table public.ts_outbound_messages add constraint ts_outbound_messages_status_check CHECK ((status = ANY (ARRAY['sin_configurar'::text, 'pendiente'::text, 'enviado'::text, 'entregado'::text, 'leido'::text, 'error'::text, 'simulado'::text])));
  end if;
end $$;

-- ---- índices ----

CREATE INDEX IF NOT EXISTS ts_messages_order_idx ON public.ts_messages USING btree (order_id);
CREATE INDEX IF NOT EXISTS ts_messages_user_idx ON public.ts_messages USING btree (user_id, created_at DESC);
CREATE INDEX IF NOT EXISTS idx_notif_order ON public.ts_notifications USING btree (order_id);
CREATE INDEX IF NOT EXISTS ts_wa_inbox_created_idx ON public.ts_wa_inbox USING btree (created_at DESC);
CREATE INDEX IF NOT EXISTS ts_wa_inbox_phone_idx ON public.ts_wa_inbox USING btree (phone);
CREATE UNIQUE INDEX IF NOT EXISTS ts_wa_inbox_provider_idx ON public.ts_wa_inbox USING btree (provider_id) WHERE (provider_id IS NOT NULL);
CREATE INDEX IF NOT EXISTS ts_outbound_messages_provider_idx ON public.ts_outbound_messages USING btree (provider_id);
CREATE INDEX IF NOT EXISTS ts_outbound_messages_status_idx ON public.ts_outbound_messages USING btree (status, created_at DESC);

-- ---- seguridad por fila ----

ALTER TABLE public.ts_messages ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.ts_notifications ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.ts_wa_inbox ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.ts_outbound_messages ENABLE ROW LEVEL SECURITY;

-- ---- políticas de acceso ----

DROP POLICY IF EXISTS "ts_messages_mark" ON public.ts_messages;
create policy ts_messages_mark on public.ts_messages for all to public using ((user_id = auth.uid())) with check ((user_id = auth.uid()));

DROP POLICY IF EXISTS "ts_messages_read" ON public.ts_messages;
create policy ts_messages_read on public.ts_messages for all to public using (((user_id = auth.uid()) OR ts_is_staff()));

DROP POLICY IF EXISTS "ts_notif_own" ON public.ts_notifications;
create policy ts_notif_own on public.ts_notifications for all to authenticated using (((user_id = auth.uid()) OR ts_is_staff()));

DROP POLICY IF EXISTS "ts_wa_inbox_staff_read" ON public.ts_wa_inbox;
create policy ts_wa_inbox_staff_read on public.ts_wa_inbox for all to authenticated using (ts_is_staff());

DROP POLICY IF EXISTS "ts_wa_inbox_staff_update" ON public.ts_wa_inbox;
create policy ts_wa_inbox_staff_update on public.ts_wa_inbox for all to authenticated using (ts_is_staff()) with check (ts_is_staff());

DROP POLICY IF EXISTS "ts_outmsg_staff" ON public.ts_outbound_messages;
create policy ts_outmsg_staff on public.ts_outbound_messages for all to public using ((ts_is_staff() OR (user_id = auth.uid())));
