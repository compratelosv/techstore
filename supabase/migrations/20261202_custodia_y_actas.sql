-- Cadena de custodia y actas de traspaso.
-- Cada paso de mano de la mercancía queda firmado: quién entrega, quién recibe,
-- en qué fase del proceso y con qué condición (conforme o con reserva).
-- La fase del caso de contingencia sale del acta vigente, no del criterio de
-- quien reporta. Con reserva hay 4 horas para reportar daño no visible.

-- Fases del proceso
do $d$ begin
  create type public.ts_custody_phase as enum (
    'ingreso_bodega','bodega_interna','entrega_transportista','en_ruta','entrega_cliente');
exception when duplicate_object then null; end $d$;

do $d$ begin
  create type public.ts_custody_condition as enum ('conforme','con_reserva');
exception when duplicate_object then null; end $d$;

-- Quién tiene la custodia ahora (el rol transportista no entra en ts_is_staff)
create or replace function public.ts_is_courier()
returns boolean language sql stable security definer set search_path to 'public','pg_temp' as $f$
  select exists (select 1 from ts_profiles p where p.id = auth.uid() and p.role = 'transportista');
$f$;

-- Acta de traspaso
create table if not exists public.ts_custody (
  id uuid primary key default gen_random_uuid(),
  order_id uuid not null references public.ts_orders(id) on delete cascade,
  phase public.ts_custody_phase not null,
  from_area text,
  to_area text,
  from_user uuid,
  to_user uuid,
  condition public.ts_custody_condition not null default 'conforme',
  note text,
  signer_name text,
  signer_dui text,
  signed_at timestamptz not null default now(),
  reserves_until timestamptz,
  photos text[] default '{}',
  created_by uuid default auth.uid(),
  created_at timestamptz not null default now()
);

-- Recepción con reserva: abre la ventana para reportar daño no visible
create or replace function public.ts_custody_reserve()
returns trigger language plpgsql set search_path to 'public','pg_temp' as $f$
begin
  if new.condition = 'con_reserva' and new.reserves_until is null then
    new.reserves_until := coalesce(new.signed_at, now()) + interval '4 hours';
  end if;
  return new;
end $f$;

drop trigger if exists ts_custody_reserve_trg on public.ts_custody;
create trigger ts_custody_reserve_trg before insert or update on public.ts_custody
  for each row execute function public.ts_custody_reserve();

create index if not exists ts_custody_order_idx on public.ts_custody (order_id, signed_at desc);
create index if not exists ts_custody_phase_idx on public.ts_custody (phase);

-- Qué iba en el acta, ítem por ítem
create table if not exists public.ts_custody_lines (
  id uuid primary key default gen_random_uuid(),
  custody_id uuid not null references public.ts_custody(id) on delete cascade,
  order_item_id uuid references public.ts_order_items(id) on delete cascade,
  qty integer default 1,
  condition public.ts_custody_condition not null default 'conforme',
  note text
);

create index if not exists ts_custody_lines_custody_idx on public.ts_custody_lines (custody_id);

-- Varios productos afectados dentro del mismo caso
create table if not exists public.ts_incident_items (
  id uuid primary key default gen_random_uuid(),
  incident_id uuid not null references public.ts_incidents(id) on delete cascade,
  order_item_id uuid references public.ts_order_items(id) on delete cascade,
  qty_damaged integer default 1,
  severity public.ts_incident_severity,
  offer_json jsonb,
  created_at timestamptz not null default now(),
  unique (incident_id, order_item_id)
);

create index if not exists ts_incident_items_inc_idx on public.ts_incident_items (incident_id);

-- El caso guarda fase, acta, área responsable y la oferta aprobada por el CEO
alter table public.ts_incidents
  add column if not exists phase public.ts_custody_phase,
  add column if not exists custody_id uuid references public.ts_custody(id) on delete set null,
  add column if not exists area_responsable text,
  add column if not exists offer_approved jsonb;

do $d$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_incidents_area_check') then
    alter table public.ts_incidents add constraint ts_incidents_area_check
      check (area_responsable is null or area_responsable in ('compras','bodega','transporte','cliente'));
  end if;
end $d$;

-- RLS
alter table public.ts_custody enable row level security;
alter table public.ts_custody_lines enable row level security;
alter table public.ts_incident_items enable row level security;

drop policy if exists "custodia: leer" on public.ts_custody;
create policy "custodia: leer" on public.ts_custody for select
  using (ts_is_staff() or ts_is_admin() or ts_is_courier()
         or exists (select 1 from ts_orders o where o.id = order_id and o.user_id = auth.uid()));

drop policy if exists "custodia: firmar" on public.ts_custody;
create policy "custodia: firmar" on public.ts_custody for insert
  with check (ts_is_staff() or ts_is_admin() or ts_is_courier());

drop policy if exists "custodia: corregir" on public.ts_custody;
create policy "custodia: corregir" on public.ts_custody for update
  using (ts_is_admin()) with check (ts_is_admin());

drop policy if exists "lineas: leer" on public.ts_custody_lines;
create policy "lineas: leer" on public.ts_custody_lines for select
  using (exists (select 1 from ts_custody c where c.id = custody_id));

drop policy if exists "lineas: escribir" on public.ts_custody_lines;
create policy "lineas: escribir" on public.ts_custody_lines for insert
  with check (ts_is_staff() or ts_is_admin() or ts_is_courier());

drop policy if exists "caso items: leer" on public.ts_incident_items;
create policy "caso items: leer" on public.ts_incident_items for select
  using (ts_incident_can_see(incident_id) or ts_is_staff() or ts_is_admin());

drop policy if exists "caso items: escribir" on public.ts_incident_items;
create policy "caso items: escribir" on public.ts_incident_items for all
  using (ts_is_staff() or ts_is_admin()) with check (ts_is_staff() or ts_is_admin());
