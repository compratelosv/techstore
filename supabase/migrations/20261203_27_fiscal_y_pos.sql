-- =====================================================================
-- FISCAL Y POS  ·  6 tablas
-- =====================================================================
-- Generado por `tools/generar_migraciones.py` desde db/ESQUEMA-COMPLETO.sql:
-- el texto es el que devuelve Postgres al describir su propio catálogo.
--
-- Tablas: ts_fiscal_config, ts_doc_series, ts_dte_log, ts_pos_customers, ts_pos_docs, ts_phone_verifications
-- Idempotente sin borrar nada (create ... if not exists y bloques condicionales).
-- =====================================================================


-- ---- funciones que usan estas tablas (RLS y disparadores) ----

CREATE OR REPLACE FUNCTION public.ts_is_accountant()
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
  select exists (select 1 from ts_profiles p where p.id = auth.uid()
                 and p.role in ('admin','contador'));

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

CREATE OR REPLACE FUNCTION public.ts_is_cashier()
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
  select exists (select 1 from ts_profiles p where p.id = auth.uid()
                 and p.role in ('admin','operador','cajero','vendedor'));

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

CREATE TABLE IF NOT EXISTS public.ts_fiscal_config (
  id integer not null default 1,
  legal_name text,
  trade_name text,
  nit text,
  nrc text,
  economic_activity text,
  caeb_code text,
  address_department text,
  address_municipality text,
  address_line text,
  phone text,
  email text,
  dte_provider text,
  dte_environment text not null default 'pruebas'::text,
  api_base_url text,
  api_user text,
  has_api_key boolean not null default false,
  cert_expires_on date,
  enabled boolean not null default false,
  updated_at timestamp with time zone not null default now(),
  is_demo boolean not null default true
);

CREATE TABLE IF NOT EXISTS public.ts_doc_series (
  id uuid not null default gen_random_uuid(),
  doc_type ts_doc_type not null,
  prefix text not null,
  yr integer not null default (EXTRACT(year FROM now()))::integer,
  next_number bigint not null default 1,
  active boolean not null default true
);

CREATE TABLE IF NOT EXISTS public.ts_dte_log (
  id bigint not null default nextval('ts_dte_log_id_seq'::regclass),
  doc_id uuid,
  at timestamp with time zone not null default now(),
  step text not null,
  ok boolean not null default true,
  http_status integer,
  detail text
);

CREATE TABLE IF NOT EXISTS public.ts_pos_customers (
  id uuid not null default gen_random_uuid(),
  name text not null,
  phone text,
  email text,
  nit text,
  nrc text,
  address text,
  default_doc ts_doc_type not null default 'factura'::ts_doc_type,
  notes text,
  created_by uuid,
  created_at timestamp with time zone not null default now(),
  updated_at timestamp with time zone not null default now()
);

CREATE TABLE IF NOT EXISTS public.ts_pos_docs (
  id uuid not null default gen_random_uuid(),
  doc_type ts_doc_type not null,
  series text not null,
  number bigint not null,
  control_code text not null,
  generation_code uuid not null default gen_random_uuid(),
  order_id uuid,
  pos_customer_id uuid,
  issued_at timestamp with time zone not null default now(),
  status ts_doc_status not null default 'emitido'::ts_doc_status,
  fiscal_valid boolean not null default false,
  issuer jsonb not null,
  receiver jsonb not null,
  items jsonb not null default '[]'::jsonb,
  exenta numeric(12,2) not null default 0,
  gravada numeric(12,2) not null default 0,
  iva numeric(12,2) not null default 0,
  total numeric(12,2) not null default 0,
  total_letters text,
  payment_method text,
  card_last4 text,
  card_auth text,
  original_doc_id uuid,
  created_by uuid,
  created_at timestamp with time zone not null default now(),
  subtotal numeric(12,2) not null default 0,
  discount numeric(12,2) not null default 0,
  promo_code text,
  dte_status text default 'no_aplica'::text,
  dte_sello text,
  dte_sent_at timestamp with time zone,
  dte_error text,
  dte_payload_hash text
);

CREATE TABLE IF NOT EXISTS public.ts_phone_verifications (
  id uuid not null default gen_random_uuid(),
  user_id uuid not null,
  phone text not null,
  code text not null,
  expires_at timestamp with time zone not null,
  verified_at timestamp with time zone,
  attempts integer not null default 0,
  created_at timestamp with time zone not null default now()
);

-- ---- claves primarias, únicas y de control ----

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_fiscal_config_dte_environment_check'
                 and conrelid = 'public.ts_fiscal_config'::regclass) then
    alter table public.ts_fiscal_config add constraint ts_fiscal_config_dte_environment_check CHECK ((dte_environment = ANY (ARRAY['pruebas'::text, 'produccion'::text])));
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_fiscal_config_id_check'
                 and conrelid = 'public.ts_fiscal_config'::regclass) then
    alter table public.ts_fiscal_config add constraint ts_fiscal_config_id_check CHECK ((id = 1));
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_fiscal_config_pkey'
                 and conrelid = 'public.ts_fiscal_config'::regclass) then
    alter table public.ts_fiscal_config add constraint ts_fiscal_config_pkey PRIMARY KEY (id);
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_doc_series_doc_type_yr_key'
                 and conrelid = 'public.ts_doc_series'::regclass) then
    alter table public.ts_doc_series add constraint ts_doc_series_doc_type_yr_key UNIQUE (doc_type, yr);
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_doc_series_pkey'
                 and conrelid = 'public.ts_doc_series'::regclass) then
    alter table public.ts_doc_series add constraint ts_doc_series_pkey PRIMARY KEY (id);
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_dte_log_pkey'
                 and conrelid = 'public.ts_dte_log'::regclass) then
    alter table public.ts_dte_log add constraint ts_dte_log_pkey PRIMARY KEY (id);
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_pos_customers_pkey'
                 and conrelid = 'public.ts_pos_customers'::regclass) then
    alter table public.ts_pos_customers add constraint ts_pos_customers_pkey PRIMARY KEY (id);
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_pos_docs_dte_status_check'
                 and conrelid = 'public.ts_pos_docs'::regclass) then
    alter table public.ts_pos_docs add constraint ts_pos_docs_dte_status_check CHECK ((dte_status = ANY (ARRAY['no_aplica'::text, 'pendiente'::text, 'firmado'::text, 'transmitido'::text, 'rechazado'::text, 'contingencia'::text])));
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_pos_docs_pkey'
                 and conrelid = 'public.ts_pos_docs'::regclass) then
    alter table public.ts_pos_docs add constraint ts_pos_docs_pkey PRIMARY KEY (id);
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_pos_docs_series_number_key'
                 and conrelid = 'public.ts_pos_docs'::regclass) then
    alter table public.ts_pos_docs add constraint ts_pos_docs_series_number_key UNIQUE (series, number);
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_phone_verifications_pkey'
                 and conrelid = 'public.ts_phone_verifications'::regclass) then
    alter table public.ts_phone_verifications add constraint ts_phone_verifications_pkey PRIMARY KEY (id);
  end if;
end $$;

-- ---- índices ----

CREATE INDEX IF NOT EXISTS ts_dte_log_doc ON public.ts_dte_log USING btree (doc_id, at DESC);
CREATE UNIQUE INDEX IF NOT EXISTS ts_pos_customers_nit_idx ON public.ts_pos_customers USING btree (nit) WHERE (nit IS NOT NULL);
CREATE UNIQUE INDEX IF NOT EXISTS ts_pos_customers_phone_idx ON public.ts_pos_customers USING btree (phone) WHERE (phone IS NOT NULL);
CREATE INDEX IF NOT EXISTS ts_pos_docs_order_idx ON public.ts_pos_docs USING btree (order_id);
CREATE INDEX IF NOT EXISTS ts_phone_verif_user_idx ON public.ts_phone_verifications USING btree (user_id, created_at DESC);

-- ---- seguridad por fila ----

ALTER TABLE public.ts_fiscal_config ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.ts_doc_series ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.ts_dte_log ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.ts_pos_customers ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.ts_pos_docs ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.ts_phone_verifications ENABLE ROW LEVEL SECURITY;

-- ---- políticas de acceso ----

DROP POLICY IF EXISTS "ts_fiscal_read" ON public.ts_fiscal_config;
create policy ts_fiscal_read on public.ts_fiscal_config for all to authenticated using (ts_is_admin());

DROP POLICY IF EXISTS "ts_fiscal_write" ON public.ts_fiscal_config;
create policy ts_fiscal_write on public.ts_fiscal_config for all to authenticated using (ts_is_admin()) with check (ts_is_admin());

DROP POLICY IF EXISTS "ts_doc_series_acct" ON public.ts_doc_series;
create policy ts_doc_series_acct on public.ts_doc_series for all to authenticated using (ts_is_accountant());

DROP POLICY IF EXISTS "ts_doc_series_staff" ON public.ts_doc_series;
create policy ts_doc_series_staff on public.ts_doc_series for all to authenticated using (ts_is_staff());

DROP POLICY IF EXISTS "ts_dte_log_read" ON public.ts_dte_log;
create policy ts_dte_log_read on public.ts_dte_log for all to authenticated using (ts_is_admin());

DROP POLICY IF EXISTS "ts_pos_customers_staff" ON public.ts_pos_customers;
create policy ts_pos_customers_staff on public.ts_pos_customers for all to authenticated using (ts_is_staff()) with check (ts_is_staff());

DROP POLICY IF EXISTS "ts_pos_docs_acct" ON public.ts_pos_docs;
create policy ts_pos_docs_acct on public.ts_pos_docs for all to authenticated using (ts_is_accountant());

DROP POLICY IF EXISTS "ts_pos_docs_read" ON public.ts_pos_docs;
create policy ts_pos_docs_read on public.ts_pos_docs for all to authenticated using ((ts_is_manager() OR (EXISTS ( SELECT 1
   FROM ts_orders o
  WHERE ((o.id = ts_pos_docs.order_id) AND ((o.user_id = auth.uid()) OR (ts_is_cashier() AND (o.channel = 'pos'::ts_channel))))))));
