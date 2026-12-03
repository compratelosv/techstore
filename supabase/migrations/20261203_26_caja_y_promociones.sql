-- =====================================================================
-- CAJA Y PROMOCIONES  ·  9 tablas
-- =====================================================================
-- Generado por `tools/generar_migraciones.py` desde db/ESQUEMA-COMPLETO.sql:
-- el texto es el que devuelve Postgres al describir su propio catálogo.
--
-- Tablas: ts_cash_sessions, ts_cash_movements, ts_bank_accounts, ts_payment_info, ts_promos, ts_promo_products, ts_promo_categories, ts_promo_redemptions, ts_referrals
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

CREATE OR REPLACE FUNCTION public.ts_is_manager()
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
  select exists (select 1 from ts_profiles p where p.id = auth.uid() and p.role in ('admin','operador'));

CREATE OR REPLACE FUNCTION public.ts_promo_welcome_30d()
 RETURNS trigger
 LANGUAGE plpgsql
AS $function$
begin
  if new.kind = 'bienvenida' and new.ends_at is not null then
    if new.ends_at > new.starts_at + interval '30 days' then
      new.ends_at := new.starts_at + interval '30 days';

-- ---- tablas ----

CREATE TABLE IF NOT EXISTS public.ts_cash_sessions (
  id uuid not null default gen_random_uuid(),
  code text not null,
  status text not null default 'abierta'::text,
  opened_by uuid not null,
  opened_at timestamp with time zone not null default now(),
  opening_amount numeric(10,2) not null default 0,
  closed_by uuid,
  closed_at timestamp with time zone,
  counted_amount numeric(10,2),
  expected_amount numeric(10,2),
  difference numeric(10,2),
  counted_breakdown jsonb,
  notes text
);

CREATE TABLE IF NOT EXISTS public.ts_cash_movements (
  id uuid not null default gen_random_uuid(),
  session_id uuid not null,
  kind text not null,
  amount numeric(10,2) not null,
  reason text,
  user_id uuid,
  created_at timestamp with time zone not null default now()
);

CREATE TABLE IF NOT EXISTS public.ts_bank_accounts (
  id uuid not null default gen_random_uuid(),
  bank text not null,
  account_type text not null default 'ahorros'::text,
  account_number text not null,
  holder text not null,
  currency text not null default 'USD'::text,
  instructions text,
  active boolean not null default true,
  created_at timestamp with time zone not null default now()
);

CREATE TABLE IF NOT EXISTS public.ts_payment_info (
  id integer not null default 1,
  banco text,
  titular text,
  cuenta text,
  tipo_cuenta text,
  qr_url text,
  instrucciones text,
  activo boolean default false,
  updated_at timestamp with time zone default now()
);

CREATE TABLE IF NOT EXISTS public.ts_promos (
  id uuid not null default gen_random_uuid(),
  code text not null,
  name text,
  kind text not null default 'cupon'::text,
  discount_type text not null default 'percent'::text,
  discount_value numeric(10,2) not null,
  min_subtotal numeric(10,2) not null default 0,
  starts_at timestamp with time zone not null default now(),
  ends_at timestamp with time zone,
  max_uses integer,
  max_uses_per_user integer not null default 1,
  used_count integer not null default 0,
  scope text not null default 'all'::text,
  new_customers_only boolean not null default false,
  owner_id uuid,
  active boolean not null default true,
  created_at timestamp with time zone not null default now()
);

CREATE TABLE IF NOT EXISTS public.ts_promo_products (
  promo_id uuid not null,
  product_id uuid not null
);

CREATE TABLE IF NOT EXISTS public.ts_promo_categories (
  promo_id uuid not null,
  category_id uuid not null
);

CREATE TABLE IF NOT EXISTS public.ts_promo_redemptions (
  id uuid not null default gen_random_uuid(),
  promo_id uuid not null,
  order_id uuid not null,
  user_id uuid,
  amount numeric(10,2) not null,
  created_at timestamp with time zone not null default now()
);

CREATE TABLE IF NOT EXISTS public.ts_referrals (
  id uuid not null default gen_random_uuid(),
  code_used text not null,
  referrer_id uuid not null,
  referred_id uuid not null,
  status text not null default 'pendiente'::text,
  first_order_id uuid,
  reward_promo_id uuid,
  created_at timestamp with time zone not null default now(),
  completed_at timestamp with time zone
);

-- ---- claves primarias, únicas y de control ----

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_cash_sessions_code_key'
                 and conrelid = 'public.ts_cash_sessions'::regclass) then
    alter table public.ts_cash_sessions add constraint ts_cash_sessions_code_key UNIQUE (code);
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_cash_sessions_opening_amount_check'
                 and conrelid = 'public.ts_cash_sessions'::regclass) then
    alter table public.ts_cash_sessions add constraint ts_cash_sessions_opening_amount_check CHECK ((opening_amount >= (0)::numeric));
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_cash_sessions_pkey'
                 and conrelid = 'public.ts_cash_sessions'::regclass) then
    alter table public.ts_cash_sessions add constraint ts_cash_sessions_pkey PRIMARY KEY (id);
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_cash_sessions_status_check'
                 and conrelid = 'public.ts_cash_sessions'::regclass) then
    alter table public.ts_cash_sessions add constraint ts_cash_sessions_status_check CHECK ((status = ANY (ARRAY['abierta'::text, 'cerrada'::text])));
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_cash_movements_amount_check'
                 and conrelid = 'public.ts_cash_movements'::regclass) then
    alter table public.ts_cash_movements add constraint ts_cash_movements_amount_check CHECK ((amount > (0)::numeric));
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_cash_movements_kind_check'
                 and conrelid = 'public.ts_cash_movements'::regclass) then
    alter table public.ts_cash_movements add constraint ts_cash_movements_kind_check CHECK ((kind = ANY (ARRAY['ingreso'::text, 'egreso'::text, 'retiro'::text])));
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_cash_movements_pkey'
                 and conrelid = 'public.ts_cash_movements'::regclass) then
    alter table public.ts_cash_movements add constraint ts_cash_movements_pkey PRIMARY KEY (id);
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_bank_accounts_pkey'
                 and conrelid = 'public.ts_bank_accounts'::regclass) then
    alter table public.ts_bank_accounts add constraint ts_bank_accounts_pkey PRIMARY KEY (id);
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'solo_una_fila'
                 and conrelid = 'public.ts_payment_info'::regclass) then
    alter table public.ts_payment_info add constraint solo_una_fila CHECK ((id = 1));
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_payment_info_pkey'
                 and conrelid = 'public.ts_payment_info'::regclass) then
    alter table public.ts_payment_info add constraint ts_payment_info_pkey PRIMARY KEY (id);
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_promos_code_key'
                 and conrelid = 'public.ts_promos'::regclass) then
    alter table public.ts_promos add constraint ts_promos_code_key UNIQUE (code);
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_promos_discount_type_check'
                 and conrelid = 'public.ts_promos'::regclass) then
    alter table public.ts_promos add constraint ts_promos_discount_type_check CHECK ((discount_type = ANY (ARRAY['percent'::text, 'fixed'::text])));
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_promos_discount_value_check'
                 and conrelid = 'public.ts_promos'::regclass) then
    alter table public.ts_promos add constraint ts_promos_discount_value_check CHECK ((discount_value > (0)::numeric));
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_promos_kind_check'
                 and conrelid = 'public.ts_promos'::regclass) then
    alter table public.ts_promos add constraint ts_promos_kind_check CHECK ((kind = ANY (ARRAY['cupon'::text, 'bienvenida'::text, 'auto'::text])));
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_promos_pkey'
                 and conrelid = 'public.ts_promos'::regclass) then
    alter table public.ts_promos add constraint ts_promos_pkey PRIMARY KEY (id);
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_promos_scope_check'
                 and conrelid = 'public.ts_promos'::regclass) then
    alter table public.ts_promos add constraint ts_promos_scope_check CHECK ((scope = ANY (ARRAY['all'::text, 'products'::text, 'categories'::text])));
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_promo_products_pkey'
                 and conrelid = 'public.ts_promo_products'::regclass) then
    alter table public.ts_promo_products add constraint ts_promo_products_pkey PRIMARY KEY (promo_id, product_id);
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_promo_categories_pkey'
                 and conrelid = 'public.ts_promo_categories'::regclass) then
    alter table public.ts_promo_categories add constraint ts_promo_categories_pkey PRIMARY KEY (promo_id, category_id);
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_promo_redemptions_pkey'
                 and conrelid = 'public.ts_promo_redemptions'::regclass) then
    alter table public.ts_promo_redemptions add constraint ts_promo_redemptions_pkey PRIMARY KEY (id);
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_referrals_pkey'
                 and conrelid = 'public.ts_referrals'::regclass) then
    alter table public.ts_referrals add constraint ts_referrals_pkey PRIMARY KEY (id);
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_referrals_referred_id_key'
                 and conrelid = 'public.ts_referrals'::regclass) then
    alter table public.ts_referrals add constraint ts_referrals_referred_id_key UNIQUE (referred_id);
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_referrals_status_check'
                 and conrelid = 'public.ts_referrals'::regclass) then
    alter table public.ts_referrals add constraint ts_referrals_status_check CHECK ((status = ANY (ARRAY['pendiente'::text, 'completado'::text, 'anulado'::text])));
  end if;
end $$;

-- ---- índices ----

CREATE UNIQUE INDEX IF NOT EXISTS ts_cash_one_open_per_user ON public.ts_cash_sessions USING btree (opened_by) WHERE (status = 'abierta'::text);
CREATE INDEX IF NOT EXISTS ts_cash_movements_session_idx ON public.ts_cash_movements USING btree (session_id);
CREATE INDEX IF NOT EXISTS ts_promos_code_idx ON public.ts_promos USING btree (upper(code));
CREATE INDEX IF NOT EXISTS ts_promo_redemptions_promo_idx ON public.ts_promo_redemptions USING btree (promo_id, user_id);
CREATE INDEX IF NOT EXISTS idx_referrals_referrer ON public.ts_referrals USING btree (referrer_id);

-- ---- seguridad por fila ----

ALTER TABLE public.ts_cash_sessions ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.ts_cash_movements ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.ts_bank_accounts ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.ts_payment_info ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.ts_promos ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.ts_promo_products ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.ts_promo_categories ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.ts_promo_redemptions ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.ts_referrals ENABLE ROW LEVEL SECURITY;

-- ---- políticas de acceso ----

DROP POLICY IF EXISTS "ts_cash_sessions_acct" ON public.ts_cash_sessions;
create policy ts_cash_sessions_acct on public.ts_cash_sessions for all to authenticated using (ts_is_accountant());

DROP POLICY IF EXISTS "ts_cash_movements_acct" ON public.ts_cash_movements;
create policy ts_cash_movements_acct on public.ts_cash_movements for all to authenticated using (ts_is_accountant());

DROP POLICY IF EXISTS "ts_banks_read" ON public.ts_bank_accounts;
create policy ts_banks_read on public.ts_bank_accounts for all to authenticated using (ts_is_manager());

DROP POLICY IF EXISTS "ts_banks_write" ON public.ts_bank_accounts;
create policy ts_banks_write on public.ts_bank_accounts for all to public using (ts_is_admin()) with check (ts_is_admin());

DROP POLICY IF EXISTS "ts_payment_info_read" ON public.ts_payment_info;
create policy ts_payment_info_read on public.ts_payment_info for all to anon, authenticated using (true);

DROP POLICY IF EXISTS "ts_payment_info_write" ON public.ts_payment_info;
create policy ts_payment_info_write on public.ts_payment_info for all to authenticated using ((EXISTS ( SELECT 1
   FROM ts_profiles p
  WHERE ((p.id = auth.uid()) AND ((p.role)::text = 'admin'::text)))));

DROP POLICY IF EXISTS "ts_promos_admin_write" ON public.ts_promos;
create policy ts_promos_admin_write on public.ts_promos for all to public using (ts_is_admin()) with check (ts_is_admin());

DROP POLICY IF EXISTS "ts_promos_staff_read" ON public.ts_promos;
create policy ts_promos_staff_read on public.ts_promos for all to authenticated using ((ts_is_manager() OR (owner_id = auth.uid()) OR (active AND (starts_at <= now()) AND ((ends_at IS NULL) OR (ends_at >= now())))));

DROP POLICY IF EXISTS "ts_promo_products_read" ON public.ts_promo_products;
create policy ts_promo_products_read on public.ts_promo_products for all to authenticated using (ts_is_manager());

DROP POLICY IF EXISTS "ts_promo_products_write" ON public.ts_promo_products;
create policy ts_promo_products_write on public.ts_promo_products for all to public using (ts_is_admin()) with check (ts_is_admin());

DROP POLICY IF EXISTS "ts_promo_categories_admin" ON public.ts_promo_categories;
create policy ts_promo_categories_admin on public.ts_promo_categories for all to authenticated using (ts_is_admin()) with check (ts_is_admin());

DROP POLICY IF EXISTS "ts_promo_redemptions_staff" ON public.ts_promo_redemptions;
create policy ts_promo_redemptions_staff on public.ts_promo_redemptions for all to authenticated using ((ts_is_manager() OR (user_id = auth.uid())));

DROP POLICY IF EXISTS "ts_referrals_own" ON public.ts_referrals;
create policy ts_referrals_own on public.ts_referrals for all to authenticated using (((referrer_id = auth.uid()) OR (referred_id = auth.uid())));

-- ---- disparadores ----

DROP TRIGGER IF EXISTS trg_promo_welcome_30d ON public.ts_promos;
CREATE TRIGGER trg_promo_welcome_30d BEFORE INSERT ON public.ts_promos FOR EACH ROW EXECUTE FUNCTION ts_promo_welcome_30d();
