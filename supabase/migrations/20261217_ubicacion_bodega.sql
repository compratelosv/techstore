-- =====================================================================
-- 2026-12-17 · Hueco 1: ubicación física en bodega
-- Tabla ts_storage_locations + columna ts_products.location_id + returned_at
-- =====================================================================

create table if not exists public.ts_storage_locations (
  id uuid not null default gen_random_uuid(),
  code text not null,
  name text not null,
  zone text,
  active boolean not null default true,
  created_at timestamp with time zone not null default now()
);

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_storage_locations_pkey' and conrelid = 'public.ts_storage_locations'::regclass) then
    alter table public.ts_storage_locations add constraint ts_storage_locations_pkey primary key (id);
  end if;
  if not exists (select 1 from pg_constraint where conname = 'ts_storage_locations_code_key' and conrelid = 'public.ts_storage_locations'::regclass) then
    alter table public.ts_storage_locations add constraint ts_storage_locations_code_key unique (code);
  end if;
end $$;

alter table public.ts_storage_locations enable row level security;

drop policy if exists ts_storage_locations_read on public.ts_storage_locations;
create policy ts_storage_locations_read on public.ts_storage_locations
  for select to authenticated using (ts_is_staff());
drop policy if exists ts_storage_locations_write on public.ts_storage_locations;
create policy ts_storage_locations_write on public.ts_storage_locations
  for insert to authenticated with check (ts_is_manager());
drop policy if exists ts_storage_locations_update on public.ts_storage_locations;
create policy ts_storage_locations_update on public.ts_storage_locations
  for update to authenticated using (ts_is_manager()) with check (ts_is_manager());
drop policy if exists ts_storage_locations_delete on public.ts_storage_locations;
create policy ts_storage_locations_delete on public.ts_storage_locations
  for delete to authenticated using (ts_is_manager());

insert into public.ts_storage_locations (code, name, zone) values
  ('A1', 'Anaquel A1', 'Bodega principal'),
  ('A2', 'Anaquel A2', 'Bodega principal'),
  ('B1', 'Estante B1', 'Accesorios')
on conflict (code) do nothing;

alter table public.ts_products add column if not exists location_id uuid;
do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_products_location_id_fkey' and conrelid = 'public.ts_products'::regclass) then
    alter table public.ts_products add constraint ts_products_location_id_fkey
      foreign key (location_id) references public.ts_storage_locations(id) on delete set null;
  end if;
end $$;
create index if not exists ts_products_location_idx on public.ts_products (location_id);

alter table public.ts_orders add column if not exists returned_at timestamp with time zone;
