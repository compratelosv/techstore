-- =====================================================================
-- COMPRAS INTERNAS  ·  8 tablas
-- =====================================================================
-- Generado por `tools/generar_migraciones.py` desde db/ESQUEMA-COMPLETO.sql:
-- el texto es el que devuelve Postgres al describir su propio catálogo.
--
-- Tablas: ts_departments, ts_requisitions, ts_requisition_items, ts_requisition_quotes, ts_requisition_docs, ts_requisition_events, ts_quotes, ts_quote_items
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

CREATE OR REPLACE FUNCTION public.ts_req_can_see(p_req uuid)
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
  select exists (
    select 1 from ts_requisitions r
     where r.id = p_req and (ts_is_admin() or r.requested_by = auth.uid())
  );

-- ---- tablas ----

CREATE TABLE IF NOT EXISTS public.ts_departments (
  id uuid not null default gen_random_uuid(),
  name text not null,
  budget_monthly numeric(12,2),
  active boolean not null default true,
  created_at timestamp with time zone not null default now()
);

CREATE TABLE IF NOT EXISTS public.ts_requisitions (
  id uuid not null default gen_random_uuid(),
  code text not null default ('REQ-'::text || lpad((nextval('ts_req_seq'::regclass))::text, 5, '0'::text)),
  kind text not null default 'producto'::text,
  title text not null,
  department_id uuid,
  supplier_id uuid,
  requested_by uuid,
  justification text,
  status ts_req_status not null default 'borrador'::ts_req_status,
  subtotal numeric(12,2) not null default 0,
  tax numeric(12,2) not null default 0,
  retention numeric(12,2) not null default 0,
  total numeric(12,2) not null default 0,
  approved_by uuid,
  approved_at timestamp with time zone,
  approval_hash text,
  rejected_reason text,
  oc_code text,
  oc_issued_at timestamp with time zone,
  received_at timestamp with time zone,
  received_by uuid,
  invoice_number text,
  invoiced_at timestamp with time zone,
  paid_at timestamp with time zone,
  payment_method text,
  payment_ref text,
  cash_movement_id uuid,
  purchase_id uuid,
  notes text,
  created_at timestamp with time zone not null default now(),
  updated_at timestamp with time zone not null default now()
);

CREATE TABLE IF NOT EXISTS public.ts_requisition_items (
  id uuid not null default gen_random_uuid(),
  requisition_id uuid not null,
  product_id uuid,
  description text not null,
  qty numeric(12,2) not null default 1,
  unit_price numeric(12,2) not null default 0,
  line_total numeric(12,2) not null default 0
);

CREATE TABLE IF NOT EXISTS public.ts_requisition_quotes (
  id uuid not null default gen_random_uuid(),
  requisition_id uuid not null,
  supplier_id uuid,
  supplier_name text,
  amount numeric(12,2) not null default 0,
  lead_days integer,
  notes text,
  chosen boolean not null default false,
  created_at timestamp with time zone not null default now()
);

CREATE TABLE IF NOT EXISTS public.ts_requisition_docs (
  id uuid not null default gen_random_uuid(),
  requisition_id uuid not null,
  kind text not null,
  file_path text not null,
  file_name text,
  uploaded_by uuid,
  created_at timestamp with time zone not null default now()
);

CREATE TABLE IF NOT EXISTS public.ts_requisition_events (
  id uuid not null default gen_random_uuid(),
  requisition_id uuid not null,
  from_status ts_req_status,
  to_status ts_req_status,
  note text,
  user_id uuid,
  created_at timestamp with time zone not null default now()
);

CREATE TABLE IF NOT EXISTS public.ts_quotes (
  id uuid not null default gen_random_uuid(),
  code text not null,
  status ts_quote_status not null default 'borrador'::ts_quote_status,
  customer_name text not null,
  customer_email text,
  customer_phone text,
  customer_address text,
  valid_until date,
  notes text,
  discount numeric(10,2) not null default 0,
  tax_rate numeric(6,2) not null default 0,
  subtotal numeric(10,2) not null default 0,
  tax numeric(10,2) not null default 0,
  total numeric(10,2) not null default 0,
  converted_order_id uuid,
  created_by uuid,
  created_at timestamp with time zone not null default now(),
  updated_at timestamp with time zone not null default now()
);

CREATE TABLE IF NOT EXISTS public.ts_quote_items (
  id uuid not null default gen_random_uuid(),
  quote_id uuid not null,
  product_id uuid,
  sku text not null,
  name text not null,
  unit_price numeric(10,2) not null,
  qty integer not null,
  line_total numeric(10,2) not null
);

-- ---- claves primarias, únicas y de control ----

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_departments_name_key'
                 and conrelid = 'public.ts_departments'::regclass) then
    alter table public.ts_departments add constraint ts_departments_name_key UNIQUE (name);
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_departments_pkey'
                 and conrelid = 'public.ts_departments'::regclass) then
    alter table public.ts_departments add constraint ts_departments_pkey PRIMARY KEY (id);
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_requisitions_code_key'
                 and conrelid = 'public.ts_requisitions'::regclass) then
    alter table public.ts_requisitions add constraint ts_requisitions_code_key UNIQUE (code);
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_requisitions_kind_check'
                 and conrelid = 'public.ts_requisitions'::regclass) then
    alter table public.ts_requisitions add constraint ts_requisitions_kind_check CHECK ((kind = ANY (ARRAY['producto'::text, 'servicio'::text])));
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_requisitions_pkey'
                 and conrelid = 'public.ts_requisitions'::regclass) then
    alter table public.ts_requisitions add constraint ts_requisitions_pkey PRIMARY KEY (id);
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_requisition_items_pkey'
                 and conrelid = 'public.ts_requisition_items'::regclass) then
    alter table public.ts_requisition_items add constraint ts_requisition_items_pkey PRIMARY KEY (id);
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_requisition_items_qty_check'
                 and conrelid = 'public.ts_requisition_items'::regclass) then
    alter table public.ts_requisition_items add constraint ts_requisition_items_qty_check CHECK ((qty > (0)::numeric));
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_requisition_quotes_pkey'
                 and conrelid = 'public.ts_requisition_quotes'::regclass) then
    alter table public.ts_requisition_quotes add constraint ts_requisition_quotes_pkey PRIMARY KEY (id);
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_requisition_docs_kind_check'
                 and conrelid = 'public.ts_requisition_docs'::regclass) then
    alter table public.ts_requisition_docs add constraint ts_requisition_docs_kind_check CHECK ((kind = ANY (ARRAY['cotizacion'::text, 'factura'::text, 'remision'::text, 'entrega'::text, 'comprobante'::text, 'otro'::text])));
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_requisition_docs_pkey'
                 and conrelid = 'public.ts_requisition_docs'::regclass) then
    alter table public.ts_requisition_docs add constraint ts_requisition_docs_pkey PRIMARY KEY (id);
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_requisition_events_pkey'
                 and conrelid = 'public.ts_requisition_events'::regclass) then
    alter table public.ts_requisition_events add constraint ts_requisition_events_pkey PRIMARY KEY (id);
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_quotes_code_key'
                 and conrelid = 'public.ts_quotes'::regclass) then
    alter table public.ts_quotes add constraint ts_quotes_code_key UNIQUE (code);
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_quotes_discount_check'
                 and conrelid = 'public.ts_quotes'::regclass) then
    alter table public.ts_quotes add constraint ts_quotes_discount_check CHECK (((discount >= (0)::numeric) AND (discount <= (100)::numeric)));
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_quotes_pkey'
                 and conrelid = 'public.ts_quotes'::regclass) then
    alter table public.ts_quotes add constraint ts_quotes_pkey PRIMARY KEY (id);
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_quote_items_pkey'
                 and conrelid = 'public.ts_quote_items'::regclass) then
    alter table public.ts_quote_items add constraint ts_quote_items_pkey PRIMARY KEY (id);
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_quote_items_qty_check'
                 and conrelid = 'public.ts_quote_items'::regclass) then
    alter table public.ts_quote_items add constraint ts_quote_items_qty_check CHECK ((qty > 0));
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_quote_items_unit_price_check'
                 and conrelid = 'public.ts_quote_items'::regclass) then
    alter table public.ts_quote_items add constraint ts_quote_items_unit_price_check CHECK ((unit_price >= (0)::numeric));
  end if;
end $$;

-- ---- índices ----

CREATE INDEX IF NOT EXISTS ts_req_dept_idx ON public.ts_requisitions USING btree (department_id);
CREATE INDEX IF NOT EXISTS ts_req_status_idx ON public.ts_requisitions USING btree (status);
CREATE INDEX IF NOT EXISTS ts_quotes_status_idx ON public.ts_quotes USING btree (status, created_at DESC);
CREATE INDEX IF NOT EXISTS ts_quote_items_quote_idx ON public.ts_quote_items USING btree (quote_id);

-- ---- seguridad por fila ----

ALTER TABLE public.ts_departments ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.ts_requisitions ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.ts_requisition_items ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.ts_requisition_quotes ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.ts_requisition_docs ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.ts_requisition_events ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.ts_quotes ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.ts_quote_items ENABLE ROW LEVEL SECURITY;

-- ---- políticas de acceso ----

DROP POLICY IF EXISTS "ts_departments_read" ON public.ts_departments;
create policy ts_departments_read on public.ts_departments for all to authenticated using (true);

DROP POLICY IF EXISTS "ts_req_insert" ON public.ts_requisitions;
create policy ts_req_insert on public.ts_requisitions for all to authenticated with check ((ts_is_staff() AND (requested_by = auth.uid())));

DROP POLICY IF EXISTS "ts_req_read" ON public.ts_requisitions;
create policy ts_req_read on public.ts_requisitions for all to authenticated using ((ts_is_admin() OR (requested_by = auth.uid())));

DROP POLICY IF EXISTS "ts_req_update" ON public.ts_requisitions;
create policy ts_req_update on public.ts_requisitions for all to authenticated using ((ts_is_admin() OR ((requested_by = auth.uid()) AND (status = ANY (ARRAY['borrador'::ts_req_status, 'solicitada'::ts_req_status]))))) with check ((ts_is_admin() OR (requested_by = auth.uid())));

DROP POLICY IF EXISTS "ts_req_items_all" ON public.ts_requisition_items;
create policy ts_req_items_all on public.ts_requisition_items for all to authenticated using (ts_req_can_see(requisition_id)) with check (ts_req_can_see(requisition_id));

DROP POLICY IF EXISTS "ts_req_quotes_all" ON public.ts_requisition_quotes;
create policy ts_req_quotes_all on public.ts_requisition_quotes for all to authenticated using (ts_req_can_see(requisition_id)) with check (ts_req_can_see(requisition_id));

DROP POLICY IF EXISTS "ts_req_docs_all" ON public.ts_requisition_docs;
create policy ts_req_docs_all on public.ts_requisition_docs for all to authenticated using (ts_req_can_see(requisition_id)) with check (ts_req_can_see(requisition_id));

DROP POLICY IF EXISTS "ts_req_events_read" ON public.ts_requisition_events;
create policy ts_req_events_read on public.ts_requisition_events for all to authenticated using (ts_req_can_see(requisition_id));

DROP POLICY IF EXISTS "ts_quotes_staff" ON public.ts_quotes;
create policy ts_quotes_staff on public.ts_quotes for all to authenticated using (ts_is_manager()) with check (ts_is_manager());

DROP POLICY IF EXISTS "ts_quote_items_staff" ON public.ts_quote_items;
create policy ts_quote_items_staff on public.ts_quote_items for all to authenticated using (ts_is_manager()) with check (ts_is_manager());
