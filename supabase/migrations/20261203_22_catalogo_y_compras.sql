-- =====================================================================
-- CATALOGO Y COMPRAS  ·  5 tablas
-- =====================================================================
-- Generado por `tools/generar_migraciones.py` desde db/ESQUEMA-COMPLETO.sql:
-- el texto es el que devuelve Postgres al describir su propio catálogo.
--
-- Tablas: ts_suppliers, ts_purchases, ts_purchase_items, ts_product_costs, ts_damaged_stock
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

-- ---- tablas ----

CREATE TABLE IF NOT EXISTS public.ts_suppliers (
  id uuid not null default gen_random_uuid(),
  name text not null,
  contact_name text,
  phone text,
  email text,
  nit text,
  address text,
  notes text,
  active boolean not null default true,
  created_at timestamp with time zone not null default now()
);

CREATE TABLE IF NOT EXISTS public.ts_purchases (
  id uuid not null default gen_random_uuid(),
  code text not null,
  supplier_id uuid,
  status text not null default 'pendiente'::text,
  total numeric(12,2) not null default 0,
  notes text,
  received_at timestamp with time zone,
  created_by uuid,
  created_at timestamp with time zone not null default now()
);

CREATE TABLE IF NOT EXISTS public.ts_purchase_items (
  id uuid not null default gen_random_uuid(),
  purchase_id uuid not null,
  product_id uuid,
  sku text not null,
  name text not null,
  qty integer not null,
  unit_cost numeric(10,2) not null,
  line_total numeric(12,2) not null
);

CREATE TABLE IF NOT EXISTS public.ts_product_costs (
  product_id uuid not null,
  cost numeric(12,2),
  updated_at timestamp with time zone not null default now()
);

CREATE TABLE IF NOT EXISTS public.ts_damaged_stock (
  id uuid not null default gen_random_uuid(),
  code text not null default ('AVR-'::text || lpad((nextval('ts_incident_seq'::regclass))::text, 5, '0'::text)),
  product_id uuid,
  sku text,
  name text,
  qty integer not null default 1,
  cost numeric(12,2) not null default 0,
  severity ts_incident_severity not null,
  incident_id uuid,
  status ts_damaged_status not null default 'en_averia'::ts_damaged_status,
  resale_price numeric(12,2),
  liquidated_at timestamp with time zone,
  notes text,
  created_at timestamp with time zone not null default now()
);

-- ---- claves primarias, únicas y de control ----

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_suppliers_pkey'
                 and conrelid = 'public.ts_suppliers'::regclass) then
    alter table public.ts_suppliers add constraint ts_suppliers_pkey PRIMARY KEY (id);
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_purchases_code_key'
                 and conrelid = 'public.ts_purchases'::regclass) then
    alter table public.ts_purchases add constraint ts_purchases_code_key UNIQUE (code);
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_purchases_pkey'
                 and conrelid = 'public.ts_purchases'::regclass) then
    alter table public.ts_purchases add constraint ts_purchases_pkey PRIMARY KEY (id);
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_purchases_status_check'
                 and conrelid = 'public.ts_purchases'::regclass) then
    alter table public.ts_purchases add constraint ts_purchases_status_check CHECK ((status = ANY (ARRAY['pendiente'::text, 'recibida'::text, 'cancelada'::text])));
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_purchases_total_check'
                 and conrelid = 'public.ts_purchases'::regclass) then
    alter table public.ts_purchases add constraint ts_purchases_total_check CHECK ((total >= (0)::numeric));
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_purchase_items_line_total_check'
                 and conrelid = 'public.ts_purchase_items'::regclass) then
    alter table public.ts_purchase_items add constraint ts_purchase_items_line_total_check CHECK ((line_total >= (0)::numeric));
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_purchase_items_pkey'
                 and conrelid = 'public.ts_purchase_items'::regclass) then
    alter table public.ts_purchase_items add constraint ts_purchase_items_pkey PRIMARY KEY (id);
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_purchase_items_qty_check'
                 and conrelid = 'public.ts_purchase_items'::regclass) then
    alter table public.ts_purchase_items add constraint ts_purchase_items_qty_check CHECK ((qty > 0));
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_purchase_items_unit_cost_check'
                 and conrelid = 'public.ts_purchase_items'::regclass) then
    alter table public.ts_purchase_items add constraint ts_purchase_items_unit_cost_check CHECK ((unit_cost >= (0)::numeric));
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_product_costs_pkey'
                 and conrelid = 'public.ts_product_costs'::regclass) then
    alter table public.ts_product_costs add constraint ts_product_costs_pkey PRIMARY KEY (product_id);
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_damaged_stock_code_key'
                 and conrelid = 'public.ts_damaged_stock'::regclass) then
    alter table public.ts_damaged_stock add constraint ts_damaged_stock_code_key UNIQUE (code);
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_damaged_stock_pkey'
                 and conrelid = 'public.ts_damaged_stock'::regclass) then
    alter table public.ts_damaged_stock add constraint ts_damaged_stock_pkey PRIMARY KEY (id);
  end if;
end $$;

-- ---- índices ----

CREATE INDEX IF NOT EXISTS ts_purchase_items_purchase_idx ON public.ts_purchase_items USING btree (purchase_id);

-- ---- seguridad por fila ----

ALTER TABLE public.ts_suppliers ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.ts_purchases ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.ts_purchase_items ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.ts_product_costs ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.ts_damaged_stock ENABLE ROW LEVEL SECURITY;

-- ---- políticas de acceso ----

DROP POLICY IF EXISTS "ts_suppliers_admin" ON public.ts_suppliers;
create policy ts_suppliers_admin on public.ts_suppliers for all to public using (ts_is_admin()) with check (ts_is_admin());

DROP POLICY IF EXISTS "ts_purchases_acct" ON public.ts_purchases;
create policy ts_purchases_acct on public.ts_purchases for all to authenticated using (ts_is_accountant());

DROP POLICY IF EXISTS "ts_purchases_admin" ON public.ts_purchases;
create policy ts_purchases_admin on public.ts_purchases for all to public using (ts_is_admin()) with check (ts_is_admin());

DROP POLICY IF EXISTS "ts_purchase_items_acct" ON public.ts_purchase_items;
create policy ts_purchase_items_acct on public.ts_purchase_items for all to authenticated using (ts_is_accountant());

DROP POLICY IF EXISTS "ts_purchase_items_admin" ON public.ts_purchase_items;
create policy ts_purchase_items_admin on public.ts_purchase_items for all to public using (ts_is_admin()) with check (ts_is_admin());

DROP POLICY IF EXISTS "ts_product_costs_acct" ON public.ts_product_costs;
create policy ts_product_costs_acct on public.ts_product_costs for all to authenticated using (ts_is_accountant());

DROP POLICY IF EXISTS "ts_product_costs_admin" ON public.ts_product_costs;
create policy ts_product_costs_admin on public.ts_product_costs for all to authenticated using (ts_is_admin()) with check (ts_is_admin());

DROP POLICY IF EXISTS "ts_damaged_stock_staff" ON public.ts_damaged_stock;
create policy ts_damaged_stock_staff on public.ts_damaged_stock for all to authenticated using (ts_is_manager()) with check (ts_is_manager());
