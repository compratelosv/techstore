-- =====================================================================
-- ENTREGA Y CUSTODIA  ·  9 tablas
-- =====================================================================
-- Generado por `tools/generar_migraciones.py` desde db/ESQUEMA-COMPLETO.sql:
-- el texto es el que devuelve Postgres al describir su propio catálogo.
--
-- Tablas: ts_pickup_points, ts_delivery_slots, ts_packages, ts_package_items, ts_delivery_scans, ts_delivery_proofs, ts_custody, ts_custody_lines, ts_documents
-- Idempotente sin borrar nada (create ... if not exists y bloques condicionales).
-- =====================================================================


-- ---- funciones que usan estas tablas (RLS y disparadores) ----

CREATE OR REPLACE FUNCTION public.ts_custody_reserve()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO 'public', 'pg_temp'
AS $function$
begin
  if new.condition = 'con_reserva' and new.reserves_until is null then
    new.reserves_until := coalesce(new.signed_at, now()) + interval '4 hours';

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

CREATE OR REPLACE FUNCTION public.ts_is_courier()
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
  select exists (select 1 from ts_profiles p where p.id = auth.uid() and p.role = 'transportista');

CREATE OR REPLACE FUNCTION public.ts_is_staff()
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
  select exists (select 1 from ts_profiles p where p.id = auth.uid()
                 and p.role in ('admin','operador','cajero','vendedor'));

-- ---- tablas ----

CREATE TABLE IF NOT EXISTS public.ts_pickup_points (
  id uuid not null default gen_random_uuid(),
  name text not null,
  address text,
  active boolean not null default true,
  sort integer not null default 0,
  created_at timestamp with time zone not null default now()
);

CREATE TABLE IF NOT EXISTS public.ts_delivery_slots (
  id uuid not null default gen_random_uuid(),
  point_id uuid not null,
  slot_date date not null,
  start_time time without time zone not null,
  end_time time without time zone not null,
  capacity integer not null default 1,
  booked integer not null default 0,
  created_at timestamp with time zone not null default now()
);

CREATE TABLE IF NOT EXISTS public.ts_packages (
  id uuid not null default gen_random_uuid(),
  order_id uuid not null,
  qr_code text not null,
  seq integer not null default 1,
  created_at timestamp with time zone not null default now(),
  total integer not null default 1,
  label text,
  base_code text
);

CREATE TABLE IF NOT EXISTS public.ts_package_items (
  package_id uuid not null,
  order_item_id uuid not null
);

CREATE TABLE IF NOT EXISTS public.ts_delivery_scans (
  id uuid not null default gen_random_uuid(),
  order_id uuid not null,
  code text not null,
  item_id uuid,
  scanned_by uuid,
  created_at timestamp with time zone not null default now(),
  package_id uuid,
  phase text not null default 'carga'::text
);

CREATE TABLE IF NOT EXISTS public.ts_delivery_proofs (
  id uuid not null default gen_random_uuid(),
  order_id text not null,
  courier_id uuid,
  received_by text not null,
  doc_number text,
  conformidad boolean not null default true,
  notes text,
  photo_path text,
  signature_path text,
  created_at timestamp with time zone not null default now()
);

CREATE TABLE IF NOT EXISTS public.ts_custody (
  id uuid not null default gen_random_uuid(),
  order_id uuid not null,
  phase ts_custody_phase not null,
  from_area text,
  to_area text,
  from_user uuid,
  to_user uuid,
  condition ts_custody_condition not null default 'conforme'::ts_custody_condition,
  note text,
  signer_name text,
  signer_dui text,
  signed_at timestamp with time zone not null default now(),
  reserves_until timestamp with time zone,
  photos text[] default '{}'::text[],
  created_by uuid default auth.uid(),
  created_at timestamp with time zone not null default now()
);

CREATE TABLE IF NOT EXISTS public.ts_custody_lines (
  id uuid not null default gen_random_uuid(),
  custody_id uuid not null,
  order_item_id uuid,
  qty integer default 1,
  condition ts_custody_condition not null default 'conforme'::ts_custody_condition,
  note text
);

CREATE TABLE IF NOT EXISTS public.ts_documents (
  id uuid not null default gen_random_uuid(),
  order_id uuid not null,
  kind text not null,
  folio text not null,
  total numeric(10,2) not null,
  is_demo boolean not null default true,
  issued_at timestamp with time zone not null default now()
);

-- ---- claves primarias, únicas y de control ----

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_pickup_points_pkey'
                 and conrelid = 'public.ts_pickup_points'::regclass) then
    alter table public.ts_pickup_points add constraint ts_pickup_points_pkey PRIMARY KEY (id);
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_delivery_slots_booked_check'
                 and conrelid = 'public.ts_delivery_slots'::regclass) then
    alter table public.ts_delivery_slots add constraint ts_delivery_slots_booked_check CHECK ((booked >= 0));
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_delivery_slots_capacity_check'
                 and conrelid = 'public.ts_delivery_slots'::regclass) then
    alter table public.ts_delivery_slots add constraint ts_delivery_slots_capacity_check CHECK ((capacity > 0));
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_delivery_slots_pkey'
                 and conrelid = 'public.ts_delivery_slots'::regclass) then
    alter table public.ts_delivery_slots add constraint ts_delivery_slots_pkey PRIMARY KEY (id);
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_delivery_slots_point_id_slot_date_start_time_key'
                 and conrelid = 'public.ts_delivery_slots'::regclass) then
    alter table public.ts_delivery_slots add constraint ts_delivery_slots_point_id_slot_date_start_time_key UNIQUE (point_id, slot_date, start_time);
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_packages_pkey'
                 and conrelid = 'public.ts_packages'::regclass) then
    alter table public.ts_packages add constraint ts_packages_pkey PRIMARY KEY (id);
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_package_items_pkey'
                 and conrelid = 'public.ts_package_items'::regclass) then
    alter table public.ts_package_items add constraint ts_package_items_pkey PRIMARY KEY (package_id, order_item_id);
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_delivery_scans_pkey'
                 and conrelid = 'public.ts_delivery_scans'::regclass) then
    alter table public.ts_delivery_scans add constraint ts_delivery_scans_pkey PRIMARY KEY (id);
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_delivery_proofs_pkey'
                 and conrelid = 'public.ts_delivery_proofs'::regclass) then
    alter table public.ts_delivery_proofs add constraint ts_delivery_proofs_pkey PRIMARY KEY (id);
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_custody_pkey'
                 and conrelid = 'public.ts_custody'::regclass) then
    alter table public.ts_custody add constraint ts_custody_pkey PRIMARY KEY (id);
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_custody_lines_pkey'
                 and conrelid = 'public.ts_custody_lines'::regclass) then
    alter table public.ts_custody_lines add constraint ts_custody_lines_pkey PRIMARY KEY (id);
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_documents_folio_key'
                 and conrelid = 'public.ts_documents'::regclass) then
    alter table public.ts_documents add constraint ts_documents_folio_key UNIQUE (folio);
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_documents_kind_check'
                 and conrelid = 'public.ts_documents'::regclass) then
    alter table public.ts_documents add constraint ts_documents_kind_check CHECK ((kind = ANY (ARRAY['ticket'::text, 'ccf'::text])));
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_documents_pkey'
                 and conrelid = 'public.ts_documents'::regclass) then
    alter table public.ts_documents add constraint ts_documents_pkey PRIMARY KEY (id);
  end if;
end $$;

-- ---- índices ----

CREATE INDEX IF NOT EXISTS ts_slots_date_idx ON public.ts_delivery_slots USING btree (slot_date, point_id);
CREATE INDEX IF NOT EXISTS idx_packages_order ON public.ts_packages USING btree (order_id);
CREATE INDEX IF NOT EXISTS ts_delivery_scans_order_idx ON public.ts_delivery_scans USING btree (order_id);
CREATE INDEX IF NOT EXISTS idx_ts_proofs_order ON public.ts_delivery_proofs USING btree (order_id);
CREATE INDEX IF NOT EXISTS ts_custody_order_idx ON public.ts_custody USING btree (order_id, signed_at DESC);
CREATE INDEX IF NOT EXISTS ts_custody_phase_idx ON public.ts_custody USING btree (phase);
CREATE INDEX IF NOT EXISTS ts_custody_lines_custody_idx ON public.ts_custody_lines USING btree (custody_id);
CREATE UNIQUE INDEX IF NOT EXISTS uq_doc_order_kind ON public.ts_documents USING btree (order_id, kind);

-- ---- seguridad por fila ----

ALTER TABLE public.ts_pickup_points ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.ts_delivery_slots ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.ts_packages ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.ts_package_items ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.ts_delivery_scans ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.ts_delivery_proofs ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.ts_custody ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.ts_custody_lines ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.ts_documents ENABLE ROW LEVEL SECURITY;

-- ---- políticas de acceso ----

DROP POLICY IF EXISTS "ts_points_read" ON public.ts_pickup_points;
create policy ts_points_read on public.ts_pickup_points for all to public using (true);

DROP POLICY IF EXISTS "ts_points_write" ON public.ts_pickup_points;
create policy ts_points_write on public.ts_pickup_points for all to public using (ts_is_admin()) with check (ts_is_admin());

DROP POLICY IF EXISTS "ts_slots_read" ON public.ts_delivery_slots;
create policy ts_slots_read on public.ts_delivery_slots for all to public using (true);

DROP POLICY IF EXISTS "ts_slots_write" ON public.ts_delivery_slots;
create policy ts_slots_write on public.ts_delivery_slots for all to public using (ts_is_admin()) with check (ts_is_admin());

DROP POLICY IF EXISTS "ts_packages_read" ON public.ts_packages;
create policy ts_packages_read on public.ts_packages for all to authenticated using ((ts_is_staff() OR (EXISTS ( SELECT 1
   FROM ts_orders o
  WHERE ((o.id = ts_packages.order_id) AND (o.user_id = auth.uid()))))));

DROP POLICY IF EXISTS "ts_package_items_read" ON public.ts_package_items;
create policy ts_package_items_read on public.ts_package_items for all to authenticated using ((ts_is_staff() OR (EXISTS ( SELECT 1
   FROM (ts_packages pk
     JOIN ts_orders o ON ((o.id = pk.order_id)))
  WHERE ((pk.id = ts_package_items.package_id) AND ((o.user_id = auth.uid()) OR (o.courier_id = auth.uid())))))));

DROP POLICY IF EXISTS "ts_proofs_delete" ON public.ts_delivery_proofs;
create policy ts_proofs_delete on public.ts_delivery_proofs for all to authenticated using ((ts_is_staff() OR ((courier_id = auth.uid()) AND (EXISTS ( SELECT 1
   FROM ts_orders o
  WHERE (((o.id)::text = ts_delivery_proofs.order_id) AND (o.status <> 'entregado'::ts_order_status)))))));

DROP POLICY IF EXISTS "ts_proofs_insert" ON public.ts_delivery_proofs;
create policy ts_proofs_insert on public.ts_delivery_proofs for all to authenticated with check ((EXISTS ( SELECT 1
   FROM ts_profiles p
  WHERE ((p.id = auth.uid()) AND (p.role = ANY (ARRAY['admin'::ts_staff_role, 'transportista'::ts_staff_role]))))));

DROP POLICY IF EXISTS "ts_proofs_read" ON public.ts_delivery_proofs;
create policy ts_proofs_read on public.ts_delivery_proofs for all to authenticated using (((courier_id = auth.uid()) OR (EXISTS ( SELECT 1
   FROM ts_profiles p
  WHERE ((p.id = auth.uid()) AND (p.role = 'admin'::ts_staff_role))))));

create policy "custodia: corregir" on public.ts_custody for all to public using (ts_is_admin()) with check (ts_is_admin());

create policy "custodia: firmar" on public.ts_custody for all to public with check ((ts_is_staff() OR ts_is_admin() OR ts_is_courier()));

create policy "custodia: leer" on public.ts_custody for all to public using ((ts_is_staff() OR ts_is_admin() OR ts_is_courier() OR (EXISTS ( SELECT 1
   FROM ts_orders o
  WHERE ((o.id = ts_custody.order_id) AND (o.user_id = auth.uid()))))));

create policy "lineas: escribir" on public.ts_custody_lines for all to public with check ((ts_is_staff() OR ts_is_admin() OR ts_is_courier()));

create policy "lineas: leer" on public.ts_custody_lines for all to public using ((EXISTS ( SELECT 1
   FROM ts_custody c
  WHERE (c.id = ts_custody_lines.custody_id))));

DROP POLICY IF EXISTS "ts_documents_acct" ON public.ts_documents;
create policy ts_documents_acct on public.ts_documents for all to authenticated using (ts_is_accountant());

DROP POLICY IF EXISTS "ts_documents_own" ON public.ts_documents;
create policy ts_documents_own on public.ts_documents for all to authenticated using (((EXISTS ( SELECT 1
   FROM ts_orders o
  WHERE ((o.id = ts_documents.order_id) AND (o.user_id = auth.uid())))) OR ts_is_staff()));

-- ---- disparadores ----

DROP TRIGGER IF EXISTS ts_custody_reserve_trg ON public.ts_custody;
CREATE TRIGGER ts_custody_reserve_trg BEFORE INSERT OR UPDATE ON public.ts_custody FOR EACH ROW EXECUTE FUNCTION ts_custody_reserve();
