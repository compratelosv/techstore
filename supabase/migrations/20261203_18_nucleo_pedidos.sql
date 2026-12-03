-- =====================================================================
-- NUCLEO PEDIDOS  ·  13 tablas
-- =====================================================================
-- Generado por `tools/generar_migraciones.py` desde db/ESQUEMA-COMPLETO.sql:
-- el texto es el que devuelve Postgres al describir su propio catálogo.
--
-- Tablas: ts_categories, ts_products, ts_profiles, ts_addresses, ts_shipping_zones, ts_orders, ts_order_items, ts_payments, ts_inventory_movements, ts_order_events, ts_shipments, ts_shipment_events, ts_quote_requests
-- Idempotente sin borrar nada (create ... if not exists y bloques condicionales).
-- =====================================================================


-- ---- funciones que usan estas tablas (RLS y disparadores) ----

CREATE OR REPLACE FUNCTION public.ts_ensure_package(p_order_id uuid)
 RETURNS ts_packages
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
declare v_p ts_packages; v_base text; v_n int;

CREATE OR REPLACE FUNCTION public.ts_guard_phone_change()
 RETURNS trigger
 LANGUAGE plpgsql
AS $function$
begin
  if coalesce(current_setting('ts.skip_phone_guard', true), '0') <> '1'
     and new.phone is distinct from old.phone then
    new.phone_verified := false;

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

CREATE OR REPLACE FUNCTION public.ts_orders_block_delivery_incident()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
begin
  if new.status in ('en_ruta','entregado') and old.status is distinct from new.status then
    if exists (select 1 from ts_incidents i where i.order_id = new.id and i.status not in ('resuelto','anulado')) then
      raise exception 'Este pedido tiene una contingencia abierta: resuélvela antes de entregarlo' using errcode = '23514';

CREATE OR REPLACE FUNCTION public.ts_release_slot_on_cancel()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
begin
  if new.status in ('cancelado','reembolsado')
     and coalesce(old.status::text,'') not in ('cancelado','reembolsado')
     and new.slot_id is not null then
    update ts_delivery_slots set booked = greatest(booked - 1, 0) where id = new.slot_id;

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

CREATE OR REPLACE FUNCTION public.ts_touch_updated_at()
 RETURNS trigger
 LANGUAGE plpgsql
AS $function$
begin
  new.updated_at := now();

CREATE OR REPLACE FUNCTION public.ts_trigger_ensure_package()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
begin
  if new.status in ('en_preparacion','listo','en_ruta','entregado') then
    perform ts_ensure_package(new.id);

CREATE OR REPLACE FUNCTION public.ts_trigger_referral_reward()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
declare v_ref ts_referrals; v_code text; v_promo uuid;

-- ---- tablas ----

CREATE TABLE IF NOT EXISTS public.ts_categories (
  id uuid not null default gen_random_uuid(),
  slug text not null,
  name text not null,
  sort_order integer not null default 0
);

CREATE TABLE IF NOT EXISTS public.ts_products (
  id uuid not null default gen_random_uuid(),
  sku text not null,
  name text not null,
  description text,
  brand text,
  category_id uuid,
  price numeric(10,2) not null,
  stock integer not null default 0,
  low_stock integer not null default 3,
  image_url text,
  active boolean not null default true,
  created_at timestamp with time zone not null default now(),
  updated_at timestamp with time zone not null default now(),
  barcode text,
  images jsonb not null default '[]'::jsonb,
  contingency_cap numeric(5,2),
  warranty_days integer,
  warranty_from date,
  product_kind text default 'unico'::text,
  restock_days integer,
  restock_note text,
  stock_damaged integer not null default 0,
  damaged_price numeric
);

CREATE TABLE IF NOT EXISTS public.ts_profiles (
  id uuid not null,
  email text,
  full_name text,
  phone text,
  role ts_staff_role not null default 'cliente'::ts_staff_role,
  created_at timestamp with time zone not null default now(),
  active boolean not null default true,
  scan_delivery boolean not null default true,
  phone_verified boolean not null default false,
  must_change_password boolean not null default false,
  password_changed_at timestamp with time zone,
  source text default 'online'::text,
  nit text,
  nrc text,
  dui text,
  address text,
  address_parts jsonb,
  referral_code text,
  billing_name text
);

CREATE TABLE IF NOT EXISTS public.ts_addresses (
  id uuid not null default gen_random_uuid(),
  user_id uuid not null,
  label text,
  line1 text not null,
  line2 text,
  city text not null,
  department text,
  phone text,
  is_default boolean not null default false,
  created_at timestamp with time zone not null default now()
);

CREATE TABLE IF NOT EXISTS public.ts_shipping_zones (
  id uuid not null default gen_random_uuid(),
  name text not null,
  cost numeric(10,2) not null default 0,
  free_over numeric(10,2),
  active boolean not null default true
);

CREATE TABLE IF NOT EXISTS public.ts_orders (
  id uuid not null default gen_random_uuid(),
  code text not null,
  user_id uuid,
  channel ts_channel not null default 'online'::ts_channel,
  status ts_order_status not null default 'pendiente_pago'::ts_order_status,
  fulfillment ts_fulfillment not null default 'envio'::ts_fulfillment,
  subtotal numeric(10,2) not null default 0,
  shipping_cost numeric(10,2) not null default 0,
  total numeric(10,2) not null default 0,
  customer_name text not null,
  customer_email text,
  customer_phone text,
  ship_line1 text,
  ship_line2 text,
  ship_city text,
  ship_department text,
  ship_notes text,
  zone_id uuid,
  paid_at timestamp with time zone,
  preparing_at timestamp with time zone,
  ready_at timestamp with time zone,
  delivered_at timestamp with time zone,
  cancelled_at timestamp with time zone,
  created_by uuid,
  created_at timestamp with time zone not null default now(),
  updated_at timestamp with time zone not null default now(),
  courier_id uuid,
  cash_session_id uuid,
  promo_id uuid,
  promo_code text,
  discount numeric(10,2) not null default 0,
  terms_accepted_at timestamp with time zone,
  pickup_point_id uuid,
  slot_id uuid,
  pickup_confirmed_at timestamp with time zone,
  no_show_count integer not null default 0,
  reschedule_count integer not null default 0,
  pickup_token uuid not null default gen_random_uuid(),
  refund_retained numeric(10,2),
  payment_method text default 'efectivo'::text,
  delivery_method text default 'propio'::text,
  cod_amount numeric(10,2),
  refund_status text,
  refund_amount numeric(10,2),
  cancel_reason text,
  voluntary_reschedules integer not null default 0,
  reschedule_reason text,
  pickup_confirm_channel text,
  refund_ref text,
  refund_at timestamp with time zone
);

CREATE TABLE IF NOT EXISTS public.ts_order_items (
  id uuid not null default gen_random_uuid(),
  order_id uuid not null,
  product_id uuid,
  sku text not null,
  name text not null,
  unit_price numeric(10,2) not null,
  qty integer not null,
  line_total numeric(10,2) not null
);

CREATE TABLE IF NOT EXISTS public.ts_payments (
  id uuid not null default gen_random_uuid(),
  order_id uuid not null,
  provider text not null default 'simulado'::text,
  status ts_payment_status not null default 'pendiente'::ts_payment_status,
  amount numeric(10,2) not null,
  reference text,
  raw jsonb,
  created_at timestamp with time zone not null default now()
);

CREATE TABLE IF NOT EXISTS public.ts_inventory_movements (
  id bigint not null default nextval('ts_inventory_movements_id_seq'::regclass),
  product_id uuid not null,
  delta integer not null,
  reason ts_movement_reason not null,
  order_id uuid,
  note text,
  user_id uuid,
  created_at timestamp with time zone not null default now()
);

CREATE TABLE IF NOT EXISTS public.ts_order_events (
  id bigint not null default nextval('ts_order_events_id_seq'::regclass),
  order_id uuid not null,
  from_status ts_order_status,
  to_status ts_order_status,
  note text,
  user_id uuid,
  created_at timestamp with time zone not null default now()
);

CREATE TABLE IF NOT EXISTS public.ts_shipments (
  id uuid not null default gen_random_uuid(),
  order_id uuid not null,
  carrier text not null default 'c807'::text,
  guia text,
  solicitud text,
  tracking_url text,
  status_code text,
  status_label text,
  reason_code text,
  eta_min timestamp with time zone,
  eta_max timestamp with time zone,
  servicio text not null default 'SER'::text,
  tipo_entrega text not null default 'NRML'::text,
  peso numeric(8,2),
  unidad_medida text default 'LB'::text,
  cod_amount numeric(10,2),
  dept_id integer,
  muni_id integer,
  destinatario text,
  direccion text,
  telefono text,
  label_path text,
  pod jsonb,
  raw jsonb,
  created_by uuid,
  created_at timestamp with time zone not null default now(),
  last_event_at timestamp with time zone,
  delivered_at timestamp with time zone
);

CREATE TABLE IF NOT EXISTS public.ts_shipment_events (
  id bigint not null default nextval('ts_shipment_events_id_seq'::regclass),
  shipment_id uuid not null,
  codigo text,
  estatus text,
  fecha timestamp with time zone,
  observaciones text,
  lat numeric(10,6),
  lon numeric(10,6),
  pod jsonb,
  source text not null default 'webhook'::text,
  created_at timestamp with time zone not null default now()
);

CREATE TABLE IF NOT EXISTS public.ts_quote_requests (
  id uuid not null default gen_random_uuid(),
  code text not null,
  requisition_id uuid not null,
  supplier_id uuid,
  supplier_name text,
  to_email text not null,
  cc_email text,
  subject text not null,
  body_html text not null,
  status ts_rfq_status not null default 'programada'::ts_rfq_status,
  transport text,
  provider_message_id text,
  attempts integer not null default 0,
  last_error text,
  sent_at timestamp with time zone,
  created_by uuid default auth.uid(),
  created_at timestamp with time zone not null default now()
);

-- ---- claves primarias, únicas y de control ----

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_categories_pkey'
                 and conrelid = 'public.ts_categories'::regclass) then
    alter table public.ts_categories add constraint ts_categories_pkey PRIMARY KEY (id);
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_categories_slug_key'
                 and conrelid = 'public.ts_categories'::regclass) then
    alter table public.ts_categories add constraint ts_categories_slug_key UNIQUE (slug);
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_products_low_stock_check'
                 and conrelid = 'public.ts_products'::regclass) then
    alter table public.ts_products add constraint ts_products_low_stock_check CHECK ((low_stock >= 0));
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_products_pkey'
                 and conrelid = 'public.ts_products'::regclass) then
    alter table public.ts_products add constraint ts_products_pkey PRIMARY KEY (id);
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_products_price_check'
                 and conrelid = 'public.ts_products'::regclass) then
    alter table public.ts_products add constraint ts_products_price_check CHECK ((price >= (0)::numeric));
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_products_product_kind_check'
                 and conrelid = 'public.ts_products'::regclass) then
    alter table public.ts_products add constraint ts_products_product_kind_check CHECK ((product_kind = ANY (ARRAY['unico'::text, 'ciclico'::text])));
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_products_sku_key'
                 and conrelid = 'public.ts_products'::regclass) then
    alter table public.ts_products add constraint ts_products_sku_key UNIQUE (sku);
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_products_stock_check'
                 and conrelid = 'public.ts_products'::regclass) then
    alter table public.ts_products add constraint ts_products_stock_check CHECK ((stock >= 0));
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_profiles_pkey'
                 and conrelid = 'public.ts_profiles'::regclass) then
    alter table public.ts_profiles add constraint ts_profiles_pkey PRIMARY KEY (id);
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_profiles_referral_code_key'
                 and conrelid = 'public.ts_profiles'::regclass) then
    alter table public.ts_profiles add constraint ts_profiles_referral_code_key UNIQUE (referral_code);
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_addresses_pkey'
                 and conrelid = 'public.ts_addresses'::regclass) then
    alter table public.ts_addresses add constraint ts_addresses_pkey PRIMARY KEY (id);
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_shipping_zones_cost_check'
                 and conrelid = 'public.ts_shipping_zones'::regclass) then
    alter table public.ts_shipping_zones add constraint ts_shipping_zones_cost_check CHECK ((cost >= (0)::numeric));
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_shipping_zones_free_over_check'
                 and conrelid = 'public.ts_shipping_zones'::regclass) then
    alter table public.ts_shipping_zones add constraint ts_shipping_zones_free_over_check CHECK ((free_over >= (0)::numeric));
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_shipping_zones_pkey'
                 and conrelid = 'public.ts_shipping_zones'::regclass) then
    alter table public.ts_shipping_zones add constraint ts_shipping_zones_pkey PRIMARY KEY (id);
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_orders_code_key'
                 and conrelid = 'public.ts_orders'::regclass) then
    alter table public.ts_orders add constraint ts_orders_code_key UNIQUE (code);
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_orders_delivery_method_chk'
                 and conrelid = 'public.ts_orders'::regclass) then
    alter table public.ts_orders add constraint ts_orders_delivery_method_chk CHECK ((delivery_method = ANY (ARRAY['retiro'::text, 'propio'::text, 'c807'::text])));
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_orders_pay_method'
                 and conrelid = 'public.ts_orders'::regclass) then
    alter table public.ts_orders add constraint ts_orders_pay_method CHECK ((payment_method = ANY (ARRAY['efectivo'::text, 'transferencia'::text, 'tarjeta'::text, 'wompi'::text])));
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_orders_pkey'
                 and conrelid = 'public.ts_orders'::regclass) then
    alter table public.ts_orders add constraint ts_orders_pkey PRIMARY KEY (id);
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_orders_shipping_cost_check'
                 and conrelid = 'public.ts_orders'::regclass) then
    alter table public.ts_orders add constraint ts_orders_shipping_cost_check CHECK ((shipping_cost >= (0)::numeric));
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_orders_subtotal_check'
                 and conrelid = 'public.ts_orders'::regclass) then
    alter table public.ts_orders add constraint ts_orders_subtotal_check CHECK ((subtotal >= (0)::numeric));
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_orders_total_check'
                 and conrelid = 'public.ts_orders'::regclass) then
    alter table public.ts_orders add constraint ts_orders_total_check CHECK ((total >= (0)::numeric));
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_order_items_line_total_check'
                 and conrelid = 'public.ts_order_items'::regclass) then
    alter table public.ts_order_items add constraint ts_order_items_line_total_check CHECK ((line_total >= (0)::numeric));
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_order_items_pkey'
                 and conrelid = 'public.ts_order_items'::regclass) then
    alter table public.ts_order_items add constraint ts_order_items_pkey PRIMARY KEY (id);
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_order_items_qty_check'
                 and conrelid = 'public.ts_order_items'::regclass) then
    alter table public.ts_order_items add constraint ts_order_items_qty_check CHECK ((qty > 0));
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_order_items_unit_price_check'
                 and conrelid = 'public.ts_order_items'::regclass) then
    alter table public.ts_order_items add constraint ts_order_items_unit_price_check CHECK ((unit_price >= (0)::numeric));
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_payments_amount_check'
                 and conrelid = 'public.ts_payments'::regclass) then
    alter table public.ts_payments add constraint ts_payments_amount_check CHECK ((amount >= (0)::numeric));
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_payments_pkey'
                 and conrelid = 'public.ts_payments'::regclass) then
    alter table public.ts_payments add constraint ts_payments_pkey PRIMARY KEY (id);
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_inventory_movements_pkey'
                 and conrelid = 'public.ts_inventory_movements'::regclass) then
    alter table public.ts_inventory_movements add constraint ts_inventory_movements_pkey PRIMARY KEY (id);
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_order_events_pkey'
                 and conrelid = 'public.ts_order_events'::regclass) then
    alter table public.ts_order_events add constraint ts_order_events_pkey PRIMARY KEY (id);
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_shipments_carrier_check'
                 and conrelid = 'public.ts_shipments'::regclass) then
    alter table public.ts_shipments add constraint ts_shipments_carrier_check CHECK ((carrier = ANY (ARRAY['propio'::text, 'c807'::text])));
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_shipments_pkey'
                 and conrelid = 'public.ts_shipments'::regclass) then
    alter table public.ts_shipments add constraint ts_shipments_pkey PRIMARY KEY (id);
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_shipment_events_pkey'
                 and conrelid = 'public.ts_shipment_events'::regclass) then
    alter table public.ts_shipment_events add constraint ts_shipment_events_pkey PRIMARY KEY (id);
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_shipment_events_source_check'
                 and conrelid = 'public.ts_shipment_events'::regclass) then
    alter table public.ts_shipment_events add constraint ts_shipment_events_source_check CHECK ((source = ANY (ARRAY['webhook'::text, 'sync'::text, 'poll'::text, 'manual'::text])));
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_quote_requests_code_key'
                 and conrelid = 'public.ts_quote_requests'::regclass) then
    alter table public.ts_quote_requests add constraint ts_quote_requests_code_key UNIQUE (code);
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_quote_requests_pkey'
                 and conrelid = 'public.ts_quote_requests'::regclass) then
    alter table public.ts_quote_requests add constraint ts_quote_requests_pkey PRIMARY KEY (id);
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_rfq_cc_fmt'
                 and conrelid = 'public.ts_quote_requests'::regclass) then
    alter table public.ts_quote_requests add constraint ts_rfq_cc_fmt CHECK (((cc_email IS NULL) OR (cc_email ~* '^[^@[:space:]]+@[^@[:space:]]+\.[^@[:space:]]+$'::text)));
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_rfq_to_fmt'
                 and conrelid = 'public.ts_quote_requests'::regclass) then
    alter table public.ts_quote_requests add constraint ts_rfq_to_fmt CHECK ((to_email ~* '^[^@[:space:]]+@[^@[:space:]]+\.[^@[:space:]]+$'::text));
  end if;
end $$;

-- ---- claves foráneas ----

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_products_category_id_fkey'
                 and conrelid = 'public.ts_products'::regclass) then
    alter table public.ts_products add constraint ts_products_category_id_fkey FOREIGN KEY (category_id) REFERENCES ts_categories(id) ON DELETE SET NULL;
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_profiles_id_fkey'
                 and conrelid = 'public.ts_profiles'::regclass) then
    alter table public.ts_profiles add constraint ts_profiles_id_fkey FOREIGN KEY (id) REFERENCES auth.users(id) ON DELETE CASCADE;
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_addresses_user_id_fkey'
                 and conrelid = 'public.ts_addresses'::regclass) then
    alter table public.ts_addresses add constraint ts_addresses_user_id_fkey FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE CASCADE;
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_orders_cash_session_id_fkey'
                 and conrelid = 'public.ts_orders'::regclass) then
    alter table public.ts_orders add constraint ts_orders_cash_session_id_fkey FOREIGN KEY (cash_session_id) REFERENCES ts_cash_sessions(id) ON DELETE SET NULL;
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_orders_courier_id_fkey'
                 and conrelid = 'public.ts_orders'::regclass) then
    alter table public.ts_orders add constraint ts_orders_courier_id_fkey FOREIGN KEY (courier_id) REFERENCES auth.users(id) ON DELETE SET NULL;
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_orders_created_by_fkey'
                 and conrelid = 'public.ts_orders'::regclass) then
    alter table public.ts_orders add constraint ts_orders_created_by_fkey FOREIGN KEY (created_by) REFERENCES auth.users(id);
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_orders_pickup_point_id_fkey'
                 and conrelid = 'public.ts_orders'::regclass) then
    alter table public.ts_orders add constraint ts_orders_pickup_point_id_fkey FOREIGN KEY (pickup_point_id) REFERENCES ts_pickup_points(id) ON DELETE SET NULL;
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_orders_promo_id_fkey'
                 and conrelid = 'public.ts_orders'::regclass) then
    alter table public.ts_orders add constraint ts_orders_promo_id_fkey FOREIGN KEY (promo_id) REFERENCES ts_promos(id) ON DELETE SET NULL;
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_orders_slot_id_fkey'
                 and conrelid = 'public.ts_orders'::regclass) then
    alter table public.ts_orders add constraint ts_orders_slot_id_fkey FOREIGN KEY (slot_id) REFERENCES ts_delivery_slots(id) ON DELETE SET NULL;
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_orders_user_id_fkey'
                 and conrelid = 'public.ts_orders'::regclass) then
    alter table public.ts_orders add constraint ts_orders_user_id_fkey FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE SET NULL;
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_orders_zone_id_fkey'
                 and conrelid = 'public.ts_orders'::regclass) then
    alter table public.ts_orders add constraint ts_orders_zone_id_fkey FOREIGN KEY (zone_id) REFERENCES ts_shipping_zones(id) ON DELETE SET NULL;
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_order_items_order_id_fkey'
                 and conrelid = 'public.ts_order_items'::regclass) then
    alter table public.ts_order_items add constraint ts_order_items_order_id_fkey FOREIGN KEY (order_id) REFERENCES ts_orders(id) ON DELETE CASCADE;
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_order_items_product_id_fkey'
                 and conrelid = 'public.ts_order_items'::regclass) then
    alter table public.ts_order_items add constraint ts_order_items_product_id_fkey FOREIGN KEY (product_id) REFERENCES ts_products(id) ON DELETE SET NULL;
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_payments_order_id_fkey'
                 and conrelid = 'public.ts_payments'::regclass) then
    alter table public.ts_payments add constraint ts_payments_order_id_fkey FOREIGN KEY (order_id) REFERENCES ts_orders(id) ON DELETE CASCADE;
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_inventory_movements_order_id_fkey'
                 and conrelid = 'public.ts_inventory_movements'::regclass) then
    alter table public.ts_inventory_movements add constraint ts_inventory_movements_order_id_fkey FOREIGN KEY (order_id) REFERENCES ts_orders(id) ON DELETE SET NULL;
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_inventory_movements_product_id_fkey'
                 and conrelid = 'public.ts_inventory_movements'::regclass) then
    alter table public.ts_inventory_movements add constraint ts_inventory_movements_product_id_fkey FOREIGN KEY (product_id) REFERENCES ts_products(id) ON DELETE CASCADE;
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_inventory_movements_user_id_fkey'
                 and conrelid = 'public.ts_inventory_movements'::regclass) then
    alter table public.ts_inventory_movements add constraint ts_inventory_movements_user_id_fkey FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE SET NULL;
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_order_events_order_id_fkey'
                 and conrelid = 'public.ts_order_events'::regclass) then
    alter table public.ts_order_events add constraint ts_order_events_order_id_fkey FOREIGN KEY (order_id) REFERENCES ts_orders(id) ON DELETE CASCADE;
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_order_events_user_id_fkey'
                 and conrelid = 'public.ts_order_events'::regclass) then
    alter table public.ts_order_events add constraint ts_order_events_user_id_fkey FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE SET NULL;
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_shipments_order_id_fkey'
                 and conrelid = 'public.ts_shipments'::regclass) then
    alter table public.ts_shipments add constraint ts_shipments_order_id_fkey FOREIGN KEY (order_id) REFERENCES ts_orders(id) ON DELETE CASCADE;
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_shipment_events_shipment_id_fkey'
                 and conrelid = 'public.ts_shipment_events'::regclass) then
    alter table public.ts_shipment_events add constraint ts_shipment_events_shipment_id_fkey FOREIGN KEY (shipment_id) REFERENCES ts_shipments(id) ON DELETE CASCADE;
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_quote_requests_requisition_id_fkey'
                 and conrelid = 'public.ts_quote_requests'::regclass) then
    alter table public.ts_quote_requests add constraint ts_quote_requests_requisition_id_fkey FOREIGN KEY (requisition_id) REFERENCES ts_requisitions(id) ON DELETE CASCADE;
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_quote_requests_supplier_id_fkey'
                 and conrelid = 'public.ts_quote_requests'::regclass) then
    alter table public.ts_quote_requests add constraint ts_quote_requests_supplier_id_fkey FOREIGN KEY (supplier_id) REFERENCES ts_suppliers(id);
  end if;
end $$;

-- ---- índices ----

CREATE INDEX IF NOT EXISTS ts_products_active_idx ON public.ts_products USING btree (active);
CREATE INDEX IF NOT EXISTS ts_products_category_idx ON public.ts_products USING btree (category_id);
CREATE UNIQUE INDEX IF NOT EXISTS ts_products_barcode_key ON public.ts_products USING btree (barcode) WHERE (barcode IS NOT NULL);
CREATE INDEX IF NOT EXISTS ts_addresses_user_idx ON public.ts_addresses USING btree (user_id);
CREATE INDEX IF NOT EXISTS ts_orders_cash_idx ON public.ts_orders USING btree (cash_session_id) WHERE (cash_session_id IS NOT NULL);
CREATE INDEX IF NOT EXISTS ts_orders_courier_idx ON public.ts_orders USING btree (courier_id) WHERE (courier_id IS NOT NULL);
CREATE INDEX IF NOT EXISTS ts_orders_status_idx ON public.ts_orders USING btree (status, created_at DESC);
CREATE INDEX IF NOT EXISTS ts_orders_user_idx ON public.ts_orders USING btree (user_id, created_at DESC);
CREATE INDEX IF NOT EXISTS ts_order_items_order_idx ON public.ts_order_items USING btree (order_id);
CREATE INDEX IF NOT EXISTS ts_payments_order_idx ON public.ts_payments USING btree (order_id);
CREATE INDEX IF NOT EXISTS ts_movements_product_idx ON public.ts_inventory_movements USING btree (product_id, created_at DESC);
CREATE INDEX IF NOT EXISTS ts_order_events_order_idx ON public.ts_order_events USING btree (order_id, created_at);
CREATE INDEX IF NOT EXISTS ts_shipments_order_idx ON public.ts_shipments USING btree (order_id);
CREATE INDEX IF NOT EXISTS ts_shipments_status_idx ON public.ts_shipments USING btree (status_code);
CREATE UNIQUE INDEX IF NOT EXISTS ts_shipments_guia_uidx ON public.ts_shipments USING btree (guia) WHERE (guia IS NOT NULL);
CREATE INDEX IF NOT EXISTS ts_shipment_events_ship_idx ON public.ts_shipment_events USING btree (shipment_id);
CREATE UNIQUE INDEX IF NOT EXISTS ts_shipment_events_uidx ON public.ts_shipment_events USING btree (shipment_id, COALESCE(codigo, ''::text), COALESCE(fecha, '1970-01-01 00:00:00+00'::timestamp with time zone));
CREATE INDEX IF NOT EXISTS ts_rfq_req_idx ON public.ts_quote_requests USING btree (requisition_id, created_at DESC);
CREATE INDEX IF NOT EXISTS ts_rfq_status_idx ON public.ts_quote_requests USING btree (status);

-- ---- seguridad por fila ----

ALTER TABLE public.ts_categories ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.ts_products ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.ts_profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.ts_addresses ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.ts_shipping_zones ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.ts_orders ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.ts_order_items ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.ts_payments ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.ts_inventory_movements ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.ts_order_events ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.ts_shipments ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.ts_shipment_events ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.ts_quote_requests ENABLE ROW LEVEL SECURITY;

-- ---- políticas de acceso ----

DROP POLICY IF EXISTS "ts_categories_read" ON public.ts_categories;
create policy ts_categories_read on public.ts_categories for all to public using (true);

DROP POLICY IF EXISTS "ts_categories_write" ON public.ts_categories;
create policy ts_categories_write on public.ts_categories for all to authenticated using (ts_is_manager()) with check (ts_is_manager());

DROP POLICY IF EXISTS "ts_products_read" ON public.ts_products;
create policy ts_products_read on public.ts_products for all to public using ((active OR ts_is_staff()));

DROP POLICY IF EXISTS "ts_products_write" ON public.ts_products;
create policy ts_products_write on public.ts_products for all to authenticated using (ts_is_manager()) with check (ts_is_manager());

DROP POLICY IF EXISTS "ts_profiles_read" ON public.ts_profiles;
create policy ts_profiles_read on public.ts_profiles for all to public using (((id = auth.uid()) OR ts_is_admin()));

DROP POLICY IF EXISTS "ts_profiles_update_own" ON public.ts_profiles;
create policy ts_profiles_update_own on public.ts_profiles for all to public using ((id = auth.uid())) with check ((id = auth.uid()));

DROP POLICY IF EXISTS "ts_addresses_own" ON public.ts_addresses;
create policy ts_addresses_own on public.ts_addresses for all to public using ((user_id = auth.uid())) with check ((user_id = auth.uid()));

DROP POLICY IF EXISTS "ts_zones_read" ON public.ts_shipping_zones;
create policy ts_zones_read on public.ts_shipping_zones for all to public using ((active OR ts_is_staff()));

DROP POLICY IF EXISTS "ts_zones_write" ON public.ts_shipping_zones;
create policy ts_zones_write on public.ts_shipping_zones for all to authenticated using (ts_is_manager()) with check (ts_is_manager());

DROP POLICY IF EXISTS "ts_orders_acct" ON public.ts_orders;
create policy ts_orders_acct on public.ts_orders for all to authenticated using (ts_is_accountant());

DROP POLICY IF EXISTS "ts_orders_read" ON public.ts_orders;
create policy ts_orders_read on public.ts_orders for all to authenticated using (((user_id = auth.uid()) OR ts_is_manager() OR ts_is_cashier()));

DROP POLICY IF EXISTS "ts_orders_update" ON public.ts_orders;
create policy ts_orders_update on public.ts_orders for all to authenticated using (ts_is_manager()) with check (ts_is_manager());

DROP POLICY IF EXISTS "ts_items_read" ON public.ts_order_items;
create policy ts_items_read on public.ts_order_items for all to authenticated using ((EXISTS ( SELECT 1
   FROM ts_orders o
  WHERE ((o.id = ts_order_items.order_id) AND ((o.user_id = auth.uid()) OR ts_is_manager() OR (ts_is_cashier() AND (o.channel = 'pos'::ts_channel)))))));

DROP POLICY IF EXISTS "ts_order_items_acct" ON public.ts_order_items;
create policy ts_order_items_acct on public.ts_order_items for all to authenticated using (ts_is_accountant());

DROP POLICY IF EXISTS "ts_payments_acct" ON public.ts_payments;
create policy ts_payments_acct on public.ts_payments for all to authenticated using (ts_is_accountant());

DROP POLICY IF EXISTS "ts_payments_read" ON public.ts_payments;
create policy ts_payments_read on public.ts_payments for all to authenticated using ((EXISTS ( SELECT 1
   FROM ts_orders o
  WHERE ((o.id = ts_payments.order_id) AND ((o.user_id = auth.uid()) OR ts_is_manager() OR (ts_is_cashier() AND (o.channel = 'pos'::ts_channel)))))));

DROP POLICY IF EXISTS "ts_movements_read" ON public.ts_inventory_movements;
create policy ts_movements_read on public.ts_inventory_movements for all to authenticated using (ts_is_manager());

DROP POLICY IF EXISTS "ts_events_read" ON public.ts_order_events;
create policy ts_events_read on public.ts_order_events for all to authenticated using ((EXISTS ( SELECT 1
   FROM ts_orders o
  WHERE ((o.id = ts_order_events.order_id) AND ((o.user_id = auth.uid()) OR ts_is_manager() OR (ts_is_cashier() AND (o.channel = 'pos'::ts_channel)))))));

DROP POLICY IF EXISTS "ts_shipments_read" ON public.ts_shipments;
create policy ts_shipments_read on public.ts_shipments for all to public using ((ts_is_staff() OR (EXISTS ( SELECT 1
   FROM ts_orders o
  WHERE ((o.id = ts_shipments.order_id) AND (o.user_id = auth.uid()))))));

DROP POLICY IF EXISTS "ts_shipments_write" ON public.ts_shipments;
create policy ts_shipments_write on public.ts_shipments for all to public using (ts_is_staff()) with check (ts_is_staff());

DROP POLICY IF EXISTS "ts_ship_events_read" ON public.ts_shipment_events;
create policy ts_ship_events_read on public.ts_shipment_events for all to public using ((ts_is_staff() OR (EXISTS ( SELECT 1
   FROM (ts_shipments s
     JOIN ts_orders o ON ((o.id = s.order_id)))
  WHERE ((s.id = ts_shipment_events.shipment_id) AND (o.user_id = auth.uid()))))));

DROP POLICY IF EXISTS "ts_rfq_read" ON public.ts_quote_requests;
create policy ts_rfq_read on public.ts_quote_requests for all to authenticated using (ts_req_can_see(requisition_id));

-- ---- disparadores ----

DROP TRIGGER IF EXISTS ts_products_touch ON public.ts_products;
CREATE TRIGGER ts_products_touch BEFORE UPDATE ON public.ts_products FOR EACH ROW EXECUTE FUNCTION ts_touch_updated_at();
DROP TRIGGER IF EXISTS ts_profiles_phone_guard ON public.ts_profiles;
CREATE TRIGGER ts_profiles_phone_guard BEFORE UPDATE ON public.ts_profiles FOR EACH ROW EXECUTE FUNCTION ts_guard_phone_change();
DROP TRIGGER IF EXISTS trg_ensure_package ON public.ts_orders;
CREATE TRIGGER trg_ensure_package AFTER INSERT OR UPDATE OF status ON public.ts_orders FOR EACH ROW EXECUTE FUNCTION ts_trigger_ensure_package();
DROP TRIGGER IF EXISTS trg_referral_reward ON public.ts_orders;
CREATE TRIGGER trg_referral_reward AFTER UPDATE ON public.ts_orders FOR EACH ROW EXECUTE FUNCTION ts_trigger_referral_reward();
DROP TRIGGER IF EXISTS ts_orders_delivery_incident ON public.ts_orders;
CREATE TRIGGER ts_orders_delivery_incident BEFORE UPDATE ON public.ts_orders FOR EACH ROW EXECUTE FUNCTION ts_orders_block_delivery_incident();
DROP TRIGGER IF EXISTS ts_orders_release_slot ON public.ts_orders;
CREATE TRIGGER ts_orders_release_slot AFTER UPDATE OF status ON public.ts_orders FOR EACH ROW EXECUTE FUNCTION ts_release_slot_on_cancel();
DROP TRIGGER IF EXISTS ts_orders_touch ON public.ts_orders;
CREATE TRIGGER ts_orders_touch BEFORE UPDATE ON public.ts_orders FOR EACH ROW EXECUTE FUNCTION ts_touch_updated_at();
