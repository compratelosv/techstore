-- =====================================================================
-- COURIER C807  ·  3 tablas
-- =====================================================================
-- Generado por `tools/generar_migraciones.py` desde db/ESQUEMA-COMPLETO.sql:
-- el texto es el que devuelve Postgres al describir su propio catálogo.
--
-- Tablas: ts_c807_departments, ts_c807_municipalities, ts_c807_agencies
-- Idempotente sin borrar nada (create ... if not exists y bloques condicionales).
-- =====================================================================


-- ---- tablas ----

CREATE TABLE IF NOT EXISTS public.ts_c807_departments (
  id integer not null,
  nombre text not null,
  codigo text,
  synced_at timestamp with time zone not null default now()
);

CREATE TABLE IF NOT EXISTS public.ts_c807_municipalities (
  id integer not null,
  department_id integer not null,
  nombre text not null,
  synced_at timestamp with time zone not null default now()
);

CREATE TABLE IF NOT EXISTS public.ts_c807_agencies (
  id integer not null,
  nombre text,
  direccion text,
  latitud numeric(10,6),
  longitud numeric(10,6),
  hora_apertura time without time zone,
  hora_cierre time without time zone,
  synced_at timestamp with time zone not null default now()
);

-- ---- claves primarias, únicas y de control ----

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_c807_departments_pkey'
                 and conrelid = 'public.ts_c807_departments'::regclass) then
    alter table public.ts_c807_departments add constraint ts_c807_departments_pkey PRIMARY KEY (id);
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_c807_municipalities_pkey'
                 and conrelid = 'public.ts_c807_municipalities'::regclass) then
    alter table public.ts_c807_municipalities add constraint ts_c807_municipalities_pkey PRIMARY KEY (id);
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_c807_agencies_pkey'
                 and conrelid = 'public.ts_c807_agencies'::regclass) then
    alter table public.ts_c807_agencies add constraint ts_c807_agencies_pkey PRIMARY KEY (id);
  end if;
end $$;

-- ---- índices ----

CREATE INDEX IF NOT EXISTS ts_c807_muni_dept_idx ON public.ts_c807_municipalities USING btree (department_id);

-- ---- seguridad por fila ----

ALTER TABLE public.ts_c807_departments ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.ts_c807_municipalities ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.ts_c807_agencies ENABLE ROW LEVEL SECURITY;

-- ---- políticas de acceso ----

DROP POLICY IF EXISTS "ts_c807_dept_read" ON public.ts_c807_departments;
create policy ts_c807_dept_read on public.ts_c807_departments for all to public using (true);

DROP POLICY IF EXISTS "ts_c807_muni_read" ON public.ts_c807_municipalities;
create policy ts_c807_muni_read on public.ts_c807_municipalities for all to public using (true);

DROP POLICY IF EXISTS "ts_c807_agencia_read" ON public.ts_c807_agencies;
create policy ts_c807_agencia_read on public.ts_c807_agencies for all to public using (true);
