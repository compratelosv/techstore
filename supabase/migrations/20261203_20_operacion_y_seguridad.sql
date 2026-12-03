-- =====================================================================
-- OPERACION Y SEGURIDAD  ·  7 tablas
-- =====================================================================
-- Generado por `tools/generar_migraciones.py` desde db/ESQUEMA-COMPLETO.sql:
-- el texto es el que devuelve Postgres al describir su propio catálogo.
--
-- Tablas: ts_secrets, ts_settings, ts_admin_audit, ts_backup_config, ts_backup_runs, ts_help_articles, ts_customer_notes
-- Idempotente sin borrar nada (create ... if not exists y bloques condicionales).
-- =====================================================================


-- ---- funciones que usan estas tablas (RLS y disparadores) ----

CREATE OR REPLACE FUNCTION public.ts_is_admin()
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
  select exists (
    select 1 from ts_profiles p
    where p.id = auth.uid() and p.role = 'admin'
  );

CREATE OR REPLACE FUNCTION public.ts_is_manager()
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
  select exists (select 1 from ts_profiles p where p.id = auth.uid() and p.role in ('admin','operador'));

CREATE OR REPLACE FUNCTION public.ts_is_staff()
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
  select exists (select 1 from ts_profiles p where p.id = auth.uid()
                 and p.role in ('admin','operador','cajero','vendedor'));

-- ---- tablas ----

CREATE TABLE IF NOT EXISTS public.ts_secrets (
  key text not null,
  value text not null,
  updated_at timestamp with time zone not null default now(),
  updated_by uuid
);

CREATE TABLE IF NOT EXISTS public.ts_settings (
  key text not null,
  value jsonb not null,
  updated_at timestamp with time zone not null default now(),
  updated_by uuid
);

CREATE TABLE IF NOT EXISTS public.ts_admin_audit (
  id bigint not null default nextval('ts_admin_audit_id_seq'::regclass),
  actor_id uuid,
  actor_email text,
  action text not null,
  target_id uuid,
  target_email text,
  reason text not null,
  details jsonb not null default '{}'::jsonb,
  created_at timestamp with time zone not null default now()
);

CREATE TABLE IF NOT EXISTS public.ts_backup_config (
  id integer not null default 1,
  enabled boolean not null default true,
  frequency_hours integer not null default 24,
  run_at_time time without time zone not null default '23:00:00'::time without time zone,
  retention_days integer not null default 30,
  drive_folder text not null default 'TechStore Backups'::text,
  last_run_at timestamp with time zone,
  last_status text,
  last_error text,
  updated_at timestamp with time zone not null default now()
);

CREATE TABLE IF NOT EXISTS public.ts_backup_runs (
  id bigint not null default nextval('ts_backup_runs_id_seq'::regclass),
  started_at timestamp with time zone not null default now(),
  finished_at timestamp with time zone,
  trigger text not null default 'manual'::text,
  status text not null default 'corriendo'::text,
  tables_count integer,
  rows_count integer,
  bytes bigint,
  drive_file_id text,
  drive_link text,
  file_name text,
  error text,
  created_by uuid
);

CREATE TABLE IF NOT EXISTS public.ts_help_articles (
  id uuid not null default gen_random_uuid(),
  slug text not null,
  title text not null,
  moment text not null,
  body_md text not null,
  keywords text not null default ''::text,
  active boolean not null default true,
  sort integer not null default 100,
  views integer not null default 0,
  not_helpful integer not null default 0,
  created_at timestamp with time zone not null default now(),
  updated_at timestamp with time zone not null default now()
);

CREATE TABLE IF NOT EXISTS public.ts_customer_notes (
  id uuid not null default gen_random_uuid(),
  user_id uuid not null,
  note text not null,
  created_by uuid,
  created_at timestamp with time zone not null default now()
);

-- ---- claves primarias, únicas y de control ----

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_secrets_pkey'
                 and conrelid = 'public.ts_secrets'::regclass) then
    alter table public.ts_secrets add constraint ts_secrets_pkey PRIMARY KEY (key);
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_settings_pkey'
                 and conrelid = 'public.ts_settings'::regclass) then
    alter table public.ts_settings add constraint ts_settings_pkey PRIMARY KEY (key);
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_admin_audit_pkey'
                 and conrelid = 'public.ts_admin_audit'::regclass) then
    alter table public.ts_admin_audit add constraint ts_admin_audit_pkey PRIMARY KEY (id);
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_backup_config_frequency_hours_check'
                 and conrelid = 'public.ts_backup_config'::regclass) then
    alter table public.ts_backup_config add constraint ts_backup_config_frequency_hours_check CHECK (((frequency_hours >= 6) AND (frequency_hours <= 168)));
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_backup_config_id_check'
                 and conrelid = 'public.ts_backup_config'::regclass) then
    alter table public.ts_backup_config add constraint ts_backup_config_id_check CHECK ((id = 1));
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_backup_config_pkey'
                 and conrelid = 'public.ts_backup_config'::regclass) then
    alter table public.ts_backup_config add constraint ts_backup_config_pkey PRIMARY KEY (id);
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_backup_config_retention_days_check'
                 and conrelid = 'public.ts_backup_config'::regclass) then
    alter table public.ts_backup_config add constraint ts_backup_config_retention_days_check CHECK (((retention_days >= 3) AND (retention_days <= 365)));
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_backup_runs_pkey'
                 and conrelid = 'public.ts_backup_runs'::regclass) then
    alter table public.ts_backup_runs add constraint ts_backup_runs_pkey PRIMARY KEY (id);
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_backup_runs_status_check'
                 and conrelid = 'public.ts_backup_runs'::regclass) then
    alter table public.ts_backup_runs add constraint ts_backup_runs_status_check CHECK ((status = ANY (ARRAY['corriendo'::text, 'ok'::text, 'error'::text])));
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_backup_runs_trigger_check'
                 and conrelid = 'public.ts_backup_runs'::regclass) then
    alter table public.ts_backup_runs add constraint ts_backup_runs_trigger_check CHECK ((trigger = ANY (ARRAY['manual'::text, 'programado'::text])));
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_help_articles_moment_check'
                 and conrelid = 'public.ts_help_articles'::regclass) then
    alter table public.ts_help_articles add constraint ts_help_articles_moment_check CHECK ((moment = ANY (ARRAY['antes'::text, 'cuenta'::text, 'compra'::text, 'entrega'::text, 'despues'::text])));
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_help_articles_pkey'
                 and conrelid = 'public.ts_help_articles'::regclass) then
    alter table public.ts_help_articles add constraint ts_help_articles_pkey PRIMARY KEY (id);
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_help_articles_slug_key'
                 and conrelid = 'public.ts_help_articles'::regclass) then
    alter table public.ts_help_articles add constraint ts_help_articles_slug_key UNIQUE (slug);
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_customer_notes_pkey'
                 and conrelid = 'public.ts_customer_notes'::regclass) then
    alter table public.ts_customer_notes add constraint ts_customer_notes_pkey PRIMARY KEY (id);
  end if;
end $$;

-- ---- índices ----

CREATE INDEX IF NOT EXISTS ts_admin_audit_at ON public.ts_admin_audit USING btree (created_at DESC);
CREATE INDEX IF NOT EXISTS ts_admin_audit_target ON public.ts_admin_audit USING btree (target_id);
CREATE INDEX IF NOT EXISTS ts_backup_runs_at ON public.ts_backup_runs USING btree (started_at DESC);

-- ---- seguridad por fila ----

ALTER TABLE public.ts_secrets ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.ts_settings ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.ts_admin_audit ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.ts_backup_config ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.ts_backup_runs ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.ts_help_articles ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.ts_customer_notes ENABLE ROW LEVEL SECURITY;

-- ---- políticas de acceso ----

DROP POLICY IF EXISTS "ts_settings_read" ON public.ts_settings;
create policy ts_settings_read on public.ts_settings for all to authenticated using (((key = ANY (ARRAY['currency'::text, 'business'::text, 'social'::text, 'theme'::text])) OR ts_is_manager()));

DROP POLICY IF EXISTS "ts_settings_write" ON public.ts_settings;
create policy ts_settings_write on public.ts_settings for all to public using (ts_is_admin()) with check (ts_is_admin());

DROP POLICY IF EXISTS "ts_admin_audit_read" ON public.ts_admin_audit;
create policy ts_admin_audit_read on public.ts_admin_audit for all to authenticated using (ts_is_admin());

DROP POLICY IF EXISTS "ts_backup_cfg_read" ON public.ts_backup_config;
create policy ts_backup_cfg_read on public.ts_backup_config for all to authenticated using (ts_is_admin());

DROP POLICY IF EXISTS "ts_backup_cfg_write" ON public.ts_backup_config;
create policy ts_backup_cfg_write on public.ts_backup_config for all to authenticated using (ts_is_admin()) with check (ts_is_admin());

DROP POLICY IF EXISTS "ts_backup_runs_insert" ON public.ts_backup_runs;
create policy ts_backup_runs_insert on public.ts_backup_runs for all to authenticated with check (ts_is_admin());

DROP POLICY IF EXISTS "ts_backup_runs_read" ON public.ts_backup_runs;
create policy ts_backup_runs_read on public.ts_backup_runs for all to authenticated using (ts_is_admin());

DROP POLICY IF EXISTS "ts_backup_runs_update" ON public.ts_backup_runs;
create policy ts_backup_runs_update on public.ts_backup_runs for all to authenticated using (ts_is_admin()) with check (ts_is_admin());

DROP POLICY IF EXISTS "ts_help_read" ON public.ts_help_articles;
create policy ts_help_read on public.ts_help_articles for all to anon, authenticated using ((active OR ts_is_manager()));

DROP POLICY IF EXISTS "ts_help_write" ON public.ts_help_articles;
create policy ts_help_write on public.ts_help_articles for all to authenticated using (ts_is_admin()) with check (ts_is_admin());

DROP POLICY IF EXISTS "ts_customer_notes_staff" ON public.ts_customer_notes;
create policy ts_customer_notes_staff on public.ts_customer_notes for all to public using (ts_is_staff()) with check (ts_is_staff());
