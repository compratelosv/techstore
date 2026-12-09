-- TechStore SV · esquema completo de la base
-- Generado con tools/backup_esquema.py (no editar a mano).
-- Orden: secuencias, tablas, llaves, índices, RLS, políticas, disparadores,
--        funciones y permisos (así se puede aplicar de corrido).
-- Para reconstruir: psql -f db/ESQUEMA-COMPLETO.sql sobre una base vacía.

create sequence public.shop_pedido_seq start with 1 increment by 1 minvalue 1 maxvalue 9223372036854775807 no cycle;
create sequence public.ts_admin_audit_id_seq start with 1 increment by 1 minvalue 1 maxvalue 9223372036854775807 no cycle;
create sequence public.ts_backup_runs_id_seq start with 1 increment by 1 minvalue 1 maxvalue 9223372036854775807 no cycle;
create sequence public.ts_case_events_id_seq start with 1 increment by 1 minvalue 1 maxvalue 9223372036854775807 no cycle;
create sequence public.ts_case_seq start with 1 increment by 1 minvalue 1 maxvalue 9223372036854775807 no cycle;
create sequence public.ts_cash_seq start with 1 increment by 1 minvalue 1 maxvalue 9223372036854775807 no cycle;
create sequence public.ts_ccf_seq start with 1 increment by 1 minvalue 1 maxvalue 9223372036854775807 no cycle;
create sequence public.ts_content_seq start with 1 increment by 1 minvalue 1 maxvalue 9223372036854775807 no cycle;
create sequence public.ts_dte_log_id_seq start with 1 increment by 1 minvalue 1 maxvalue 9223372036854775807 no cycle;
create sequence public.ts_incident_seq start with 1 increment by 1 minvalue 1 maxvalue 9223372036854775807 no cycle;
create sequence public.ts_inventory_movements_id_seq start with 1 increment by 1 minvalue 1 maxvalue 9223372036854775807 no cycle;
create sequence public.ts_oc_seq start with 1 increment by 1 minvalue 1 maxvalue 9223372036854775807 no cycle;
create sequence public.ts_order_events_id_seq start with 1 increment by 1 minvalue 1 maxvalue 9223372036854775807 no cycle;
create sequence public.ts_order_seq start with 1000 increment by 1 minvalue 1 maxvalue 9223372036854775807 no cycle;
create sequence public.ts_purchase_seq start with 1 increment by 1 minvalue 1 maxvalue 9223372036854775807 no cycle;
create sequence public.ts_quote_seq start with 1 increment by 1 minvalue 1 maxvalue 9223372036854775807 no cycle;
create sequence public.ts_req_seq start with 1 increment by 1 minvalue 1 maxvalue 9223372036854775807 no cycle;
create sequence public.ts_rfq_seq start with 1 increment by 1 minvalue 1 maxvalue 9223372036854775807 no cycle;
create sequence public.ts_shipment_events_id_seq start with 1 increment by 1 minvalue 1 maxvalue 9223372036854775807 no cycle;
create sequence public.ts_ticket_seq start with 1 increment by 1 minvalue 1 maxvalue 9223372036854775807 no cycle;
create table public.shop_admins (
  email text not null,
  nombre text,
  activo boolean not null default true,
  creado_en timestamp with time zone not null default now()
);
create table public.shop_categorias (
  id uuid not null default gen_random_uuid(),
  slug text not null,
  nombre text not null,
  descripcion text,
  orden integer not null default 0,
  activa boolean not null default true,
  creado_en timestamp with time zone not null default now()
);
create table public.shop_clientes (
  id uuid not null,
  nombre text,
  telefono text,
  dui text,
  codigo_ref text,
  referido_por text,
  creado_en timestamp with time zone not null default now()
);
create table public.shop_cupones (
  id uuid not null default gen_random_uuid(),
  codigo text not null,
  descripcion text,
  tipo text not null,
  valor numeric(10,2) not null,
  minimo_compra numeric(10,2) not null default 0,
  usos_maximos integer,
  usos_actuales integer not null default 0,
  cliente_id uuid,
  valido_desde timestamp with time zone not null default now(),
  valido_hasta timestamp with time zone,
  activo boolean not null default true,
  creado_en timestamp with time zone not null default now()
);
create table public.shop_direcciones (
  id uuid not null default gen_random_uuid(),
  cliente_id uuid not null,
  etiqueta text,
  nombre_recibe text not null,
  telefono text not null,
  departamento text not null,
  municipio text not null,
  direccion text not null,
  referencia text,
  lat numeric(9,6),
  lng numeric(9,6),
  predeterminada boolean not null default false,
  creado_en timestamp with time zone not null default now()
);
create table public.shop_pedido_items (
  id uuid not null default gen_random_uuid(),
  pedido_id uuid not null,
  producto_id uuid,
  nombre_producto text not null,
  precio_unitario numeric(10,2) not null,
  cantidad integer not null default 1,
  talla text,
  imagen text,
  creado_en timestamp with time zone not null default now()
);
create table public.shop_pedidos (
  id uuid not null default gen_random_uuid(),
  numero text,
  estado text not null default 'pendiente'::text,
  cliente_id uuid,
  invitado_email text,
  nombre_contacto text not null,
  telefono text not null,
  email text,
  tipo_entrega text not null default 'casa'::text,
  direccion text,
  departamento text,
  municipio text,
  referencia text,
  subtotal numeric(10,2) not null default 0,
  descuento numeric(10,2) not null default 0,
  envio numeric(10,2) not null default 0,
  total numeric(10,2) not null default 0,
  cupon_codigo text,
  metodo_pago text not null default 'contraentrega'::text,
  estado_pago text not null default 'pendiente'::text,
  wompi_id_transaccion text,
  wompi_enlace_id text,
  idempotency_key text,
  notas text,
  creado_en timestamp with time zone not null default now(),
  actualizado_en timestamp with time zone not null default now()
);
create table public.shop_productos (
  id uuid not null default gen_random_uuid(),
  sku text,
  nombre text not null,
  slug text,
  descripcion text,
  categoria_id uuid not null,
  subtipo text,
  marca text,
  talla text,
  color text,
  condicion text not null default 'Como nuevo'::text,
  precio numeric(10,2) not null,
  precio_antes numeric(10,2),
  stock integer not null default 1,
  imagenes text[] not null default '{}'::text[],
  destacado boolean not null default false,
  activo boolean not null default true,
  vence_en date,
  creado_en timestamp with time zone not null default now(),
  actualizado_en timestamp with time zone not null default now(),
  orden integer not null default 100
);
create table public.ts_addresses (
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
create table public.ts_admin_alerts (
  id uuid not null default gen_random_uuid(),
  kind text not null,
  order_id uuid,
  incident_id uuid,
  title text not null,
  body text,
  amount numeric,
  payload jsonb,
  status text not null default 'nueva'::text,
  created_at timestamp with time zone default now(),
  seen_at timestamp with time zone,
  done_at timestamp with time zone,
  done_by uuid
);
create table public.ts_admin_audit (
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
create table public.ts_backup_config (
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
create table public.ts_backup_runs (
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
create table public.ts_bank_accounts (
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
create table public.ts_c807_agencies (
  id integer not null,
  nombre text,
  direccion text,
  latitud numeric(10,6),
  longitud numeric(10,6),
  hora_apertura time without time zone,
  hora_cierre time without time zone,
  synced_at timestamp with time zone not null default now()
);
create table public.ts_c807_departments (
  id integer not null,
  nombre text not null,
  codigo text,
  synced_at timestamp with time zone not null default now()
);
create table public.ts_c807_municipalities (
  id integer not null,
  department_id integer not null,
  nombre text not null,
  synced_at timestamp with time zone not null default now()
);
create table public.ts_campaigns (
  id uuid not null default gen_random_uuid(),
  name text not null,
  objective text,
  starts_on date,
  ends_on date,
  status text not null default 'planeada'::text,
  color text default '#6366f1'::text,
  created_at timestamp with time zone not null default now()
);
create table public.ts_case_events (
  id bigint not null default nextval('ts_case_events_id_seq'::regclass),
  case_id uuid not null,
  actor_id uuid,
  action text not null,
  note text,
  created_at timestamp with time zone not null default now()
);
create table public.ts_case_messages (
  id uuid not null default gen_random_uuid(),
  case_id uuid not null,
  direction text not null,
  channel text not null default 'panel'::text,
  author_id uuid,
  author_name text,
  body text not null,
  created_at timestamp with time zone not null default now()
);
create table public.ts_cases (
  id uuid not null default gen_random_uuid(),
  code text not null,
  user_id uuid,
  contact_name text not null,
  contact_phone text,
  contact_email text,
  channel text not null,
  category text not null,
  subject text not null,
  priority text not null default 'normal'::text,
  status text not null default 'nuevo'::text,
  assigned_to uuid,
  order_id uuid,
  resolution_code text,
  resolution_notes text,
  satisfaction smallint,
  due_first timestamp with time zone,
  due_resolve timestamp with time zone,
  first_response_at timestamp with time zone,
  resolved_at timestamp with time zone,
  closed_at timestamp with time zone,
  created_by uuid,
  created_at timestamp with time zone not null default now(),
  updated_at timestamp with time zone not null default now()
);
create table public.ts_cash_movements (
  id uuid not null default gen_random_uuid(),
  session_id uuid not null,
  kind text not null,
  amount numeric(10,2) not null,
  reason text,
  user_id uuid,
  created_at timestamp with time zone not null default now()
);
create table public.ts_cash_sessions (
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
create table public.ts_categories (
  id uuid not null default gen_random_uuid(),
  slug text not null,
  name text not null,
  sort_order integer not null default 0
);
create table public.ts_chat_messages (
  id uuid not null default gen_random_uuid(),
  conversation_id uuid not null,
  author_id uuid,
  body text,
  kind text not null default 'texto'::text,
  attachment_path text,
  reply_to uuid,
  created_at timestamp with time zone not null default now(),
  edited_at timestamp with time zone,
  deleted_at timestamp with time zone
);
create table public.ts_content (
  id uuid not null default gen_random_uuid(),
  code text not null default ('MK-'::text || lpad((nextval('ts_content_seq'::regclass))::text, 5, '0'::text)),
  title text not null,
  kind text not null default 'producto'::text,
  status ts_content_status not null default 'idea'::ts_content_status,
  networks text[] not null default ARRAY['instagram'::text],
  product_id uuid,
  campaign_id uuid,
  hook text,
  body text,
  cta text,
  hashtags text,
  template text default 'precio'::text,
  media_url text,
  scheduled_for timestamp with time zone,
  published_at timestamp with time zone,
  published_url text,
  notes text,
  created_by uuid,
  created_at timestamp with time zone not null default now(),
  updated_at timestamp with time zone not null default now()
);
create table public.ts_content_ideas (
  id uuid not null default gen_random_uuid(),
  text text not null,
  tags text,
  used boolean not null default false,
  created_at timestamp with time zone not null default now()
);
create table public.ts_content_metrics (
  id uuid not null default gen_random_uuid(),
  content_id uuid not null,
  network text not null,
  measured_on date not null default CURRENT_DATE,
  reach integer not null default 0,
  likes integer not null default 0,
  comments integer not null default 0,
  saves integer not null default 0,
  shares integer not null default 0,
  clicks integer not null default 0
);
create table public.ts_conversation_members (
  conversation_id uuid not null,
  user_id uuid not null,
  member_role text not null default 'miembro'::text,
  last_read_at timestamp with time zone not null default '1970-01-01 00:00:00+00'::timestamp with time zone,
  joined_at timestamp with time zone not null default now()
);
create table public.ts_conversations (
  id uuid not null default gen_random_uuid(),
  kind ts_conv_kind not null,
  title text not null,
  area text,
  order_id uuid,
  created_by uuid,
  created_at timestamp with time zone not null default now(),
  last_message_at timestamp with time zone not null default now(),
  archived_at timestamp with time zone,
  dm_key text
);
create table public.ts_custody (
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
create table public.ts_custody_lines (
  id uuid not null default gen_random_uuid(),
  custody_id uuid not null,
  order_item_id uuid,
  qty integer default 1,
  condition ts_custody_condition not null default 'conforme'::ts_custody_condition,
  note text
);
create table public.ts_customer_notes (
  id uuid not null default gen_random_uuid(),
  user_id uuid not null,
  note text not null,
  created_by uuid,
  created_at timestamp with time zone not null default now()
);
create table public.ts_damaged_stock (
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
create table public.ts_delivery_proofs (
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
create table public.ts_delivery_scans (
  id uuid not null default gen_random_uuid(),
  order_id uuid not null,
  code text not null,
  item_id uuid,
  scanned_by uuid,
  created_at timestamp with time zone not null default now(),
  package_id uuid,
  phase text not null default 'carga'::text
);
create table public.ts_delivery_slots (
  id uuid not null default gen_random_uuid(),
  point_id uuid not null,
  slot_date date not null,
  start_time time without time zone not null,
  end_time time without time zone not null,
  capacity integer not null default 1,
  booked integer not null default 0,
  created_at timestamp with time zone not null default now()
);
create table public.ts_departments (
  id uuid not null default gen_random_uuid(),
  name text not null,
  budget_monthly numeric(12,2),
  active boolean not null default true,
  created_at timestamp with time zone not null default now()
);
create table public.ts_doc_series (
  id uuid not null default gen_random_uuid(),
  doc_type ts_doc_type not null,
  prefix text not null,
  yr integer not null default (EXTRACT(year FROM now()))::integer,
  next_number bigint not null default 1,
  active boolean not null default true
);
create table public.ts_documents (
  id uuid not null default gen_random_uuid(),
  order_id uuid not null,
  kind text not null,
  folio text not null,
  total numeric(10,2) not null,
  is_demo boolean not null default true,
  issued_at timestamp with time zone not null default now()
);
create table public.ts_dte_log (
  id bigint not null default nextval('ts_dte_log_id_seq'::regclass),
  doc_id uuid,
  at timestamp with time zone not null default now(),
  step text not null,
  ok boolean not null default true,
  http_status integer,
  detail text
);
create table public.ts_fiscal_config (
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
create table public.ts_help_articles (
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
create table public.ts_incident_docs (
  id uuid not null default gen_random_uuid(),
  incident_id uuid not null,
  kind text not null,
  file_path text not null,
  file_name text,
  uploaded_by uuid,
  created_at timestamp with time zone not null default now()
);
create table public.ts_incident_events (
  id uuid not null default gen_random_uuid(),
  incident_id uuid not null,
  from_status ts_incident_status,
  to_status ts_incident_status,
  note text,
  user_id uuid,
  created_at timestamp with time zone not null default now()
);
create table public.ts_incident_items (
  id uuid not null default gen_random_uuid(),
  incident_id uuid not null,
  order_item_id uuid,
  qty_damaged integer default 1,
  severity ts_incident_severity,
  offer_json jsonb,
  created_at timestamp with time zone not null default now()
);
create table public.ts_incident_messages (
  id uuid not null default gen_random_uuid(),
  incident_id uuid not null,
  sender_role text not null,
  sender_id uuid,
  sender_name text,
  body text not null,
  created_at timestamp with time zone not null default now()
);
create table public.ts_incident_offers (
  id uuid not null default gen_random_uuid(),
  incident_id uuid not null,
  token uuid not null default gen_random_uuid(),
  options jsonb not null default '[]'::jsonb,
  viewed_at timestamp with time zone,
  answered_at timestamp with time zone,
  created_at timestamp with time zone not null default now()
);
create table public.ts_incidents (
  id uuid not null default gen_random_uuid(),
  code text not null default ('CON-'::text || lpad((nextval('ts_incident_seq'::regclass))::text, 5, '0'::text)),
  order_id uuid not null,
  order_item_id uuid,
  product_id uuid,
  sku text,
  product_name text,
  qty integer not null default 1,
  severity ts_incident_severity not null,
  functional boolean not null default true,
  description text not null,
  unit_price numeric(12,2) not null default 0,
  discount_pct numeric(5,2) not null default 0,
  discount_amount numeric(12,2) not null default 0,
  coupon_code text,
  status ts_incident_status not null default 'reportado'::ts_incident_status,
  reported_by uuid,
  authorized_by uuid,
  authorized_at timestamp with time zone,
  offered_at timestamp with time zone,
  expires_at timestamp with time zone,
  decided_at timestamp with time zone,
  customer_action ts_incident_action,
  resolved_at timestamp with time zone,
  resolved_by uuid,
  refund_amount numeric(12,2) not null default 0,
  refund_reference text,
  replacement_sku text,
  damaged_stock_id uuid,
  notes text,
  created_at timestamp with time zone not null default now(),
  updated_at timestamp with time zone not null default now(),
  compensation_mode text,
  cash_paid_at timestamp with time zone,
  cash_paid_by uuid,
  requires_approval boolean default false,
  approval_reason text,
  offer_snapshot jsonb,
  stock_restored_at timestamp with time zone,
  liquidation_pct integer,
  units_damaged integer default 1,
  phase ts_custody_phase,
  custody_id uuid,
  area_responsable text,
  offer_approved jsonb,
  group_id uuid
);
create table public.ts_inventory_movements (
  id bigint not null default nextval('ts_inventory_movements_id_seq'::regclass),
  product_id uuid not null,
  delta integer not null,
  reason ts_movement_reason not null,
  order_id uuid,
  note text,
  user_id uuid,
  created_at timestamp with time zone not null default now()
);
create table public.ts_messages (
  id uuid not null default gen_random_uuid(),
  user_id uuid not null,
  order_id uuid,
  kind text not null,
  title text not null,
  body text not null,
  action text,
  action_due_at timestamp with time zone,
  action_result text,
  action_at timestamp with time zone,
  channel text not null default 'web'::text,
  dedupe_key text,
  read_at timestamp with time zone,
  created_at timestamp with time zone not null default now()
);
create table public.ts_notifications (
  id uuid not null default gen_random_uuid(),
  order_id uuid,
  user_id uuid,
  channel text not null default 'whatsapp'::text,
  kind text not null,
  to_phone text,
  body text,
  status text not null default 'simulado'::text,
  created_at timestamp with time zone not null default now()
);
create table public.ts_order_events (
  id bigint not null default nextval('ts_order_events_id_seq'::regclass),
  order_id uuid not null,
  from_status ts_order_status,
  to_status ts_order_status,
  note text,
  user_id uuid,
  created_at timestamp with time zone not null default now()
);
create table public.ts_order_items (
  id uuid not null default gen_random_uuid(),
  order_id uuid not null,
  product_id uuid,
  sku text not null,
  name text not null,
  unit_price numeric(10,2) not null,
  qty integer not null,
  line_total numeric(10,2) not null
);
create table public.ts_orders (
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
create table public.ts_outbound_messages (
  id uuid not null default gen_random_uuid(),
  user_id uuid,
  order_id uuid,
  channel text not null default 'whatsapp'::text,
  template text,
  phone text,
  body text,
  status text not null default 'simulado'::text,
  created_at timestamp with time zone not null default now(),
  provider_id text,
  error text,
  sent_at timestamp with time zone,
  attempts integer not null default 0,
  template_lang text default 'es'::text
);
create table public.ts_package_items (
  package_id uuid not null,
  order_item_id uuid not null
);
create table public.ts_packages (
  id uuid not null default gen_random_uuid(),
  order_id uuid not null,
  qr_code text not null,
  seq integer not null default 1,
  created_at timestamp with time zone not null default now(),
  total integer not null default 1,
  label text,
  base_code text
);
create table public.ts_payment_info (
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
create table public.ts_payments (
  id uuid not null default gen_random_uuid(),
  order_id uuid not null,
  provider text not null default 'simulado'::text,
  status ts_payment_status not null default 'pendiente'::ts_payment_status,
  amount numeric(10,2) not null,
  reference text,
  raw jsonb,
  created_at timestamp with time zone not null default now()
);
create table public.ts_phone_verifications (
  id uuid not null default gen_random_uuid(),
  user_id uuid not null,
  phone text not null,
  code text not null,
  expires_at timestamp with time zone not null,
  verified_at timestamp with time zone,
  attempts integer not null default 0,
  created_at timestamp with time zone not null default now()
);
create table public.ts_pickup_points (
  id uuid not null default gen_random_uuid(),
  name text not null,
  address text,
  active boolean not null default true,
  sort integer not null default 0,
  created_at timestamp with time zone not null default now()
);
create table public.ts_pos_customers (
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
create table public.ts_pos_docs (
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
create table public.ts_product_costs (
  product_id uuid not null,
  cost numeric(12,2),
  updated_at timestamp with time zone not null default now()
);
create table public.ts_products (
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
create table public.ts_profiles (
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
create table public.ts_promo_categories (
  promo_id uuid not null,
  category_id uuid not null
);
create table public.ts_promo_products (
  promo_id uuid not null,
  product_id uuid not null
);
create table public.ts_promo_redemptions (
  id uuid not null default gen_random_uuid(),
  promo_id uuid not null,
  order_id uuid not null,
  user_id uuid,
  amount numeric(10,2) not null,
  created_at timestamp with time zone not null default now()
);
create table public.ts_promos (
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
create table public.ts_purchase_items (
  id uuid not null default gen_random_uuid(),
  purchase_id uuid not null,
  product_id uuid,
  sku text not null,
  name text not null,
  qty integer not null,
  unit_cost numeric(10,2) not null,
  line_total numeric(12,2) not null
);
create table public.ts_purchases (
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
create table public.ts_push_subs (
  id uuid not null default gen_random_uuid(),
  user_id uuid not null,
  endpoint text not null,
  p256dh text not null,
  auth text not null,
  ua text,
  created_at timestamp with time zone not null default now(),
  last_ok timestamp with time zone,
  last_error text
);
create table public.ts_quote_items (
  id uuid not null default gen_random_uuid(),
  quote_id uuid not null,
  product_id uuid,
  sku text not null,
  name text not null,
  unit_price numeric(10,2) not null,
  qty integer not null,
  line_total numeric(10,2) not null
);
create table public.ts_quote_requests (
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
create table public.ts_quotes (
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
create table public.ts_referrals (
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
create table public.ts_refund_accounts (
  id uuid not null default gen_random_uuid(),
  incident_id uuid not null,
  order_id uuid not null,
  bank text not null,
  account_type text not null,
  account_number text not null,
  holder text not null,
  holder_dui text,
  amount numeric not null,
  captured_by uuid,
  created_at timestamp with time zone default now()
);
create table public.ts_replacements (
  id uuid not null default gen_random_uuid(),
  incident_id uuid,
  order_id uuid not null,
  order_item_id uuid,
  user_id uuid not null,
  product_id uuid,
  product_name text,
  qty integer not null default 1,
  status text not null default 'pendiente'::text,
  point_id uuid,
  slot_id uuid,
  scheduled_for timestamp with time zone,
  delivered_at timestamp with time zone,
  notes text,
  created_at timestamp with time zone not null default now(),
  updated_at timestamp with time zone not null default now(),
  qr_code text,
  courier_id uuid,
  loaded_at timestamp with time zone,
  signed_at timestamp with time zone,
  reason text not null default 'contingencia'::text,
  reschedules integer not null default 0,
  cancelled_at timestamp with time zone,
  cancel_reason text,
  issued_at timestamp with time zone
);
create table public.ts_requisition_docs (
  id uuid not null default gen_random_uuid(),
  requisition_id uuid not null,
  kind text not null,
  file_path text not null,
  file_name text,
  uploaded_by uuid,
  created_at timestamp with time zone not null default now()
);
create table public.ts_requisition_events (
  id uuid not null default gen_random_uuid(),
  requisition_id uuid not null,
  from_status ts_req_status,
  to_status ts_req_status,
  note text,
  user_id uuid,
  created_at timestamp with time zone not null default now()
);
create table public.ts_requisition_items (
  id uuid not null default gen_random_uuid(),
  requisition_id uuid not null,
  product_id uuid,
  description text not null,
  qty numeric(12,2) not null default 1,
  unit_price numeric(12,2) not null default 0,
  line_total numeric(12,2) not null default 0
);
create table public.ts_requisition_quotes (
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
create table public.ts_requisitions (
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
create table public.ts_secrets (
  key text not null,
  value text not null,
  updated_at timestamp with time zone not null default now(),
  updated_by uuid
);
create table public.ts_settings (
  key text not null,
  value jsonb not null,
  updated_at timestamp with time zone not null default now(),
  updated_by uuid
);
create table public.ts_shipment_events (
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
create table public.ts_shipments (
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
create table public.ts_shipping_zones (
  id uuid not null default gen_random_uuid(),
  name text not null,
  cost numeric(10,2) not null default 0,
  free_over numeric(10,2),
  active boolean not null default true
);
create table public.ts_social_stats (
  network text not null,
  followers integer,
  followers_at date,
  posts_count integer,
  api_status text not null default 'sin_conectar'::text,
  api_key_ref text,
  last_post_at date,
  notes text,
  updated_at timestamp with time zone not null default now()
);
create table public.ts_suppliers (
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
create table public.ts_wa_inbox (
  id uuid not null default gen_random_uuid(),
  phone text not null,
  name text,
  body text,
  kind text default 'text'::text,
  provider_id text,
  order_id uuid,
  read_at timestamp with time zone,
  raw jsonb,
  created_at timestamp with time zone not null default now()
);
alter table public.shop_admins add constraint shop_admins_pkey PRIMARY KEY (email);
alter table public.shop_categorias add constraint shop_categorias_pkey PRIMARY KEY (id);
alter table public.shop_categorias add constraint shop_categorias_slug_key UNIQUE (slug);
alter table public.shop_clientes add constraint shop_clientes_codigo_ref_key UNIQUE (codigo_ref);
alter table public.shop_clientes add constraint shop_clientes_id_fkey FOREIGN KEY (id) REFERENCES auth.users(id) ON DELETE CASCADE;
alter table public.shop_clientes add constraint shop_clientes_pkey PRIMARY KEY (id);
alter table public.shop_cupones add constraint shop_cupones_cliente_id_fkey FOREIGN KEY (cliente_id) REFERENCES shop_clientes(id) ON DELETE CASCADE;
alter table public.shop_cupones add constraint shop_cupones_codigo_key UNIQUE (codigo);
alter table public.shop_cupones add constraint shop_cupones_pkey PRIMARY KEY (id);
alter table public.shop_cupones add constraint shop_cupones_tipo_check CHECK ((tipo = ANY (ARRAY['porcentaje'::text, 'monto_fijo'::text])));
alter table public.shop_cupones add constraint shop_cupones_valor_check CHECK ((valor > (0)::numeric));
alter table public.shop_direcciones add constraint shop_direcciones_cliente_id_fkey FOREIGN KEY (cliente_id) REFERENCES shop_clientes(id) ON DELETE CASCADE;
alter table public.shop_direcciones add constraint shop_direcciones_pkey PRIMARY KEY (id);
alter table public.shop_pedido_items add constraint shop_pedido_items_cantidad_check CHECK ((cantidad > 0));
alter table public.shop_pedido_items add constraint shop_pedido_items_pedido_id_fkey FOREIGN KEY (pedido_id) REFERENCES shop_pedidos(id) ON DELETE CASCADE;
alter table public.shop_pedido_items add constraint shop_pedido_items_pkey PRIMARY KEY (id);
alter table public.shop_pedido_items add constraint shop_pedido_items_precio_unitario_check CHECK ((precio_unitario >= (0)::numeric));
alter table public.shop_pedido_items add constraint shop_pedido_items_producto_id_fkey FOREIGN KEY (producto_id) REFERENCES shop_productos(id) ON DELETE SET NULL;
alter table public.shop_pedidos add constraint shop_pedidos_cliente_id_fkey FOREIGN KEY (cliente_id) REFERENCES shop_clientes(id) ON DELETE SET NULL;
alter table public.shop_pedidos add constraint shop_pedidos_descuento_check CHECK ((descuento >= (0)::numeric));
alter table public.shop_pedidos add constraint shop_pedidos_envio_check CHECK ((envio >= (0)::numeric));
alter table public.shop_pedidos add constraint shop_pedidos_estado_check CHECK ((estado = ANY (ARRAY['pendiente'::text, 'pagado'::text, 'en_preparacion'::text, 'enviado'::text, 'entregado'::text, 'cancelado'::text, 'reembolsado'::text])));
alter table public.shop_pedidos add constraint shop_pedidos_estado_pago_check CHECK ((estado_pago = ANY (ARRAY['pendiente'::text, 'aprobado'::text, 'rechazado'::text, 'reembolsado'::text])));
alter table public.shop_pedidos add constraint shop_pedidos_idempotency_key_key UNIQUE (idempotency_key);
alter table public.shop_pedidos add constraint shop_pedidos_metodo_pago_check CHECK ((metodo_pago = ANY (ARRAY['tarjeta'::text, 'transferencia'::text, 'contraentrega'::text])));
alter table public.shop_pedidos add constraint shop_pedidos_numero_key UNIQUE (numero);
alter table public.shop_pedidos add constraint shop_pedidos_pkey PRIMARY KEY (id);
alter table public.shop_pedidos add constraint shop_pedidos_subtotal_check CHECK ((subtotal >= (0)::numeric));
alter table public.shop_pedidos add constraint shop_pedidos_tipo_entrega_check CHECK ((tipo_entrega = ANY (ARRAY['casa'::text, 'agencia'::text, 'retiro'::text])));
alter table public.shop_pedidos add constraint shop_pedidos_total_check CHECK ((total >= (0)::numeric));
alter table public.shop_productos add constraint shop_productos_categoria_id_fkey FOREIGN KEY (categoria_id) REFERENCES shop_categorias(id) ON DELETE RESTRICT;
alter table public.shop_productos add constraint shop_productos_check CHECK (((precio_antes IS NULL) OR (precio_antes >= precio)));
alter table public.shop_productos add constraint shop_productos_condicion_check CHECK ((condicion = ANY (ARRAY['Nuevo con etiqueta'::text, 'Nuevo sellado'::text, 'Como nuevo'::text, 'Usado - buen estado'::text, 'Usado - con detalles'::text])));
alter table public.shop_productos add constraint shop_productos_pkey PRIMARY KEY (id);
alter table public.shop_productos add constraint shop_productos_precio_check CHECK ((precio >= (0)::numeric));
alter table public.shop_productos add constraint shop_productos_sku_key UNIQUE (sku);
alter table public.shop_productos add constraint shop_productos_slug_key UNIQUE (slug);
alter table public.shop_productos add constraint shop_productos_stock_check CHECK ((stock >= 0));
alter table public.ts_addresses add constraint ts_addresses_pkey PRIMARY KEY (id);
alter table public.ts_addresses add constraint ts_addresses_user_id_fkey FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE CASCADE;
alter table public.ts_admin_alerts add constraint ts_admin_alerts_incident_id_fkey FOREIGN KEY (incident_id) REFERENCES ts_incidents(id) ON DELETE CASCADE;
alter table public.ts_admin_alerts add constraint ts_admin_alerts_order_id_fkey FOREIGN KEY (order_id) REFERENCES ts_orders(id) ON DELETE CASCADE;
alter table public.ts_admin_alerts add constraint ts_admin_alerts_pkey PRIMARY KEY (id);
alter table public.ts_admin_audit add constraint ts_admin_audit_pkey PRIMARY KEY (id);
alter table public.ts_backup_config add constraint ts_backup_config_frequency_hours_check CHECK (((frequency_hours >= 6) AND (frequency_hours <= 168)));
alter table public.ts_backup_config add constraint ts_backup_config_id_check CHECK ((id = 1));
alter table public.ts_backup_config add constraint ts_backup_config_pkey PRIMARY KEY (id);
alter table public.ts_backup_config add constraint ts_backup_config_retention_days_check CHECK (((retention_days >= 3) AND (retention_days <= 365)));
alter table public.ts_backup_runs add constraint ts_backup_runs_pkey PRIMARY KEY (id);
alter table public.ts_backup_runs add constraint ts_backup_runs_status_check CHECK ((status = ANY (ARRAY['corriendo'::text, 'ok'::text, 'error'::text])));
alter table public.ts_backup_runs add constraint ts_backup_runs_trigger_check CHECK ((trigger = ANY (ARRAY['manual'::text, 'programado'::text])));
alter table public.ts_bank_accounts add constraint ts_bank_accounts_pkey PRIMARY KEY (id);
alter table public.ts_c807_agencies add constraint ts_c807_agencies_pkey PRIMARY KEY (id);
alter table public.ts_c807_departments add constraint ts_c807_departments_pkey PRIMARY KEY (id);
alter table public.ts_c807_municipalities add constraint ts_c807_municipalities_department_id_fkey FOREIGN KEY (department_id) REFERENCES ts_c807_departments(id) ON DELETE CASCADE;
alter table public.ts_c807_municipalities add constraint ts_c807_municipalities_pkey PRIMARY KEY (id);
alter table public.ts_campaigns add constraint ts_campaigns_pkey PRIMARY KEY (id);
alter table public.ts_campaigns add constraint ts_campaigns_status_check CHECK ((status = ANY (ARRAY['planeada'::text, 'activa'::text, 'cerrada'::text])));
alter table public.ts_case_events add constraint ts_case_events_case_id_fkey FOREIGN KEY (case_id) REFERENCES ts_cases(id) ON DELETE CASCADE;
alter table public.ts_case_events add constraint ts_case_events_pkey PRIMARY KEY (id);
alter table public.ts_case_messages add constraint ts_case_messages_case_id_fkey FOREIGN KEY (case_id) REFERENCES ts_cases(id) ON DELETE CASCADE;
alter table public.ts_case_messages add constraint ts_case_messages_direction_check CHECK ((direction = ANY (ARRAY['cliente'::text, 'agente'::text, 'sistema'::text])));
alter table public.ts_case_messages add constraint ts_case_messages_pkey PRIMARY KEY (id);
alter table public.ts_cases add constraint ts_cases_category_check CHECK ((category = ANY (ARRAY['cuenta'::text, 'pago'::text, 'pedido'::text, 'entrega'::text, 'devolucion'::text, 'garantia'::text, 'factura'::text, 'otro'::text])));
alter table public.ts_cases add constraint ts_cases_channel_check CHECK ((channel = ANY (ARRAY['whatsapp'::text, 'telefono'::text, 'correo'::text, 'presencial'::text])));
alter table public.ts_cases add constraint ts_cases_code_key UNIQUE (code);
alter table public.ts_cases add constraint ts_cases_order_id_fkey FOREIGN KEY (order_id) REFERENCES ts_orders(id) ON DELETE SET NULL;
alter table public.ts_cases add constraint ts_cases_pkey PRIMARY KEY (id);
alter table public.ts_cases add constraint ts_cases_priority_check CHECK ((priority = ANY (ARRAY['baja'::text, 'normal'::text, 'alta'::text, 'urgente'::text])));
alter table public.ts_cases add constraint ts_cases_status_check CHECK ((status = ANY (ARRAY['nuevo'::text, 'en_proceso'::text, 'esperando_cliente'::text, 'escalado'::text, 'resuelto'::text, 'cerrado'::text])));
alter table public.ts_cash_movements add constraint ts_cash_movements_amount_check CHECK ((amount > (0)::numeric));
alter table public.ts_cash_movements add constraint ts_cash_movements_kind_check CHECK ((kind = ANY (ARRAY['ingreso'::text, 'egreso'::text, 'retiro'::text])));
alter table public.ts_cash_movements add constraint ts_cash_movements_pkey PRIMARY KEY (id);
alter table public.ts_cash_movements add constraint ts_cash_movements_session_id_fkey FOREIGN KEY (session_id) REFERENCES ts_cash_sessions(id) ON DELETE CASCADE;
alter table public.ts_cash_movements add constraint ts_cash_movements_user_id_fkey FOREIGN KEY (user_id) REFERENCES auth.users(id);
alter table public.ts_cash_sessions add constraint ts_cash_sessions_closed_by_fkey FOREIGN KEY (closed_by) REFERENCES auth.users(id);
alter table public.ts_cash_sessions add constraint ts_cash_sessions_code_key UNIQUE (code);
alter table public.ts_cash_sessions add constraint ts_cash_sessions_opened_by_fkey FOREIGN KEY (opened_by) REFERENCES auth.users(id);
alter table public.ts_cash_sessions add constraint ts_cash_sessions_opening_amount_check CHECK ((opening_amount >= (0)::numeric));
alter table public.ts_cash_sessions add constraint ts_cash_sessions_pkey PRIMARY KEY (id);
alter table public.ts_cash_sessions add constraint ts_cash_sessions_status_check CHECK ((status = ANY (ARRAY['abierta'::text, 'cerrada'::text])));
alter table public.ts_categories add constraint ts_categories_pkey PRIMARY KEY (id);
alter table public.ts_categories add constraint ts_categories_slug_key UNIQUE (slug);
alter table public.ts_chat_messages add constraint ts_chat_con_contenido CHECK (((deleted_at IS NOT NULL) OR (COALESCE(btrim(body), ''::text) <> ''::text) OR (attachment_path IS NOT NULL)));
alter table public.ts_chat_messages add constraint ts_chat_messages_author_id_fkey FOREIGN KEY (author_id) REFERENCES auth.users(id);
alter table public.ts_chat_messages add constraint ts_chat_messages_conversation_id_fkey FOREIGN KEY (conversation_id) REFERENCES ts_conversations(id) ON DELETE CASCADE;
alter table public.ts_chat_messages add constraint ts_chat_messages_pkey PRIMARY KEY (id);
alter table public.ts_chat_messages add constraint ts_chat_messages_reply_to_fkey FOREIGN KEY (reply_to) REFERENCES ts_chat_messages(id);
alter table public.ts_content add constraint ts_content_campaign_id_fkey FOREIGN KEY (campaign_id) REFERENCES ts_campaigns(id) ON DELETE SET NULL;
alter table public.ts_content add constraint ts_content_code_key UNIQUE (code);
alter table public.ts_content add constraint ts_content_created_by_fkey FOREIGN KEY (created_by) REFERENCES ts_profiles(id);
alter table public.ts_content add constraint ts_content_kind_check CHECK ((kind = ANY (ARRAY['producto'::text, 'promo'::text, 'educativo'::text, 'prueba'::text, 'detras'::text, 'aviso'::text])));
alter table public.ts_content add constraint ts_content_pkey PRIMARY KEY (id);
alter table public.ts_content add constraint ts_content_product_id_fkey FOREIGN KEY (product_id) REFERENCES ts_products(id) ON DELETE SET NULL;
alter table public.ts_content add constraint ts_content_template_check CHECK ((template = ANY (ARRAY['precio'::text, 'nuevo'::text, 'oferta'::text, 'solo_foto'::text, 'texto'::text])));
alter table public.ts_content_ideas add constraint ts_content_ideas_pkey PRIMARY KEY (id);
alter table public.ts_content_metrics add constraint ts_content_metrics_content_id_fkey FOREIGN KEY (content_id) REFERENCES ts_content(id) ON DELETE CASCADE;
alter table public.ts_content_metrics add constraint ts_content_metrics_content_id_network_measured_on_key UNIQUE (content_id, network, measured_on);
alter table public.ts_content_metrics add constraint ts_content_metrics_network_check CHECK ((network = ANY (ARRAY['instagram'::text, 'facebook'::text, 'tiktok'::text, 'whatsapp'::text])));
alter table public.ts_content_metrics add constraint ts_content_metrics_pkey PRIMARY KEY (id);
alter table public.ts_conversation_members add constraint ts_conversation_members_conversation_id_fkey FOREIGN KEY (conversation_id) REFERENCES ts_conversations(id) ON DELETE CASCADE;
alter table public.ts_conversation_members add constraint ts_conversation_members_pkey PRIMARY KEY (conversation_id, user_id);
alter table public.ts_conversation_members add constraint ts_conversation_members_user_id_fkey FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE CASCADE;
alter table public.ts_conversations add constraint ts_conversations_created_by_fkey FOREIGN KEY (created_by) REFERENCES auth.users(id);
alter table public.ts_conversations add constraint ts_conversations_order_id_fkey FOREIGN KEY (order_id) REFERENCES ts_orders(id) ON DELETE CASCADE;
alter table public.ts_conversations add constraint ts_conversations_pkey PRIMARY KEY (id);
alter table public.ts_custody add constraint ts_custody_order_id_fkey FOREIGN KEY (order_id) REFERENCES ts_orders(id) ON DELETE CASCADE;
alter table public.ts_custody add constraint ts_custody_pkey PRIMARY KEY (id);
alter table public.ts_custody_lines add constraint ts_custody_lines_custody_id_fkey FOREIGN KEY (custody_id) REFERENCES ts_custody(id) ON DELETE CASCADE;
alter table public.ts_custody_lines add constraint ts_custody_lines_order_item_id_fkey FOREIGN KEY (order_item_id) REFERENCES ts_order_items(id) ON DELETE CASCADE;
alter table public.ts_custody_lines add constraint ts_custody_lines_pkey PRIMARY KEY (id);
alter table public.ts_customer_notes add constraint ts_customer_notes_created_by_fkey FOREIGN KEY (created_by) REFERENCES auth.users(id) ON DELETE SET NULL;
alter table public.ts_customer_notes add constraint ts_customer_notes_pkey PRIMARY KEY (id);
alter table public.ts_customer_notes add constraint ts_customer_notes_user_id_fkey FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE CASCADE;
alter table public.ts_damaged_stock add constraint ts_damaged_stock_code_key UNIQUE (code);
alter table public.ts_damaged_stock add constraint ts_damaged_stock_incident_id_fkey FOREIGN KEY (incident_id) REFERENCES ts_incidents(id) ON DELETE SET NULL;
alter table public.ts_damaged_stock add constraint ts_damaged_stock_pkey PRIMARY KEY (id);
alter table public.ts_damaged_stock add constraint ts_damaged_stock_product_id_fkey FOREIGN KEY (product_id) REFERENCES ts_products(id) ON DELETE SET NULL;
alter table public.ts_delivery_proofs add constraint ts_delivery_proofs_pkey PRIMARY KEY (id);
alter table public.ts_delivery_scans add constraint ts_delivery_scans_item_id_fkey FOREIGN KEY (item_id) REFERENCES ts_order_items(id) ON DELETE SET NULL;
alter table public.ts_delivery_scans add constraint ts_delivery_scans_order_id_fkey FOREIGN KEY (order_id) REFERENCES ts_orders(id) ON DELETE CASCADE;
alter table public.ts_delivery_scans add constraint ts_delivery_scans_package_id_fkey FOREIGN KEY (package_id) REFERENCES ts_packages(id) ON DELETE CASCADE;
alter table public.ts_delivery_scans add constraint ts_delivery_scans_pkey PRIMARY KEY (id);
alter table public.ts_delivery_scans add constraint ts_delivery_scans_scanned_by_fkey FOREIGN KEY (scanned_by) REFERENCES auth.users(id) ON DELETE SET NULL;
alter table public.ts_delivery_slots add constraint ts_delivery_slots_booked_check CHECK ((booked >= 0));
alter table public.ts_delivery_slots add constraint ts_delivery_slots_capacity_check CHECK ((capacity > 0));
alter table public.ts_delivery_slots add constraint ts_delivery_slots_pkey PRIMARY KEY (id);
alter table public.ts_delivery_slots add constraint ts_delivery_slots_point_id_fkey FOREIGN KEY (point_id) REFERENCES ts_pickup_points(id) ON DELETE CASCADE;
alter table public.ts_delivery_slots add constraint ts_delivery_slots_point_id_slot_date_start_time_key UNIQUE (point_id, slot_date, start_time);
alter table public.ts_departments add constraint ts_departments_name_key UNIQUE (name);
alter table public.ts_departments add constraint ts_departments_pkey PRIMARY KEY (id);
alter table public.ts_doc_series add constraint ts_doc_series_doc_type_yr_key UNIQUE (doc_type, yr);
alter table public.ts_doc_series add constraint ts_doc_series_pkey PRIMARY KEY (id);
alter table public.ts_documents add constraint ts_documents_folio_key UNIQUE (folio);
alter table public.ts_documents add constraint ts_documents_kind_check CHECK ((kind = ANY (ARRAY['ticket'::text, 'ccf'::text])));
alter table public.ts_documents add constraint ts_documents_order_id_fkey FOREIGN KEY (order_id) REFERENCES ts_orders(id) ON DELETE CASCADE;
alter table public.ts_documents add constraint ts_documents_pkey PRIMARY KEY (id);
alter table public.ts_dte_log add constraint ts_dte_log_doc_id_fkey FOREIGN KEY (doc_id) REFERENCES ts_pos_docs(id) ON DELETE CASCADE;
alter table public.ts_dte_log add constraint ts_dte_log_pkey PRIMARY KEY (id);
alter table public.ts_fiscal_config add constraint ts_fiscal_config_dte_environment_check CHECK ((dte_environment = ANY (ARRAY['pruebas'::text, 'produccion'::text])));
alter table public.ts_fiscal_config add constraint ts_fiscal_config_id_check CHECK ((id = 1));
alter table public.ts_fiscal_config add constraint ts_fiscal_config_pkey PRIMARY KEY (id);
alter table public.ts_help_articles add constraint ts_help_articles_moment_check CHECK ((moment = ANY (ARRAY['antes'::text, 'cuenta'::text, 'compra'::text, 'entrega'::text, 'despues'::text])));
alter table public.ts_help_articles add constraint ts_help_articles_pkey PRIMARY KEY (id);
alter table public.ts_help_articles add constraint ts_help_articles_slug_key UNIQUE (slug);
alter table public.ts_incident_docs add constraint ts_incident_docs_incident_id_fkey FOREIGN KEY (incident_id) REFERENCES ts_incidents(id) ON DELETE CASCADE;
alter table public.ts_incident_docs add constraint ts_incident_docs_kind_check CHECK ((kind = ANY (ARRAY['foto'::text, 'acta'::text, 'comprobante'::text, 'otro'::text])));
alter table public.ts_incident_docs add constraint ts_incident_docs_pkey PRIMARY KEY (id);
alter table public.ts_incident_docs add constraint ts_incident_docs_uploaded_by_fkey FOREIGN KEY (uploaded_by) REFERENCES ts_profiles(id);
alter table public.ts_incident_events add constraint ts_incident_events_incident_id_fkey FOREIGN KEY (incident_id) REFERENCES ts_incidents(id) ON DELETE CASCADE;
alter table public.ts_incident_events add constraint ts_incident_events_pkey PRIMARY KEY (id);
alter table public.ts_incident_events add constraint ts_incident_events_user_id_fkey FOREIGN KEY (user_id) REFERENCES ts_profiles(id);
alter table public.ts_incident_items add constraint ts_incident_items_incident_id_fkey FOREIGN KEY (incident_id) REFERENCES ts_incidents(id) ON DELETE CASCADE;
alter table public.ts_incident_items add constraint ts_incident_items_incident_id_order_item_id_key UNIQUE (incident_id, order_item_id);
alter table public.ts_incident_items add constraint ts_incident_items_order_item_id_fkey FOREIGN KEY (order_item_id) REFERENCES ts_order_items(id) ON DELETE CASCADE;
alter table public.ts_incident_items add constraint ts_incident_items_pkey PRIMARY KEY (id);
alter table public.ts_incident_messages add constraint ts_incident_messages_body_check CHECK ((length(TRIM(BOTH FROM body)) > 0));
alter table public.ts_incident_messages add constraint ts_incident_messages_incident_id_fkey FOREIGN KEY (incident_id) REFERENCES ts_incidents(id) ON DELETE CASCADE;
alter table public.ts_incident_messages add constraint ts_incident_messages_pkey PRIMARY KEY (id);
alter table public.ts_incident_messages add constraint ts_incident_messages_sender_role_check CHECK ((sender_role = ANY (ARRAY['cliente'::text, 'equipo'::text])));
alter table public.ts_incident_offers add constraint ts_incident_offers_incident_id_fkey FOREIGN KEY (incident_id) REFERENCES ts_incidents(id) ON DELETE CASCADE;
alter table public.ts_incident_offers add constraint ts_incident_offers_pkey PRIMARY KEY (id);
alter table public.ts_incident_offers add constraint ts_incident_offers_token_key UNIQUE (token);
alter table public.ts_incidents add constraint ts_incidents_area_check CHECK (((area_responsable IS NULL) OR (area_responsable = ANY (ARRAY['compras'::text, 'bodega'::text, 'transporte'::text, 'cliente'::text]))));
alter table public.ts_incidents add constraint ts_incidents_authorized_by_fkey FOREIGN KEY (authorized_by) REFERENCES ts_profiles(id);
alter table public.ts_incidents add constraint ts_incidents_code_key UNIQUE (code);
alter table public.ts_incidents add constraint ts_incidents_compensation_mode_check CHECK ((compensation_mode = ANY (ARRAY['efectivo'::text, 'transferencia'::text, 'cupon'::text])));
alter table public.ts_incidents add constraint ts_incidents_custody_id_fkey FOREIGN KEY (custody_id) REFERENCES ts_custody(id) ON DELETE SET NULL;
alter table public.ts_incidents add constraint ts_incidents_order_id_fkey FOREIGN KEY (order_id) REFERENCES ts_orders(id) ON DELETE CASCADE;
alter table public.ts_incidents add constraint ts_incidents_order_item_id_fkey FOREIGN KEY (order_item_id) REFERENCES ts_order_items(id) ON DELETE SET NULL;
alter table public.ts_incidents add constraint ts_incidents_pkey PRIMARY KEY (id);
alter table public.ts_incidents add constraint ts_incidents_product_id_fkey FOREIGN KEY (product_id) REFERENCES ts_products(id) ON DELETE SET NULL;
alter table public.ts_incidents add constraint ts_incidents_qty_check CHECK ((qty > 0));
alter table public.ts_incidents add constraint ts_incidents_reported_by_fkey FOREIGN KEY (reported_by) REFERENCES ts_profiles(id);
alter table public.ts_incidents add constraint ts_incidents_resolved_by_fkey FOREIGN KEY (resolved_by) REFERENCES ts_profiles(id);
alter table public.ts_inventory_movements add constraint ts_inventory_movements_order_id_fkey FOREIGN KEY (order_id) REFERENCES ts_orders(id) ON DELETE SET NULL;
alter table public.ts_inventory_movements add constraint ts_inventory_movements_pkey PRIMARY KEY (id);
alter table public.ts_inventory_movements add constraint ts_inventory_movements_product_id_fkey FOREIGN KEY (product_id) REFERENCES ts_products(id) ON DELETE CASCADE;
alter table public.ts_inventory_movements add constraint ts_inventory_movements_user_id_fkey FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE SET NULL;
alter table public.ts_messages add constraint ts_messages_dedupe_key_key UNIQUE (dedupe_key);
alter table public.ts_messages add constraint ts_messages_order_id_fkey FOREIGN KEY (order_id) REFERENCES ts_orders(id) ON DELETE CASCADE;
alter table public.ts_messages add constraint ts_messages_pkey PRIMARY KEY (id);
alter table public.ts_messages add constraint ts_messages_user_id_fkey FOREIGN KEY (user_id) REFERENCES ts_profiles(id) ON DELETE CASCADE;
alter table public.ts_notifications add constraint ts_notifications_order_id_fkey FOREIGN KEY (order_id) REFERENCES ts_orders(id) ON DELETE CASCADE;
alter table public.ts_notifications add constraint ts_notifications_pkey PRIMARY KEY (id);
alter table public.ts_notifications add constraint ts_notifications_status_check CHECK ((status = ANY (ARRAY['simulado'::text, 'enviado'::text, 'fallido'::text])));
alter table public.ts_order_events add constraint ts_order_events_order_id_fkey FOREIGN KEY (order_id) REFERENCES ts_orders(id) ON DELETE CASCADE;
alter table public.ts_order_events add constraint ts_order_events_pkey PRIMARY KEY (id);
alter table public.ts_order_events add constraint ts_order_events_user_id_fkey FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE SET NULL;
alter table public.ts_order_items add constraint ts_order_items_line_total_check CHECK ((line_total >= (0)::numeric));
alter table public.ts_order_items add constraint ts_order_items_order_id_fkey FOREIGN KEY (order_id) REFERENCES ts_orders(id) ON DELETE CASCADE;
alter table public.ts_order_items add constraint ts_order_items_pkey PRIMARY KEY (id);
alter table public.ts_order_items add constraint ts_order_items_product_id_fkey FOREIGN KEY (product_id) REFERENCES ts_products(id) ON DELETE SET NULL;
alter table public.ts_order_items add constraint ts_order_items_qty_check CHECK ((qty > 0));
alter table public.ts_order_items add constraint ts_order_items_unit_price_check CHECK ((unit_price >= (0)::numeric));
alter table public.ts_orders add constraint ts_orders_cash_session_id_fkey FOREIGN KEY (cash_session_id) REFERENCES ts_cash_sessions(id) ON DELETE SET NULL;
alter table public.ts_orders add constraint ts_orders_code_key UNIQUE (code);
alter table public.ts_orders add constraint ts_orders_courier_id_fkey FOREIGN KEY (courier_id) REFERENCES auth.users(id) ON DELETE SET NULL;
alter table public.ts_orders add constraint ts_orders_created_by_fkey FOREIGN KEY (created_by) REFERENCES auth.users(id);
alter table public.ts_orders add constraint ts_orders_delivery_method_chk CHECK ((delivery_method = ANY (ARRAY['retiro'::text, 'propio'::text, 'c807'::text])));
alter table public.ts_orders add constraint ts_orders_pay_method CHECK ((payment_method = ANY (ARRAY['efectivo'::text, 'transferencia'::text, 'tarjeta'::text, 'wompi'::text])));
alter table public.ts_orders add constraint ts_orders_pickup_point_id_fkey FOREIGN KEY (pickup_point_id) REFERENCES ts_pickup_points(id) ON DELETE SET NULL;
alter table public.ts_orders add constraint ts_orders_pkey PRIMARY KEY (id);
alter table public.ts_orders add constraint ts_orders_promo_id_fkey FOREIGN KEY (promo_id) REFERENCES ts_promos(id) ON DELETE SET NULL;
alter table public.ts_orders add constraint ts_orders_shipping_cost_check CHECK ((shipping_cost >= (0)::numeric));
alter table public.ts_orders add constraint ts_orders_slot_id_fkey FOREIGN KEY (slot_id) REFERENCES ts_delivery_slots(id) ON DELETE SET NULL;
alter table public.ts_orders add constraint ts_orders_subtotal_check CHECK ((subtotal >= (0)::numeric));
alter table public.ts_orders add constraint ts_orders_total_check CHECK ((total >= (0)::numeric));
alter table public.ts_orders add constraint ts_orders_user_id_fkey FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE SET NULL;
alter table public.ts_orders add constraint ts_orders_zone_id_fkey FOREIGN KEY (zone_id) REFERENCES ts_shipping_zones(id) ON DELETE SET NULL;
alter table public.ts_outbound_messages add constraint ts_outbound_messages_order_id_fkey FOREIGN KEY (order_id) REFERENCES ts_orders(id) ON DELETE CASCADE;
alter table public.ts_outbound_messages add constraint ts_outbound_messages_pkey PRIMARY KEY (id);
alter table public.ts_outbound_messages add constraint ts_outbound_messages_status_check CHECK ((status = ANY (ARRAY['sin_configurar'::text, 'pendiente'::text, 'enviado'::text, 'entregado'::text, 'leido'::text, 'error'::text, 'simulado'::text])));
alter table public.ts_outbound_messages add constraint ts_outbound_messages_user_id_fkey FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE SET NULL;
alter table public.ts_package_items add constraint ts_package_items_order_item_id_fkey FOREIGN KEY (order_item_id) REFERENCES ts_order_items(id) ON DELETE CASCADE;
alter table public.ts_package_items add constraint ts_package_items_package_id_fkey FOREIGN KEY (package_id) REFERENCES ts_packages(id) ON DELETE CASCADE;
alter table public.ts_package_items add constraint ts_package_items_pkey PRIMARY KEY (package_id, order_item_id);
alter table public.ts_packages add constraint ts_packages_order_id_fkey FOREIGN KEY (order_id) REFERENCES ts_orders(id) ON DELETE CASCADE;
alter table public.ts_packages add constraint ts_packages_pkey PRIMARY KEY (id);
alter table public.ts_payment_info add constraint solo_una_fila CHECK ((id = 1));
alter table public.ts_payment_info add constraint ts_payment_info_pkey PRIMARY KEY (id);
alter table public.ts_payments add constraint ts_payments_amount_check CHECK ((amount >= (0)::numeric));
alter table public.ts_payments add constraint ts_payments_order_id_fkey FOREIGN KEY (order_id) REFERENCES ts_orders(id) ON DELETE CASCADE;
alter table public.ts_payments add constraint ts_payments_pkey PRIMARY KEY (id);
alter table public.ts_phone_verifications add constraint ts_phone_verifications_pkey PRIMARY KEY (id);
alter table public.ts_phone_verifications add constraint ts_phone_verifications_user_id_fkey FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE CASCADE;
alter table public.ts_pickup_points add constraint ts_pickup_points_pkey PRIMARY KEY (id);
alter table public.ts_pos_customers add constraint ts_pos_customers_created_by_fkey FOREIGN KEY (created_by) REFERENCES ts_profiles(id);
alter table public.ts_pos_customers add constraint ts_pos_customers_pkey PRIMARY KEY (id);
alter table public.ts_pos_docs add constraint ts_pos_docs_created_by_fkey FOREIGN KEY (created_by) REFERENCES ts_profiles(id);
alter table public.ts_pos_docs add constraint ts_pos_docs_dte_status_check CHECK ((dte_status = ANY (ARRAY['no_aplica'::text, 'pendiente'::text, 'firmado'::text, 'transmitido'::text, 'rechazado'::text, 'contingencia'::text])));
alter table public.ts_pos_docs add constraint ts_pos_docs_order_id_fkey FOREIGN KEY (order_id) REFERENCES ts_orders(id) ON DELETE SET NULL;
alter table public.ts_pos_docs add constraint ts_pos_docs_original_doc_id_fkey FOREIGN KEY (original_doc_id) REFERENCES ts_pos_docs(id);
alter table public.ts_pos_docs add constraint ts_pos_docs_pkey PRIMARY KEY (id);
alter table public.ts_pos_docs add constraint ts_pos_docs_pos_customer_id_fkey FOREIGN KEY (pos_customer_id) REFERENCES ts_pos_customers(id) ON DELETE SET NULL;
alter table public.ts_pos_docs add constraint ts_pos_docs_series_number_key UNIQUE (series, number);
alter table public.ts_product_costs add constraint ts_product_costs_pkey PRIMARY KEY (product_id);
alter table public.ts_product_costs add constraint ts_product_costs_product_id_fkey FOREIGN KEY (product_id) REFERENCES ts_products(id) ON DELETE CASCADE;
alter table public.ts_products add constraint ts_products_category_id_fkey FOREIGN KEY (category_id) REFERENCES ts_categories(id) ON DELETE SET NULL;
alter table public.ts_products add constraint ts_products_low_stock_check CHECK ((low_stock >= 0));
alter table public.ts_products add constraint ts_products_pkey PRIMARY KEY (id);
alter table public.ts_products add constraint ts_products_price_check CHECK ((price >= (0)::numeric));
alter table public.ts_products add constraint ts_products_product_kind_check CHECK ((product_kind = ANY (ARRAY['unico'::text, 'ciclico'::text])));
alter table public.ts_products add constraint ts_products_sku_key UNIQUE (sku);
alter table public.ts_products add constraint ts_products_stock_check CHECK ((stock >= 0));
alter table public.ts_profiles add constraint ts_profiles_id_fkey FOREIGN KEY (id) REFERENCES auth.users(id) ON DELETE CASCADE;
alter table public.ts_profiles add constraint ts_profiles_pkey PRIMARY KEY (id);
alter table public.ts_profiles add constraint ts_profiles_referral_code_key UNIQUE (referral_code);
alter table public.ts_promo_categories add constraint ts_promo_categories_category_id_fkey FOREIGN KEY (category_id) REFERENCES ts_categories(id) ON DELETE CASCADE;
alter table public.ts_promo_categories add constraint ts_promo_categories_pkey PRIMARY KEY (promo_id, category_id);
alter table public.ts_promo_categories add constraint ts_promo_categories_promo_id_fkey FOREIGN KEY (promo_id) REFERENCES ts_promos(id) ON DELETE CASCADE;
alter table public.ts_promo_products add constraint ts_promo_products_pkey PRIMARY KEY (promo_id, product_id);
alter table public.ts_promo_products add constraint ts_promo_products_product_id_fkey FOREIGN KEY (product_id) REFERENCES ts_products(id) ON DELETE CASCADE;
alter table public.ts_promo_products add constraint ts_promo_products_promo_id_fkey FOREIGN KEY (promo_id) REFERENCES ts_promos(id) ON DELETE CASCADE;
alter table public.ts_promo_redemptions add constraint ts_promo_redemptions_order_id_fkey FOREIGN KEY (order_id) REFERENCES ts_orders(id) ON DELETE CASCADE;
alter table public.ts_promo_redemptions add constraint ts_promo_redemptions_pkey PRIMARY KEY (id);
alter table public.ts_promo_redemptions add constraint ts_promo_redemptions_promo_id_fkey FOREIGN KEY (promo_id) REFERENCES ts_promos(id) ON DELETE CASCADE;
alter table public.ts_promo_redemptions add constraint ts_promo_redemptions_user_id_fkey FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE SET NULL;
alter table public.ts_promos add constraint ts_promos_code_key UNIQUE (code);
alter table public.ts_promos add constraint ts_promos_discount_type_check CHECK ((discount_type = ANY (ARRAY['percent'::text, 'fixed'::text])));
alter table public.ts_promos add constraint ts_promos_discount_value_check CHECK ((discount_value > (0)::numeric));
alter table public.ts_promos add constraint ts_promos_kind_check CHECK ((kind = ANY (ARRAY['cupon'::text, 'bienvenida'::text, 'auto'::text])));
alter table public.ts_promos add constraint ts_promos_owner_id_fkey FOREIGN KEY (owner_id) REFERENCES auth.users(id) ON DELETE CASCADE;
alter table public.ts_promos add constraint ts_promos_pkey PRIMARY KEY (id);
alter table public.ts_promos add constraint ts_promos_scope_check CHECK ((scope = ANY (ARRAY['all'::text, 'products'::text, 'categories'::text])));
alter table public.ts_purchase_items add constraint ts_purchase_items_line_total_check CHECK ((line_total >= (0)::numeric));
alter table public.ts_purchase_items add constraint ts_purchase_items_pkey PRIMARY KEY (id);
alter table public.ts_purchase_items add constraint ts_purchase_items_product_id_fkey FOREIGN KEY (product_id) REFERENCES ts_products(id) ON DELETE SET NULL;
alter table public.ts_purchase_items add constraint ts_purchase_items_purchase_id_fkey FOREIGN KEY (purchase_id) REFERENCES ts_purchases(id) ON DELETE CASCADE;
alter table public.ts_purchase_items add constraint ts_purchase_items_qty_check CHECK ((qty > 0));
alter table public.ts_purchase_items add constraint ts_purchase_items_unit_cost_check CHECK ((unit_cost >= (0)::numeric));
alter table public.ts_purchases add constraint ts_purchases_code_key UNIQUE (code);
alter table public.ts_purchases add constraint ts_purchases_created_by_fkey FOREIGN KEY (created_by) REFERENCES auth.users(id) ON DELETE SET NULL;
alter table public.ts_purchases add constraint ts_purchases_pkey PRIMARY KEY (id);
alter table public.ts_purchases add constraint ts_purchases_status_check CHECK ((status = ANY (ARRAY['pendiente'::text, 'recibida'::text, 'cancelada'::text])));
alter table public.ts_purchases add constraint ts_purchases_supplier_id_fkey FOREIGN KEY (supplier_id) REFERENCES ts_suppliers(id) ON DELETE SET NULL;
alter table public.ts_purchases add constraint ts_purchases_total_check CHECK ((total >= (0)::numeric));
alter table public.ts_push_subs add constraint ts_push_subs_endpoint_key UNIQUE (endpoint);
alter table public.ts_push_subs add constraint ts_push_subs_pkey PRIMARY KEY (id);
alter table public.ts_push_subs add constraint ts_push_subs_user_id_fkey FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE CASCADE;
alter table public.ts_quote_items add constraint ts_quote_items_pkey PRIMARY KEY (id);
alter table public.ts_quote_items add constraint ts_quote_items_product_id_fkey FOREIGN KEY (product_id) REFERENCES ts_products(id) ON DELETE SET NULL;
alter table public.ts_quote_items add constraint ts_quote_items_qty_check CHECK ((qty > 0));
alter table public.ts_quote_items add constraint ts_quote_items_quote_id_fkey FOREIGN KEY (quote_id) REFERENCES ts_quotes(id) ON DELETE CASCADE;
alter table public.ts_quote_items add constraint ts_quote_items_unit_price_check CHECK ((unit_price >= (0)::numeric));
alter table public.ts_quote_requests add constraint ts_quote_requests_code_key UNIQUE (code);
alter table public.ts_quote_requests add constraint ts_quote_requests_pkey PRIMARY KEY (id);
alter table public.ts_quote_requests add constraint ts_quote_requests_requisition_id_fkey FOREIGN KEY (requisition_id) REFERENCES ts_requisitions(id) ON DELETE CASCADE;
alter table public.ts_quote_requests add constraint ts_quote_requests_supplier_id_fkey FOREIGN KEY (supplier_id) REFERENCES ts_suppliers(id);
alter table public.ts_quote_requests add constraint ts_rfq_cc_fmt CHECK (((cc_email IS NULL) OR (cc_email ~* '^[^@[:space:]]+@[^@[:space:]]+\.[^@[:space:]]+$'::text)));
alter table public.ts_quote_requests add constraint ts_rfq_to_fmt CHECK ((to_email ~* '^[^@[:space:]]+@[^@[:space:]]+\.[^@[:space:]]+$'::text));
alter table public.ts_quotes add constraint ts_quotes_code_key UNIQUE (code);
alter table public.ts_quotes add constraint ts_quotes_converted_order_id_fkey FOREIGN KEY (converted_order_id) REFERENCES ts_orders(id) ON DELETE SET NULL;
alter table public.ts_quotes add constraint ts_quotes_created_by_fkey FOREIGN KEY (created_by) REFERENCES auth.users(id) ON DELETE SET NULL;
alter table public.ts_quotes add constraint ts_quotes_discount_check CHECK (((discount >= (0)::numeric) AND (discount <= (100)::numeric)));
alter table public.ts_quotes add constraint ts_quotes_pkey PRIMARY KEY (id);
alter table public.ts_referrals add constraint ts_referrals_pkey PRIMARY KEY (id);
alter table public.ts_referrals add constraint ts_referrals_referred_id_fkey FOREIGN KEY (referred_id) REFERENCES ts_profiles(id) ON DELETE CASCADE;
alter table public.ts_referrals add constraint ts_referrals_referred_id_key UNIQUE (referred_id);
alter table public.ts_referrals add constraint ts_referrals_referrer_id_fkey FOREIGN KEY (referrer_id) REFERENCES ts_profiles(id) ON DELETE CASCADE;
alter table public.ts_referrals add constraint ts_referrals_status_check CHECK ((status = ANY (ARRAY['pendiente'::text, 'completado'::text, 'anulado'::text])));
alter table public.ts_refund_accounts add constraint ts_refund_accounts_incident_id_fkey FOREIGN KEY (incident_id) REFERENCES ts_incidents(id) ON DELETE CASCADE;
alter table public.ts_refund_accounts add constraint ts_refund_accounts_order_id_fkey FOREIGN KEY (order_id) REFERENCES ts_orders(id) ON DELETE CASCADE;
alter table public.ts_refund_accounts add constraint ts_refund_accounts_pkey PRIMARY KEY (id);
alter table public.ts_replacements add constraint ts_replacements_incident_id_fkey FOREIGN KEY (incident_id) REFERENCES ts_incidents(id) ON DELETE SET NULL;
alter table public.ts_replacements add constraint ts_replacements_order_id_fkey FOREIGN KEY (order_id) REFERENCES ts_orders(id) ON DELETE CASCADE;
alter table public.ts_replacements add constraint ts_replacements_pkey PRIMARY KEY (id);
alter table public.ts_replacements add constraint ts_replacements_point_id_fkey FOREIGN KEY (point_id) REFERENCES ts_pickup_points(id);
alter table public.ts_replacements add constraint ts_replacements_reason_chk CHECK ((reason = ANY (ARRAY['contingencia'::text, 'noshow'::text, 'cliente'::text])));
alter table public.ts_replacements add constraint ts_replacements_slot_id_fkey FOREIGN KEY (slot_id) REFERENCES ts_delivery_slots(id);
alter table public.ts_replacements add constraint ts_replacements_status_chk CHECK ((status = ANY (ARRAY['pendiente'::text, 'agendado'::text, 'en_preparacion'::text, 'entregado'::text, 'cancelado'::text])));
alter table public.ts_requisition_docs add constraint ts_requisition_docs_kind_check CHECK ((kind = ANY (ARRAY['cotizacion'::text, 'factura'::text, 'remision'::text, 'entrega'::text, 'comprobante'::text, 'otro'::text])));
alter table public.ts_requisition_docs add constraint ts_requisition_docs_pkey PRIMARY KEY (id);
alter table public.ts_requisition_docs add constraint ts_requisition_docs_requisition_id_fkey FOREIGN KEY (requisition_id) REFERENCES ts_requisitions(id) ON DELETE CASCADE;
alter table public.ts_requisition_docs add constraint ts_requisition_docs_uploaded_by_fkey FOREIGN KEY (uploaded_by) REFERENCES ts_profiles(id);
alter table public.ts_requisition_events add constraint ts_requisition_events_pkey PRIMARY KEY (id);
alter table public.ts_requisition_events add constraint ts_requisition_events_requisition_id_fkey FOREIGN KEY (requisition_id) REFERENCES ts_requisitions(id) ON DELETE CASCADE;
alter table public.ts_requisition_events add constraint ts_requisition_events_user_id_fkey FOREIGN KEY (user_id) REFERENCES ts_profiles(id);
alter table public.ts_requisition_items add constraint ts_requisition_items_pkey PRIMARY KEY (id);
alter table public.ts_requisition_items add constraint ts_requisition_items_product_id_fkey FOREIGN KEY (product_id) REFERENCES ts_products(id) ON DELETE SET NULL;
alter table public.ts_requisition_items add constraint ts_requisition_items_qty_check CHECK ((qty > (0)::numeric));
alter table public.ts_requisition_items add constraint ts_requisition_items_requisition_id_fkey FOREIGN KEY (requisition_id) REFERENCES ts_requisitions(id) ON DELETE CASCADE;
alter table public.ts_requisition_quotes add constraint ts_requisition_quotes_pkey PRIMARY KEY (id);
alter table public.ts_requisition_quotes add constraint ts_requisition_quotes_requisition_id_fkey FOREIGN KEY (requisition_id) REFERENCES ts_requisitions(id) ON DELETE CASCADE;
alter table public.ts_requisition_quotes add constraint ts_requisition_quotes_supplier_id_fkey FOREIGN KEY (supplier_id) REFERENCES ts_suppliers(id) ON DELETE SET NULL;
alter table public.ts_requisitions add constraint ts_requisitions_approved_by_fkey FOREIGN KEY (approved_by) REFERENCES ts_profiles(id);
alter table public.ts_requisitions add constraint ts_requisitions_code_key UNIQUE (code);
alter table public.ts_requisitions add constraint ts_requisitions_department_id_fkey FOREIGN KEY (department_id) REFERENCES ts_departments(id) ON DELETE SET NULL;
alter table public.ts_requisitions add constraint ts_requisitions_kind_check CHECK ((kind = ANY (ARRAY['producto'::text, 'servicio'::text])));
alter table public.ts_requisitions add constraint ts_requisitions_pkey PRIMARY KEY (id);
alter table public.ts_requisitions add constraint ts_requisitions_purchase_id_fkey FOREIGN KEY (purchase_id) REFERENCES ts_purchases(id) ON DELETE SET NULL;
alter table public.ts_requisitions add constraint ts_requisitions_received_by_fkey FOREIGN KEY (received_by) REFERENCES ts_profiles(id);
alter table public.ts_requisitions add constraint ts_requisitions_requested_by_fkey FOREIGN KEY (requested_by) REFERENCES ts_profiles(id);
alter table public.ts_requisitions add constraint ts_requisitions_supplier_id_fkey FOREIGN KEY (supplier_id) REFERENCES ts_suppliers(id) ON DELETE SET NULL;
alter table public.ts_secrets add constraint ts_secrets_pkey PRIMARY KEY (key);
alter table public.ts_secrets add constraint ts_secrets_updated_by_fkey FOREIGN KEY (updated_by) REFERENCES auth.users(id) ON DELETE SET NULL;
alter table public.ts_settings add constraint ts_settings_pkey PRIMARY KEY (key);
alter table public.ts_settings add constraint ts_settings_updated_by_fkey FOREIGN KEY (updated_by) REFERENCES auth.users(id) ON DELETE SET NULL;
alter table public.ts_shipment_events add constraint ts_shipment_events_pkey PRIMARY KEY (id);
alter table public.ts_shipment_events add constraint ts_shipment_events_shipment_id_fkey FOREIGN KEY (shipment_id) REFERENCES ts_shipments(id) ON DELETE CASCADE;
alter table public.ts_shipment_events add constraint ts_shipment_events_source_check CHECK ((source = ANY (ARRAY['webhook'::text, 'sync'::text, 'poll'::text, 'manual'::text])));
alter table public.ts_shipments add constraint ts_shipments_carrier_check CHECK ((carrier = ANY (ARRAY['propio'::text, 'c807'::text])));
alter table public.ts_shipments add constraint ts_shipments_order_id_fkey FOREIGN KEY (order_id) REFERENCES ts_orders(id) ON DELETE CASCADE;
alter table public.ts_shipments add constraint ts_shipments_pkey PRIMARY KEY (id);
alter table public.ts_shipping_zones add constraint ts_shipping_zones_cost_check CHECK ((cost >= (0)::numeric));
alter table public.ts_shipping_zones add constraint ts_shipping_zones_free_over_check CHECK ((free_over >= (0)::numeric));
alter table public.ts_shipping_zones add constraint ts_shipping_zones_pkey PRIMARY KEY (id);
alter table public.ts_social_stats add constraint ts_social_stats_api_status_check CHECK ((api_status = ANY (ARRAY['sin_conectar'::text, 'credencial_guardada'::text, 'conectada'::text, 'token_vencido'::text])));
alter table public.ts_social_stats add constraint ts_social_stats_network_check CHECK ((network = ANY (ARRAY['instagram'::text, 'facebook'::text, 'tiktok'::text, 'whatsapp'::text])));
alter table public.ts_social_stats add constraint ts_social_stats_pkey PRIMARY KEY (network);
alter table public.ts_suppliers add constraint ts_suppliers_pkey PRIMARY KEY (id);
alter table public.ts_wa_inbox add constraint ts_wa_inbox_order_id_fkey FOREIGN KEY (order_id) REFERENCES ts_orders(id) ON DELETE SET NULL;
alter table public.ts_wa_inbox add constraint ts_wa_inbox_pkey PRIMARY KEY (id);
CREATE INDEX idx_shop_cup_cliente ON public.shop_cupones USING btree (cliente_id);
CREATE INDEX idx_shop_dir_cliente ON public.shop_direcciones USING btree (cliente_id);
CREATE INDEX idx_shop_item_pedido ON public.shop_pedido_items USING btree (pedido_id);
CREATE INDEX idx_shop_item_prod ON public.shop_pedido_items USING btree (producto_id);
CREATE INDEX idx_shop_ped_cliente ON public.shop_pedidos USING btree (cliente_id);
CREATE INDEX idx_shop_ped_estado ON public.shop_pedidos USING btree (estado, creado_en DESC);
CREATE INDEX idx_shop_ped_numero ON public.shop_pedidos USING btree (numero);
CREATE INDEX idx_shop_prod_activo ON public.shop_productos USING btree (activo, creado_en DESC);
CREATE INDEX idx_shop_prod_categoria ON public.shop_productos USING btree (categoria_id) WHERE activo;
CREATE INDEX idx_shop_prod_destacado ON public.shop_productos USING btree (destacado) WHERE (activo AND destacado);
CREATE INDEX idx_shop_prod_orden ON public.shop_productos USING btree (orden) WHERE activo;
CREATE INDEX idx_shop_prod_precio ON public.shop_productos USING btree (precio);
CREATE INDEX idx_shop_prod_talla ON public.shop_productos USING btree (talla) WHERE activo;
CREATE INDEX ts_addresses_user_idx ON public.ts_addresses USING btree (user_id);
CREATE INDEX ix_alerts_status ON public.ts_admin_alerts USING btree (status, created_at DESC);
CREATE INDEX ts_admin_audit_at ON public.ts_admin_audit USING btree (created_at DESC);
CREATE INDEX ts_admin_audit_target ON public.ts_admin_audit USING btree (target_id);
CREATE INDEX ts_backup_runs_at ON public.ts_backup_runs USING btree (started_at DESC);
CREATE INDEX ts_c807_muni_dept_idx ON public.ts_c807_municipalities USING btree (department_id);
CREATE INDEX ts_case_messages_case ON public.ts_case_messages USING btree (case_id, created_at);
CREATE INDEX ts_cases_order ON public.ts_cases USING btree (order_id);
CREATE INDEX ts_cases_status ON public.ts_cases USING btree (status, created_at DESC);
CREATE INDEX ts_cases_user ON public.ts_cases USING btree (user_id);
CREATE INDEX ts_cash_movements_session_idx ON public.ts_cash_movements USING btree (session_id);
CREATE UNIQUE INDEX ts_cash_one_open_per_user ON public.ts_cash_sessions USING btree (opened_by) WHERE (status = 'abierta'::text);
CREATE INDEX ts_chat_conv_idx ON public.ts_chat_messages USING btree (conversation_id, created_at DESC);
CREATE INDEX ts_content_sched_idx ON public.ts_content USING btree (scheduled_for);
CREATE INDEX ts_content_status_idx ON public.ts_content USING btree (status);
CREATE UNIQUE INDEX ts_conv_area_uidx ON public.ts_conversations USING btree (area) WHERE (kind = 'area'::ts_conv_kind);
CREATE UNIQUE INDEX ts_conv_dm_uidx ON public.ts_conversations USING btree (dm_key) WHERE (kind = 'directo'::ts_conv_kind);
CREATE UNIQUE INDEX ts_conv_pedido_uidx ON public.ts_conversations USING btree (order_id) WHERE (kind = 'pedido'::ts_conv_kind);
CREATE INDEX ts_custody_order_idx ON public.ts_custody USING btree (order_id, signed_at DESC);
CREATE INDEX ts_custody_phase_idx ON public.ts_custody USING btree (phase);
CREATE INDEX ts_custody_lines_custody_idx ON public.ts_custody_lines USING btree (custody_id);
CREATE INDEX idx_ts_proofs_order ON public.ts_delivery_proofs USING btree (order_id);
CREATE INDEX ts_delivery_scans_order_idx ON public.ts_delivery_scans USING btree (order_id);
CREATE INDEX ts_slots_date_idx ON public.ts_delivery_slots USING btree (slot_date, point_id);
CREATE UNIQUE INDEX uq_doc_order_kind ON public.ts_documents USING btree (order_id, kind);
CREATE INDEX ts_dte_log_doc ON public.ts_dte_log USING btree (doc_id, at DESC);
CREATE INDEX ts_incident_items_inc_idx ON public.ts_incident_items USING btree (incident_id);
CREATE INDEX ts_incident_messages_inc ON public.ts_incident_messages USING btree (incident_id, created_at);
CREATE INDEX ts_incidents_group_idx ON public.ts_incidents USING btree (group_id);
CREATE INDEX ts_incidents_order_idx ON public.ts_incidents USING btree (order_id);
CREATE INDEX ts_incidents_status_idx ON public.ts_incidents USING btree (status);
CREATE UNIQUE INDEX ts_incidents_item_live_uidx ON public.ts_incidents USING btree (order_item_id) WHERE (status <> ALL (ARRAY['resuelto'::ts_incident_status, 'anulado'::ts_incident_status]));
CREATE INDEX ts_movements_product_idx ON public.ts_inventory_movements USING btree (product_id, created_at DESC);
CREATE INDEX ts_messages_order_idx ON public.ts_messages USING btree (order_id);
CREATE INDEX ts_messages_user_idx ON public.ts_messages USING btree (user_id, created_at DESC);
CREATE INDEX idx_notif_order ON public.ts_notifications USING btree (order_id);
CREATE INDEX ts_order_events_order_idx ON public.ts_order_events USING btree (order_id, created_at);
CREATE INDEX ts_order_items_order_idx ON public.ts_order_items USING btree (order_id);
CREATE INDEX ts_orders_cash_idx ON public.ts_orders USING btree (cash_session_id) WHERE (cash_session_id IS NOT NULL);
CREATE INDEX ts_orders_courier_idx ON public.ts_orders USING btree (courier_id) WHERE (courier_id IS NOT NULL);
CREATE INDEX ts_orders_status_idx ON public.ts_orders USING btree (status, created_at DESC);
CREATE INDEX ts_orders_user_idx ON public.ts_orders USING btree (user_id, created_at DESC);
CREATE INDEX ts_outbound_messages_provider_idx ON public.ts_outbound_messages USING btree (provider_id);
CREATE INDEX ts_outbound_messages_status_idx ON public.ts_outbound_messages USING btree (status, created_at DESC);
CREATE INDEX idx_packages_order ON public.ts_packages USING btree (order_id);
CREATE INDEX ts_payments_order_idx ON public.ts_payments USING btree (order_id);
CREATE INDEX ts_phone_verif_user_idx ON public.ts_phone_verifications USING btree (user_id, created_at DESC);
CREATE UNIQUE INDEX ts_pos_customers_nit_idx ON public.ts_pos_customers USING btree (nit) WHERE (nit IS NOT NULL);
CREATE UNIQUE INDEX ts_pos_customers_phone_idx ON public.ts_pos_customers USING btree (phone) WHERE (phone IS NOT NULL);
CREATE INDEX ts_pos_docs_order_idx ON public.ts_pos_docs USING btree (order_id);
CREATE INDEX ts_products_active_idx ON public.ts_products USING btree (active);
CREATE INDEX ts_products_category_idx ON public.ts_products USING btree (category_id);
CREATE UNIQUE INDEX ts_products_barcode_key ON public.ts_products USING btree (barcode) WHERE (barcode IS NOT NULL);
CREATE INDEX ts_promo_redemptions_promo_idx ON public.ts_promo_redemptions USING btree (promo_id, user_id);
CREATE INDEX ts_promos_code_idx ON public.ts_promos USING btree (upper(code));
CREATE INDEX ts_purchase_items_purchase_idx ON public.ts_purchase_items USING btree (purchase_id);
CREATE INDEX ts_quote_items_quote_idx ON public.ts_quote_items USING btree (quote_id);
CREATE INDEX ts_rfq_req_idx ON public.ts_quote_requests USING btree (requisition_id, created_at DESC);
CREATE INDEX ts_rfq_status_idx ON public.ts_quote_requests USING btree (status);
CREATE INDEX ts_quotes_status_idx ON public.ts_quotes USING btree (status, created_at DESC);
CREATE INDEX idx_referrals_referrer ON public.ts_referrals USING btree (referrer_id);
CREATE INDEX ix_refund_acc_inc ON public.ts_refund_accounts USING btree (incident_id);
CREATE INDEX ts_replacements_order_idx ON public.ts_replacements USING btree (order_id);
CREATE INDEX ts_replacements_status_idx ON public.ts_replacements USING btree (status);
CREATE INDEX ts_replacements_user_idx ON public.ts_replacements USING btree (user_id);
CREATE UNIQUE INDEX ts_replacements_qr_uidx ON public.ts_replacements USING btree (qr_code) WHERE (qr_code IS NOT NULL);
CREATE INDEX ts_req_dept_idx ON public.ts_requisitions USING btree (department_id);
CREATE INDEX ts_req_status_idx ON public.ts_requisitions USING btree (status);
CREATE INDEX ts_shipment_events_ship_idx ON public.ts_shipment_events USING btree (shipment_id);
CREATE UNIQUE INDEX ts_shipment_events_uidx ON public.ts_shipment_events USING btree (shipment_id, COALESCE(codigo, ''::text), COALESCE(fecha, '1970-01-01 00:00:00+00'::timestamp with time zone));
CREATE INDEX ts_shipments_order_idx ON public.ts_shipments USING btree (order_id);
CREATE INDEX ts_shipments_status_idx ON public.ts_shipments USING btree (status_code);
CREATE UNIQUE INDEX ts_shipments_guia_uidx ON public.ts_shipments USING btree (guia) WHERE (guia IS NOT NULL);
CREATE INDEX ts_wa_inbox_created_idx ON public.ts_wa_inbox USING btree (created_at DESC);
CREATE INDEX ts_wa_inbox_phone_idx ON public.ts_wa_inbox USING btree (phone);
CREATE UNIQUE INDEX ts_wa_inbox_provider_idx ON public.ts_wa_inbox USING btree (provider_id) WHERE (provider_id IS NOT NULL);
alter table public.shop_admins enable row level security;
alter table public.shop_categorias enable row level security;
alter table public.shop_clientes enable row level security;
alter table public.shop_cupones enable row level security;
alter table public.shop_direcciones enable row level security;
alter table public.shop_pedido_items enable row level security;
alter table public.shop_pedidos enable row level security;
alter table public.shop_productos enable row level security;
alter table public.ts_addresses enable row level security;
alter table public.ts_admin_alerts enable row level security;
alter table public.ts_admin_audit enable row level security;
alter table public.ts_backup_config enable row level security;
alter table public.ts_backup_runs enable row level security;
alter table public.ts_bank_accounts enable row level security;
alter table public.ts_c807_agencies enable row level security;
alter table public.ts_c807_departments enable row level security;
alter table public.ts_c807_municipalities enable row level security;
alter table public.ts_campaigns enable row level security;
alter table public.ts_case_events enable row level security;
alter table public.ts_case_messages enable row level security;
alter table public.ts_cases enable row level security;
alter table public.ts_cash_movements enable row level security;
alter table public.ts_cash_sessions enable row level security;
alter table public.ts_categories enable row level security;
alter table public.ts_chat_messages enable row level security;
alter table public.ts_content enable row level security;
alter table public.ts_content_ideas enable row level security;
alter table public.ts_content_metrics enable row level security;
alter table public.ts_conversation_members enable row level security;
alter table public.ts_conversations enable row level security;
alter table public.ts_custody enable row level security;
alter table public.ts_custody_lines enable row level security;
alter table public.ts_customer_notes enable row level security;
alter table public.ts_damaged_stock enable row level security;
alter table public.ts_delivery_proofs enable row level security;
alter table public.ts_delivery_scans enable row level security;
alter table public.ts_delivery_slots enable row level security;
alter table public.ts_departments enable row level security;
alter table public.ts_doc_series enable row level security;
alter table public.ts_documents enable row level security;
alter table public.ts_dte_log enable row level security;
alter table public.ts_fiscal_config enable row level security;
alter table public.ts_help_articles enable row level security;
alter table public.ts_incident_docs enable row level security;
alter table public.ts_incident_events enable row level security;
alter table public.ts_incident_items enable row level security;
alter table public.ts_incident_messages enable row level security;
alter table public.ts_incident_offers enable row level security;
alter table public.ts_incidents enable row level security;
alter table public.ts_inventory_movements enable row level security;
alter table public.ts_messages enable row level security;
alter table public.ts_notifications enable row level security;
alter table public.ts_order_events enable row level security;
alter table public.ts_order_items enable row level security;
alter table public.ts_orders enable row level security;
alter table public.ts_outbound_messages enable row level security;
alter table public.ts_package_items enable row level security;
alter table public.ts_packages enable row level security;
alter table public.ts_payment_info enable row level security;
alter table public.ts_payments enable row level security;
alter table public.ts_phone_verifications enable row level security;
alter table public.ts_pickup_points enable row level security;
alter table public.ts_pos_customers enable row level security;
alter table public.ts_pos_docs enable row level security;
alter table public.ts_product_costs enable row level security;
alter table public.ts_products enable row level security;
alter table public.ts_profiles enable row level security;
alter table public.ts_promo_categories enable row level security;
alter table public.ts_promo_products enable row level security;
alter table public.ts_promo_redemptions enable row level security;
alter table public.ts_promos enable row level security;
alter table public.ts_purchase_items enable row level security;
alter table public.ts_purchases enable row level security;
alter table public.ts_push_subs enable row level security;
alter table public.ts_quote_items enable row level security;
alter table public.ts_quote_requests enable row level security;
alter table public.ts_quotes enable row level security;
alter table public.ts_referrals enable row level security;
alter table public.ts_refund_accounts enable row level security;
alter table public.ts_replacements enable row level security;
alter table public.ts_requisition_docs enable row level security;
alter table public.ts_requisition_events enable row level security;
alter table public.ts_requisition_items enable row level security;
alter table public.ts_requisition_quotes enable row level security;
alter table public.ts_requisitions enable row level security;
alter table public.ts_secrets enable row level security;
alter table public.ts_settings enable row level security;
alter table public.ts_shipment_events enable row level security;
alter table public.ts_shipments enable row level security;
alter table public.ts_shipping_zones enable row level security;
alter table public.ts_social_stats enable row level security;
alter table public.ts_suppliers enable row level security;
alter table public.ts_wa_inbox enable row level security;
create policy categorias_admin_all on public.shop_categorias for all to authenticated using (shop_es_admin()) with check (shop_es_admin());
create policy categorias_lectura_publica on public.shop_categorias for all to anon, authenticated using ((activa = true));
create policy clientes_admin_select on public.shop_clientes for all to authenticated using (shop_es_admin());
create policy clientes_propio_insert on public.shop_clientes for all to authenticated with check ((auth.uid() = id));
create policy clientes_propio_select on public.shop_clientes for all to authenticated using ((auth.uid() = id));
create policy clientes_propio_update on public.shop_clientes for all to authenticated using ((auth.uid() = id)) with check ((auth.uid() = id));
create policy cupones_admin_all on public.shop_cupones for all to authenticated using (shop_es_admin()) with check (shop_es_admin());
create policy cupones_propios on public.shop_cupones for all to authenticated using (((cliente_id = auth.uid()) AND (activo = true)));
create policy direcciones_propias on public.shop_direcciones for all to authenticated using ((auth.uid() = cliente_id)) with check ((auth.uid() = cliente_id));
create policy items_admin_select on public.shop_pedido_items for all to authenticated using (shop_es_admin());
create policy items_de_mis_pedidos on public.shop_pedido_items for all to authenticated using ((EXISTS ( SELECT 1
   FROM shop_pedidos p
  WHERE ((p.id = shop_pedido_items.pedido_id) AND (p.cliente_id = auth.uid())))));
create policy pedidos_admin_select on public.shop_pedidos for all to authenticated using (shop_es_admin());
create policy pedidos_admin_update on public.shop_pedidos for all to authenticated using (shop_es_admin()) with check (shop_es_admin());
create policy pedidos_propios_insert on public.shop_pedidos for all to authenticated with check (((cliente_id = auth.uid()) AND (estado = 'pendiente'::text) AND (estado_pago = 'pendiente'::text)));
create policy pedidos_propios_select on public.shop_pedidos for all to authenticated using ((cliente_id = auth.uid()));
create policy productos_admin_delete on public.shop_productos for all to authenticated using (shop_es_admin());
create policy productos_admin_insert on public.shop_productos for all to authenticated with check (shop_es_admin());
create policy productos_admin_select_todos on public.shop_productos for all to authenticated using (shop_es_admin());
create policy productos_admin_update on public.shop_productos for all to authenticated using (shop_es_admin()) with check (shop_es_admin());
create policy productos_lectura_publica on public.shop_productos for all to anon, authenticated using ((activo = true));
create policy ts_addresses_own on public.ts_addresses for all to public using ((user_id = auth.uid())) with check ((user_id = auth.uid()));
create policy ts_alerts_staff on public.ts_admin_alerts for all to authenticated using (ts_is_staff()) with check (ts_is_staff());
create policy ts_admin_audit_read on public.ts_admin_audit for all to authenticated using (ts_is_admin());
create policy ts_backup_cfg_read on public.ts_backup_config for all to authenticated using (ts_is_admin());
create policy ts_backup_cfg_write on public.ts_backup_config for all to authenticated using (ts_is_admin()) with check (ts_is_admin());
create policy ts_backup_runs_insert on public.ts_backup_runs for all to authenticated with check (ts_is_admin());
create policy ts_backup_runs_read on public.ts_backup_runs for all to authenticated using (ts_is_admin());
create policy ts_backup_runs_update on public.ts_backup_runs for all to authenticated using (ts_is_admin()) with check (ts_is_admin());
create policy ts_banks_read on public.ts_bank_accounts for all to authenticated using (ts_is_manager());
create policy ts_banks_write on public.ts_bank_accounts for all to public using (ts_is_admin()) with check (ts_is_admin());
create policy ts_c807_agencia_read on public.ts_c807_agencies for all to public using (true);
create policy ts_c807_dept_read on public.ts_c807_departments for all to public using (true);
create policy ts_c807_muni_read on public.ts_c807_municipalities for all to public using (true);
create policy ts_campaigns_all on public.ts_campaigns for all to authenticated using (ts_is_marketing()) with check (ts_is_marketing());
create policy ts_case_events_read on public.ts_case_events for all to authenticated using (ts_is_manager());
create policy ts_case_messages_read on public.ts_case_messages for all to authenticated using ((EXISTS ( SELECT 1
   FROM ts_cases c
  WHERE ((c.id = ts_case_messages.case_id) AND (ts_is_manager() OR (c.user_id = auth.uid()))))));
create policy ts_cases_read on public.ts_cases for all to authenticated using ((ts_is_manager() OR (user_id = auth.uid())));
create policy ts_cash_movements_acct on public.ts_cash_movements for all to authenticated using (ts_is_accountant());
create policy ts_cash_sessions_acct on public.ts_cash_sessions for all to authenticated using (ts_is_accountant());
create policy ts_categories_read on public.ts_categories for all to public using (true);
create policy ts_categories_write on public.ts_categories for all to authenticated using (ts_is_manager()) with check (ts_is_manager());
create policy ts_msg_edit on public.ts_chat_messages for all to public using (((author_id = auth.uid()) AND (created_at > (now() - '00:15:00'::interval))));
create policy ts_msg_new on public.ts_chat_messages for all to public with check ((ts_is_member(conversation_id) AND (author_id = auth.uid())));
create policy ts_msg_read on public.ts_chat_messages for all to public using (ts_is_member(conversation_id));
create policy ts_content_all on public.ts_content for all to authenticated using (ts_is_marketing()) with check (ts_is_marketing());
create policy ts_content_ideas_all on public.ts_content_ideas for all to authenticated using (ts_is_marketing()) with check (ts_is_marketing());
create policy ts_content_metrics_all on public.ts_content_metrics for all to authenticated using (ts_is_marketing()) with check (ts_is_marketing());
create policy ts_mem_read on public.ts_conversation_members for all to public using ((ts_is_member(conversation_id) OR ts_is_admin()));
create policy ts_conv_new on public.ts_conversations for all to public with check (ts_is_staff());
create policy ts_conv_read on public.ts_conversations for all to public using ((ts_is_member(id) OR ts_is_admin()));
create policy ts_conv_write on public.ts_conversations for all to public using ((ts_is_member(id) AND ts_is_staff()));
create policy "custodia: corregir" on public.ts_custody for all to public using (ts_is_admin()) with check (ts_is_admin());
create policy "custodia: firmar" on public.ts_custody for all to public with check ((ts_is_staff() OR ts_is_admin() OR ts_is_courier()));
create policy "custodia: leer" on public.ts_custody for all to public using ((ts_is_staff() OR ts_is_admin() OR ts_is_courier() OR (EXISTS ( SELECT 1
   FROM ts_orders o
  WHERE ((o.id = ts_custody.order_id) AND (o.user_id = auth.uid()))))));
create policy "lineas: escribir" on public.ts_custody_lines for all to public with check ((ts_is_staff() OR ts_is_admin() OR ts_is_courier()));
create policy "lineas: leer" on public.ts_custody_lines for all to public using ((EXISTS ( SELECT 1
   FROM ts_custody c
  WHERE (c.id = ts_custody_lines.custody_id))));
create policy ts_customer_notes_staff on public.ts_customer_notes for all to public using (ts_is_staff()) with check (ts_is_staff());
create policy ts_damaged_stock_staff on public.ts_damaged_stock for all to authenticated using (ts_is_manager()) with check (ts_is_manager());
create policy ts_proofs_delete on public.ts_delivery_proofs for all to authenticated using ((ts_is_staff() OR ((courier_id = auth.uid()) AND (EXISTS ( SELECT 1
   FROM ts_orders o
  WHERE (((o.id)::text = ts_delivery_proofs.order_id) AND (o.status <> 'entregado'::ts_order_status)))))));
create policy ts_proofs_insert on public.ts_delivery_proofs for all to authenticated with check ((EXISTS ( SELECT 1
   FROM ts_profiles p
  WHERE ((p.id = auth.uid()) AND (p.role = ANY (ARRAY['admin'::ts_staff_role, 'transportista'::ts_staff_role]))))));
create policy ts_proofs_read on public.ts_delivery_proofs for all to authenticated using (((courier_id = auth.uid()) OR (EXISTS ( SELECT 1
   FROM ts_profiles p
  WHERE ((p.id = auth.uid()) AND (p.role = 'admin'::ts_staff_role))))));
create policy ts_slots_read on public.ts_delivery_slots for all to public using (true);
create policy ts_slots_write on public.ts_delivery_slots for all to public using (ts_is_admin()) with check (ts_is_admin());
create policy ts_departments_read on public.ts_departments for all to authenticated using (true);
create policy ts_doc_series_acct on public.ts_doc_series for all to authenticated using (ts_is_accountant());
create policy ts_doc_series_staff on public.ts_doc_series for all to authenticated using (ts_is_staff());
create policy ts_documents_acct on public.ts_documents for all to authenticated using (ts_is_accountant());
create policy ts_documents_own on public.ts_documents for all to authenticated using (((EXISTS ( SELECT 1
   FROM ts_orders o
  WHERE ((o.id = ts_documents.order_id) AND (o.user_id = auth.uid())))) OR ts_is_staff()));
create policy ts_dte_log_read on public.ts_dte_log for all to authenticated using (ts_is_admin());
create policy ts_fiscal_read on public.ts_fiscal_config for all to authenticated using (ts_is_admin());
create policy ts_fiscal_write on public.ts_fiscal_config for all to authenticated using (ts_is_admin()) with check (ts_is_admin());
create policy ts_help_read on public.ts_help_articles for all to anon, authenticated using ((active OR ts_is_manager()));
create policy ts_help_write on public.ts_help_articles for all to authenticated using (ts_is_admin()) with check (ts_is_admin());
create policy ts_incident_docs_all on public.ts_incident_docs for all to authenticated using (ts_incident_can_see(incident_id)) with check (ts_incident_can_see(incident_id));
create policy ts_incident_events_read on public.ts_incident_events for all to authenticated using (ts_incident_can_see(incident_id));
create policy "caso items: escribir" on public.ts_incident_items for all to public using ((ts_is_staff() OR ts_is_admin())) with check ((ts_is_staff() OR ts_is_admin()));
create policy "caso items: leer" on public.ts_incident_items for all to public using ((ts_incident_can_see(incident_id) OR ts_is_staff() OR ts_is_admin()));
create policy ts_inc_msg_insert on public.ts_incident_messages for all to authenticated with check ((((EXISTS ( SELECT 1
   FROM (ts_incidents i
     JOIN ts_orders o ON ((o.id = i.order_id)))
  WHERE ((i.id = ts_incident_messages.incident_id) AND (o.user_id = auth.uid())))) AND (sender_role = 'cliente'::text)) OR (ts_is_staff() AND (sender_role = 'equipo'::text))));
create policy ts_inc_msg_read on public.ts_incident_messages for all to authenticated using (((EXISTS ( SELECT 1
   FROM (ts_incidents i
     JOIN ts_orders o ON ((o.id = i.order_id)))
  WHERE ((i.id = ts_incident_messages.incident_id) AND (o.user_id = auth.uid())))) OR ts_is_staff()));
create policy ts_incident_offers_read on public.ts_incident_offers for all to authenticated using (ts_incident_can_see(incident_id));
create policy ts_incidents_read on public.ts_incidents for all to authenticated using (ts_incident_can_see(id));
create policy ts_movements_read on public.ts_inventory_movements for all to authenticated using (ts_is_manager());
create policy ts_messages_mark on public.ts_messages for all to public using ((user_id = auth.uid())) with check ((user_id = auth.uid()));
create policy ts_messages_read on public.ts_messages for all to public using (((user_id = auth.uid()) OR ts_is_staff()));
create policy ts_notif_own on public.ts_notifications for all to authenticated using (((user_id = auth.uid()) OR ts_is_staff()));
create policy ts_events_read on public.ts_order_events for all to authenticated using ((EXISTS ( SELECT 1
   FROM ts_orders o
  WHERE ((o.id = ts_order_events.order_id) AND ((o.user_id = auth.uid()) OR ts_is_manager() OR (ts_is_cashier() AND (o.channel = 'pos'::ts_channel)))))));
create policy ts_items_read on public.ts_order_items for all to authenticated using ((EXISTS ( SELECT 1
   FROM ts_orders o
  WHERE ((o.id = ts_order_items.order_id) AND ((o.user_id = auth.uid()) OR ts_is_manager() OR (ts_is_cashier() AND (o.channel = 'pos'::ts_channel)))))));
create policy ts_order_items_acct on public.ts_order_items for all to authenticated using (ts_is_accountant());
create policy ts_orders_acct on public.ts_orders for all to authenticated using (ts_is_accountant());
create policy ts_orders_read on public.ts_orders for all to authenticated using (((user_id = auth.uid()) OR ts_is_manager() OR ts_is_cashier()));
create policy ts_orders_update on public.ts_orders for all to authenticated using (ts_is_manager()) with check (ts_is_manager());
create policy ts_outmsg_staff on public.ts_outbound_messages for all to public using ((ts_is_staff() OR (user_id = auth.uid())));
create policy ts_package_items_read on public.ts_package_items for all to authenticated using ((ts_is_staff() OR (EXISTS ( SELECT 1
   FROM (ts_packages pk
     JOIN ts_orders o ON ((o.id = pk.order_id)))
  WHERE ((pk.id = ts_package_items.package_id) AND ((o.user_id = auth.uid()) OR (o.courier_id = auth.uid())))))));
create policy ts_packages_read on public.ts_packages for all to authenticated using ((ts_is_staff() OR (EXISTS ( SELECT 1
   FROM ts_orders o
  WHERE ((o.id = ts_packages.order_id) AND (o.user_id = auth.uid()))))));
create policy ts_payment_info_read on public.ts_payment_info for all to anon, authenticated using (true);
create policy ts_payment_info_write on public.ts_payment_info for all to authenticated using ((EXISTS ( SELECT 1
   FROM ts_profiles p
  WHERE ((p.id = auth.uid()) AND ((p.role)::text = 'admin'::text)))));
create policy ts_payments_acct on public.ts_payments for all to authenticated using (ts_is_accountant());
create policy ts_payments_read on public.ts_payments for all to authenticated using ((EXISTS ( SELECT 1
   FROM ts_orders o
  WHERE ((o.id = ts_payments.order_id) AND ((o.user_id = auth.uid()) OR ts_is_manager() OR (ts_is_cashier() AND (o.channel = 'pos'::ts_channel)))))));
create policy ts_points_read on public.ts_pickup_points for all to public using (true);
create policy ts_points_write on public.ts_pickup_points for all to public using (ts_is_admin()) with check (ts_is_admin());
create policy ts_pos_customers_staff on public.ts_pos_customers for all to authenticated using (ts_is_staff()) with check (ts_is_staff());
create policy ts_pos_docs_acct on public.ts_pos_docs for all to authenticated using (ts_is_accountant());
create policy ts_pos_docs_read on public.ts_pos_docs for all to authenticated using ((ts_is_manager() OR (EXISTS ( SELECT 1
   FROM ts_orders o
  WHERE ((o.id = ts_pos_docs.order_id) AND ((o.user_id = auth.uid()) OR (ts_is_cashier() AND (o.channel = 'pos'::ts_channel))))))));
create policy ts_product_costs_acct on public.ts_product_costs for all to authenticated using (ts_is_accountant());
create policy ts_product_costs_admin on public.ts_product_costs for all to authenticated using (ts_is_admin()) with check (ts_is_admin());
create policy ts_products_read on public.ts_products for all to public using ((active OR ts_is_staff()));
create policy ts_products_write on public.ts_products for all to authenticated using (ts_is_manager()) with check (ts_is_manager());
create policy ts_profiles_read on public.ts_profiles for all to public using (((id = auth.uid()) OR ts_is_admin()));
create policy ts_profiles_update_own on public.ts_profiles for all to public using ((id = auth.uid())) with check ((id = auth.uid()));
create policy ts_promo_categories_admin on public.ts_promo_categories for all to authenticated using (ts_is_admin()) with check (ts_is_admin());
create policy ts_promo_products_read on public.ts_promo_products for all to authenticated using (ts_is_manager());
create policy ts_promo_products_write on public.ts_promo_products for all to public using (ts_is_admin()) with check (ts_is_admin());
create policy ts_promo_redemptions_staff on public.ts_promo_redemptions for all to authenticated using ((ts_is_manager() OR (user_id = auth.uid())));
create policy ts_promos_admin_write on public.ts_promos for all to public using (ts_is_admin()) with check (ts_is_admin());
create policy ts_promos_staff_read on public.ts_promos for all to authenticated using ((ts_is_manager() OR (owner_id = auth.uid()) OR (active AND (starts_at <= now()) AND ((ends_at IS NULL) OR (ends_at >= now())))));
create policy ts_purchase_items_acct on public.ts_purchase_items for all to authenticated using (ts_is_accountant());
create policy ts_purchase_items_admin on public.ts_purchase_items for all to public using (ts_is_admin()) with check (ts_is_admin());
create policy ts_purchases_acct on public.ts_purchases for all to authenticated using (ts_is_accountant());
create policy ts_purchases_admin on public.ts_purchases for all to public using (ts_is_admin()) with check (ts_is_admin());
create policy subs_own on public.ts_push_subs for all to public using ((user_id = auth.uid()));
create policy subs_own_del on public.ts_push_subs for all to public using ((user_id = auth.uid()));
create policy subs_own_ins on public.ts_push_subs for all to public with check ((user_id = auth.uid()));
create policy subs_own_upd on public.ts_push_subs for all to public using ((user_id = auth.uid()));
create policy ts_quote_items_staff on public.ts_quote_items for all to authenticated using (ts_is_manager()) with check (ts_is_manager());
create policy ts_rfq_read on public.ts_quote_requests for all to authenticated using (ts_req_can_see(requisition_id));
create policy ts_quotes_staff on public.ts_quotes for all to authenticated using (ts_is_manager()) with check (ts_is_manager());
create policy ts_referrals_own on public.ts_referrals for all to authenticated using (((referrer_id = auth.uid()) OR (referred_id = auth.uid())));
create policy ts_refund_acc_rw on public.ts_refund_accounts for all to authenticated using (ts_is_staff()) with check (ts_is_staff());
create policy ts_repl_read on public.ts_replacements for all to authenticated using (((user_id = auth.uid()) OR ts_is_staff()));
create policy ts_repl_staff on public.ts_replacements for all to authenticated using (ts_is_staff()) with check (ts_is_staff());
create policy ts_req_docs_all on public.ts_requisition_docs for all to authenticated using (ts_req_can_see(requisition_id)) with check (ts_req_can_see(requisition_id));
create policy ts_req_events_read on public.ts_requisition_events for all to authenticated using (ts_req_can_see(requisition_id));
create policy ts_req_items_all on public.ts_requisition_items for all to authenticated using (ts_req_can_see(requisition_id)) with check (ts_req_can_see(requisition_id));
create policy ts_req_quotes_all on public.ts_requisition_quotes for all to authenticated using (ts_req_can_see(requisition_id)) with check (ts_req_can_see(requisition_id));
create policy ts_req_insert on public.ts_requisitions for all to authenticated with check ((ts_is_staff() AND (requested_by = auth.uid())));
create policy ts_req_read on public.ts_requisitions for all to authenticated using ((ts_is_admin() OR (requested_by = auth.uid())));
create policy ts_req_update on public.ts_requisitions for all to authenticated using ((ts_is_admin() OR ((requested_by = auth.uid()) AND (status = ANY (ARRAY['borrador'::ts_req_status, 'solicitada'::ts_req_status]))))) with check ((ts_is_admin() OR (requested_by = auth.uid())));
create policy ts_settings_read on public.ts_settings for all to authenticated using (((key = ANY (ARRAY['currency'::text, 'business'::text, 'social'::text, 'theme'::text])) OR ts_is_manager()));
create policy ts_settings_write on public.ts_settings for all to public using (ts_is_admin()) with check (ts_is_admin());
create policy ts_ship_events_read on public.ts_shipment_events for all to public using ((ts_is_staff() OR (EXISTS ( SELECT 1
   FROM (ts_shipments s
     JOIN ts_orders o ON ((o.id = s.order_id)))
  WHERE ((s.id = ts_shipment_events.shipment_id) AND (o.user_id = auth.uid()))))));
create policy ts_shipments_read on public.ts_shipments for all to public using ((ts_is_staff() OR (EXISTS ( SELECT 1
   FROM ts_orders o
  WHERE ((o.id = ts_shipments.order_id) AND (o.user_id = auth.uid()))))));
create policy ts_shipments_write on public.ts_shipments for all to public using (ts_is_staff()) with check (ts_is_staff());
create policy ts_zones_read on public.ts_shipping_zones for all to public using ((active OR ts_is_staff()));
create policy ts_zones_write on public.ts_shipping_zones for all to authenticated using (ts_is_manager()) with check (ts_is_manager());
create policy ts_social_stats_all on public.ts_social_stats for all to authenticated using (ts_is_marketing()) with check (ts_is_marketing());
create policy ts_suppliers_admin on public.ts_suppliers for all to public using (ts_is_admin()) with check (ts_is_admin());
create policy ts_wa_inbox_staff_read on public.ts_wa_inbox for all to authenticated using (ts_is_staff());
create policy ts_wa_inbox_staff_update on public.ts_wa_inbox for all to authenticated using (ts_is_staff()) with check (ts_is_staff());
CREATE TRIGGER trg_shop_ped_montos BEFORE UPDATE ON public.shop_pedidos FOR EACH ROW EXECUTE FUNCTION shop_proteger_montos_pedido();
CREATE TRIGGER trg_shop_ped_numero BEFORE INSERT ON public.shop_pedidos FOR EACH ROW EXECUTE FUNCTION shop_generar_numero_pedido();
CREATE TRIGGER trg_shop_ped_touch BEFORE UPDATE ON public.shop_pedidos FOR EACH ROW EXECUTE FUNCTION shop_touch_updated();
CREATE TRIGGER trg_shop_prod_touch BEFORE UPDATE ON public.shop_productos FOR EACH ROW EXECUTE FUNCTION shop_touch_updated();
CREATE TRIGGER trg_push_msg AFTER INSERT ON public.ts_chat_messages FOR EACH ROW EXECUTE FUNCTION ts_push_notify();
CREATE TRIGGER ts_custody_reserve_trg BEFORE INSERT OR UPDATE ON public.ts_custody FOR EACH ROW EXECUTE FUNCTION ts_custody_reserve();
CREATE TRIGGER ts_incident_log_ins AFTER INSERT ON public.ts_incidents FOR EACH ROW EXECUTE FUNCTION ts_incident_log_event();
CREATE TRIGGER ts_incident_log_upd AFTER UPDATE OF customer_action ON public.ts_incidents FOR EACH ROW EXECUTE FUNCTION ts_incident_log_event();
CREATE TRIGGER ts_incident_sustituir AFTER UPDATE OF customer_action ON public.ts_incidents FOR EACH ROW EXECUTE FUNCTION ts_incident_after_sustituir();
CREATE TRIGGER trg_ensure_package AFTER INSERT OR UPDATE OF status ON public.ts_orders FOR EACH ROW EXECUTE FUNCTION ts_trigger_ensure_package();
CREATE TRIGGER trg_referral_reward AFTER UPDATE ON public.ts_orders FOR EACH ROW EXECUTE FUNCTION ts_trigger_referral_reward();
CREATE TRIGGER ts_orders_delivery_incident BEFORE UPDATE ON public.ts_orders FOR EACH ROW EXECUTE FUNCTION ts_orders_block_delivery_incident();
CREATE TRIGGER ts_orders_release_slot AFTER UPDATE OF status ON public.ts_orders FOR EACH ROW EXECUTE FUNCTION ts_release_slot_on_cancel();
CREATE TRIGGER ts_orders_touch BEFORE UPDATE ON public.ts_orders FOR EACH ROW EXECUTE FUNCTION ts_touch_updated_at();
CREATE TRIGGER ts_products_touch BEFORE UPDATE ON public.ts_products FOR EACH ROW EXECUTE FUNCTION ts_touch_updated_at();
CREATE TRIGGER ts_profiles_phone_guard BEFORE UPDATE ON public.ts_profiles FOR EACH ROW EXECUTE FUNCTION ts_guard_phone_change();
CREATE TRIGGER trg_promo_welcome_30d BEFORE INSERT ON public.ts_promos FOR EACH ROW EXECUTE FUNCTION ts_promo_welcome_30d();
CREATE OR REPLACE FUNCTION public.shop_cambiar_estado_pedido(p_pedido_id uuid, p_estado text, p_estado_pago text DEFAULT NULL::text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
declare
  v_row record;
begin
  if not public.shop_es_admin() then
    raise exception 'No autorizado' using errcode = '42501';
  end if;

  if p_estado not in ('pendiente','pagado','en_preparacion','enviado','entregado','cancelado','reembolsado') then
    raise exception 'Estado inválido: %', p_estado;
  end if;

  if p_estado_pago is not null
     and p_estado_pago not in ('pendiente','aprobado','rechazado','reembolsado') then
    raise exception 'Estado de pago inválido: %', p_estado_pago;
  end if;

  update public.shop_pedidos
     set estado = p_estado,
         estado_pago = coalesce(p_estado_pago, estado_pago),
         actualizado_en = now()
   where id = p_pedido_id
   returning id, numero, estado, estado_pago into v_row;

  if not found then
    raise exception 'Pedido no encontrado';
  end if;

  return jsonb_build_object(
    'ok', true,
    'numero', v_row.numero,
    'estado', v_row.estado,
    'estado_pago', v_row.estado_pago
  );
end $function$
;
CREATE OR REPLACE FUNCTION public.shop_crear_pedido(p_items jsonb, p_nombre text, p_telefono text, p_email text DEFAULT NULL::text, p_tipo_entrega text DEFAULT 'casa'::text, p_direccion text DEFAULT NULL::text, p_departamento text DEFAULT NULL::text, p_municipio text DEFAULT NULL::text, p_referencia text DEFAULT NULL::text, p_cupon_codigo text DEFAULT NULL::text, p_metodo_pago text DEFAULT 'contraentrega'::text, p_idempotency_key text DEFAULT NULL::text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
declare
  v_cliente_id  uuid := auth.uid();
  v_subtotal    numeric(10,2) := 0;
  v_descuento   numeric(10,2) := 0;
  v_envio       numeric(10,2) := 0;
  v_total       numeric(10,2) := 0;
  v_pedido_id   uuid;
  v_numero      text;
  v_item        jsonb;
  v_prod        record;
  v_cant        int;
  v_cupon       record;
  v_existente   record;
begin
  -- Idempotencia: devolver el pedido existente completo.
  if p_idempotency_key is not null then
    select id, numero, subtotal, descuento, envio, total
      into v_existente
      from public.shop_pedidos
     where idempotency_key = p_idempotency_key;

    if found then
      return jsonb_build_object(
        'ok',        true,
        'pedido_id', v_existente.id,
        'numero',    v_existente.numero,
        'subtotal',  v_existente.subtotal,
        'descuento', v_existente.descuento,
        'envio',     v_existente.envio,
        'total',     v_existente.total,
        'repetido',  true
      );
    end if;
  end if;

  if p_items is null or jsonb_array_length(p_items) = 0 then
    raise exception 'El pedido no tiene items';
  end if;
  if p_nombre is null or length(trim(p_nombre)) < 2 then
    raise exception 'Nombre de contacto inválido';
  end if;
  if p_telefono is null or length(trim(p_telefono)) < 7 then
    raise exception 'Teléfono inválido';
  end if;

  insert into public.shop_pedidos (
    cliente_id, invitado_email, nombre_contacto, telefono, email,
    tipo_entrega, direccion, departamento, municipio, referencia,
    metodo_pago, idempotency_key
  ) values (
    v_cliente_id, case when v_cliente_id is null then p_email else null end,
    trim(p_nombre), trim(p_telefono), p_email,
    p_tipo_entrega, p_direccion, p_departamento, p_municipio, p_referencia,
    p_metodo_pago, p_idempotency_key
  ) returning id, numero into v_pedido_id, v_numero;

  for v_item in select * from jsonb_array_elements(p_items)
  loop
    v_cant := coalesce((v_item->>'cantidad')::int, 1);
    if v_cant <= 0 then
      raise exception 'Cantidad inválida';
    end if;

    select id, nombre, precio, stock, talla, (imagenes[1]) as portada
      into v_prod
      from public.shop_productos
     where id = (v_item->>'producto_id')::uuid
       and activo = true
       for update;

    if not found then
      raise exception 'Producto no disponible: %', v_item->>'producto_id';
    end if;
    if v_prod.stock < v_cant then
      raise exception 'Sin stock suficiente para "%". Disponible: %', v_prod.nombre, v_prod.stock;
    end if;

    insert into public.shop_pedido_items (
      pedido_id, producto_id, nombre_producto,
      precio_unitario, cantidad, talla, imagen
    ) values (
      v_pedido_id, v_prod.id, v_prod.nombre,
      v_prod.precio, v_cant, v_prod.talla, v_prod.portada
    );

    v_subtotal := v_subtotal + (v_prod.precio * v_cant);

    update public.shop_productos set stock = stock - v_cant where id = v_prod.id;
  end loop;

  if p_cupon_codigo is not null and length(trim(p_cupon_codigo)) > 0 then
    select * into v_cupon
      from public.shop_cupones
     where upper(codigo) = upper(trim(p_cupon_codigo))
       and activo = true
       and (valido_desde is null or valido_desde <= now())
       and (valido_hasta is null or valido_hasta >= now())
       and (usos_maximos is null or usos_actuales < usos_maximos)
       and (cliente_id is null or cliente_id = v_cliente_id)
       and v_subtotal >= minimo_compra
     for update;

    if found then
      if v_cupon.tipo = 'porcentaje' then
        v_descuento := round(v_subtotal * v_cupon.valor / 100.0, 2);
      else
        v_descuento := least(v_cupon.valor, v_subtotal);
      end if;
      update public.shop_cupones set usos_actuales = usos_actuales + 1 where id = v_cupon.id;
    else
      p_cupon_codigo := null;
    end if;
  end if;

  v_envio := case p_tipo_entrega
               when 'casa'    then 3.00
               when 'agencia' then 2.50
               when 'retiro'  then 0.00
               else 3.00
             end;

  v_total := v_subtotal - v_descuento + v_envio;

  -- Autoriza este UPDATE puntual ante el trigger de protección de montos.
  perform set_config('shop.permitir_montos', 'on', true);

  update public.shop_pedidos
     set subtotal = v_subtotal,
         descuento = v_descuento,
         envio = v_envio,
         total = v_total,
         cupon_codigo = p_cupon_codigo
   where id = v_pedido_id;

  -- Se desactiva de inmediato: no queda activa para el resto de la transacción.
  perform set_config('shop.permitir_montos', 'off', true);

  return jsonb_build_object(
    'ok', true, 'pedido_id', v_pedido_id, 'numero', v_numero,
    'subtotal', v_subtotal, 'descuento', v_descuento,
    'envio', v_envio, 'total', v_total, 'repetido', false
  );
end;
$function$
;
CREATE OR REPLACE FUNCTION public.shop_es_admin()
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
  select exists (
    select 1
      from public.shop_admins a
     where lower(a.email) = lower(coalesce(auth.jwt() ->> 'email', ''))
       and a.activo = true
  );
$function$
;
CREATE OR REPLACE FUNCTION public.shop_generar_numero_pedido()
 RETURNS trigger
 LANGUAGE plpgsql
AS $function$
begin
  if new.numero is null then
    new.numero := 'CLV-' || to_char(now(), 'YYYY') || '-' ||
                  lpad(nextval('public.shop_pedido_seq')::text, 4, '0');
  end if;
  return new;
end $function$
;
CREATE OR REPLACE FUNCTION public.shop_marcar_vendido(p_producto_id uuid, p_vendido boolean DEFAULT true)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
declare
  v_row record;
begin
  if not public.shop_es_admin() then
    raise exception 'No autorizado' using errcode = '42501';
  end if;

  update public.shop_productos
     set stock = case when p_vendido then 0 else 1 end,
         actualizado_en = now()
   where id = p_producto_id
   returning id, nombre, stock into v_row;

  if not found then
    raise exception 'Producto no encontrado';
  end if;

  return jsonb_build_object(
    'ok', true,
    'producto_id', v_row.id,
    'nombre', v_row.nombre,
    'stock', v_row.stock,
    'vendido', v_row.stock = 0
  );
end $function$
;
CREATE OR REPLACE FUNCTION public.shop_proteger_montos_pedido()
 RETURNS trigger
 LANGUAGE plpgsql
AS $function$
begin
  -- Solo la RPC de creación puede fijar los montos.
  if current_setting('shop.permitir_montos', true) = 'on' then
    return new;
  end if;

  if new.subtotal   is distinct from old.subtotal
     or new.total      is distinct from old.total
     or new.descuento  is distinct from old.descuento
     or new.envio      is distinct from old.envio then
    raise exception 'Los montos del pedido no se pueden modificar';
  end if;

  return new;
end $function$
;
CREATE OR REPLACE FUNCTION public.shop_touch_updated()
 RETURNS trigger
 LANGUAGE plpgsql
AS $function$
begin
  new.actualizado_en = now();
  return new;
end $function$
;
CREATE OR REPLACE FUNCTION public.ts_adjust_stock(p_product_id uuid, p_delta integer, p_note text DEFAULT NULL::text)
 RETURNS ts_products
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
declare v_prod ts_products;
begin
  if not ts_is_manager() then
    raise exception 'Solo el administrador o el encargado ajustan inventario' using errcode = '42501';
  end if;
  update ts_products set stock = greatest(0, stock + p_delta)
    where id = p_product_id returning * into v_prod;
  if not found then raise exception 'Producto no encontrado'; end if;
  insert into ts_inventory_movements (product_id, delta, reason, note, user_id)
  values (p_product_id, p_delta,
          case when p_delta >= 0 then 'entrada' else 'ajuste' end::ts_movement_reason,
          p_note, auth.uid());
  return v_prod;
end $function$
;
CREATE OR REPLACE FUNCTION public.ts_admin_alert_done(p_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
begin
  if not ts_is_staff() then
    raise exception 'Solo el personal' using errcode='42501';
  end if;
  update ts_admin_alerts set status='hecha', done_at=now(), done_by=auth.uid() where id = p_id;
  return jsonb_build_object('ok', true);
end $function$
;
CREATE OR REPLACE FUNCTION public.ts_admin_alerts_list(p_limit integer DEFAULT 40)
 RETURNS jsonb
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
  select coalesce(jsonb_agg(x order by x->>'created_at' desc), '[]'::jsonb) from (
    select jsonb_build_object(
      'id', a.id, 'kind', a.kind, 'title', a.title, 'body', a.body, 'amount', a.amount,
      'status', a.status, 'created_at', a.created_at, 'payload', a.payload,
      'order_code', o.code, 'order_id', o.id, 'incident_id', a.incident_id) as x
    from ts_admin_alerts a left join ts_orders o on o.id = a.order_id
    where ts_is_staff() and a.status = 'nueva'
    limit greatest(1, least(200, p_limit))
  ) t;
$function$
;
CREATE OR REPLACE FUNCTION public.ts_admin_audit_list(p_limit integer DEFAULT 100)
 RETURNS SETOF ts_admin_audit
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
  select * from ts_admin_audit
   where ts_is_admin()
   order by created_at desc
   limit greatest(1, least(coalesce(p_limit,100), 500));
$function$
;
CREATE OR REPLACE FUNCTION public.ts_admin_create_user(p_email text, p_password text, p_full_name text, p_role ts_staff_role DEFAULT 'operador'::ts_staff_role, p_phone text DEFAULT NULL::text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
declare
  v_email text := lower(trim(p_email));
  v_uid uuid;
begin
  if not ts_is_admin() then
    raise exception 'Solo el administrador puede crear usuarios' using errcode = '42501';
  end if;
  if v_email !~ '^[^@\s]+@[^@\s]+\.[^@\s]+$' then
    raise exception 'Correo inválido';
  end if;
  if length(coalesce(p_password,'')) < 8 then
    raise exception 'La contraseña debe tener al menos 8 caracteres';
  end if;
  if exists (select 1 from auth.users where email = v_email) then
    raise exception 'Ya existe un usuario con ese correo';
  end if;

  v_uid := gen_random_uuid();
  insert into auth.users (
    instance_id, id, aud, role, email, encrypted_password, email_confirmed_at,
    raw_app_meta_data, raw_user_meta_data, created_at, updated_at,
    confirmation_token, recovery_token, email_change_token_new, email_change
  ) values (
    '00000000-0000-0000-0000-000000000000', v_uid, 'authenticated', 'authenticated', v_email,
    extensions.crypt(p_password, extensions.gen_salt('bf')), now(),
    '{"provider":"email","providers":["email"]}'::jsonb,
    jsonb_build_object('full_name', coalesce(p_full_name,'')),
    now(), now(), '', '', '', ''
  );

  insert into auth.identities (provider_id, user_id, identity_data, provider, last_sign_in_at, created_at, updated_at)
  values (v_uid::text, v_uid, jsonb_build_object('sub', v_uid::text, 'email', v_email), 'email', now(), now(), now());

  update ts_profiles set role = p_role, full_name = coalesce(p_full_name,''), phone = p_phone, active = true
   where id = v_uid;

  return jsonb_build_object('id', v_uid, 'email', v_email, 'role', p_role);
end $function$
;
CREATE OR REPLACE FUNCTION public.ts_admin_delete_account(p_user_id uuid, p_confirmacion text, p_reason text DEFAULT NULL::text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
declare
  v_email text; v_role text; v_admins int; v_yo uuid := auth.uid(); v_actor_email text; v_reason text;
begin
  if not ts_is_admin() then
    raise exception 'Solo un administrador puede borrar cuentas';
  end if;
  if p_user_id = v_yo then
    raise exception 'No podes borrar tu propia cuenta';
  end if;

  select email into v_email from auth.users where id = p_user_id;
  if v_email is null then
    raise exception 'La cuenta no existe';
  end if;

  if p_confirmacion is null or lower(btrim(p_confirmacion)) <> lower(v_email) then
    raise exception 'La confirmacion no coincide con el correo de la cuenta';
  end if;

  v_reason := coalesce(nullif(btrim(p_reason), ''), 'sin motivo indicado');
  if length(v_reason) < 5 then
    raise exception 'Escribi el motivo del borrado (minimo 5 caracteres)';
  end if;

  select role into v_role from ts_profiles where id = p_user_id;

  if v_role = 'admin' then
    select count(*) into v_admins from ts_profiles where role = 'admin';
    if v_admins <= 1 then
      raise exception 'No se puede borrar el ultimo administrador';
    end if;
  end if;

  select email into v_actor_email from auth.users where id = v_yo;

  insert into ts_admin_audit (actor_id, actor_email, action, target_id, target_email, reason, details)
  values (v_yo, v_actor_email, 'delete_account', p_user_id, v_email, v_reason,
          jsonb_build_object('rol', coalesce(v_role, 'cliente')));

  delete from ts_profiles where id = p_user_id;
  delete from auth.users where id = p_user_id;

  return jsonb_build_object('email', v_email, 'rol', coalesce(v_role, 'cliente'), 'motivo', v_reason);
end
$function$
;
CREATE OR REPLACE FUNCTION public.ts_admin_delete_promo(p_promo_id uuid, p_confirmacion text, p_reason text DEFAULT NULL::text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
declare v_promo ts_promos; v_usos int;
begin
  if not exists (select 1 from ts_profiles p where p.id = auth.uid() and p.role::text = 'admin') then
    raise exception 'Solo el administrador puede borrar promociones' using errcode = '42501';
  end if;

  select * into v_promo from ts_promos where id = p_promo_id;
  if not found then raise exception 'La promocion no existe'; end if;

  if upper(trim(coalesce(p_confirmacion,''))) <> upper(trim(v_promo.code)) then
    raise exception 'La confirmacion no coincide. Hay que escribir el codigo: %', v_promo.code;
  end if;

  select count(*) into v_usos from ts_promo_redemptions r where r.promo_id = p_promo_id;
  if v_usos > 0 then
    raise exception 'Esa promo ya tiene % uso(s). Pausala en vez de borrarla para no perder el historial', v_usos;
  end if;

  delete from ts_promo_redemptions where promo_id = p_promo_id;
  delete from ts_promo_products where promo_id = p_promo_id;
  delete from ts_promos where id = p_promo_id;

  insert into ts_admin_audit (actor_id, actor_email, action, target_email, reason, details)
  values (auth.uid(), (select email from ts_profiles where id = auth.uid()), 'delete_promo', v_promo.code,
          coalesce(nullif(trim(coalesce(p_reason,'')),''), 'Limpieza desde el panel'),
          jsonb_build_object('code', v_promo.code, 'kind', v_promo.kind, 'value', v_promo.discount_value));

  return jsonb_build_object('ok', true, 'code', v_promo.code);
end $function$
;
CREATE OR REPLACE FUNCTION public.ts_admin_incidents(p_scope text DEFAULT 'abiertos'::text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
begin
  if not ts_is_staff() then raise exception 'Solo el personal' using errcode='42501'; end if;
  return coalesce((
    select jsonb_agg(jsonb_build_object(
      'id', i.id, 'code', i.code, 'order_code', o.code, 'product_name', i.product_name,
      'sku', i.sku, 'severity', i.severity, 'description', i.description,
      'status', i.status, 'customer_action', i.customer_action,
      'compensation_mode', i.compensation_mode, 'discount_pct', i.discount_pct,
      'discount_amount', i.discount_amount, 'refund_amount', i.refund_amount,
      'coupon_code', i.coupon_code,
      'requires_approval', i.requires_approval, 'approval_reason', i.approval_reason,
      'customer', o.customer_name, 'phone', o.customer_phone,
      'courier', p.full_name, 'notes', i.notes,
      'units_damaged', i.units_damaged, 'liquidation_pct', i.liquidation_pct,
      'stock_hoy', pr.stock, 'kind', pr.product_kind, 'damaged_price', pr.damaged_price,
      'photos', i.notes, 'cash_paid_at', i.cash_paid_at,
      'expires_at', i.expires_at, 'offered_at', i.offered_at,
      'created_at', i.created_at, 'resolved_at', i.resolved_at,
      'group_id', i.group_id, 'phase', i.phase, 'area_responsable', i.area_responsable,
      'options', i.offer_snapshot) order by i.created_at desc)
    from ts_incidents i
    join ts_orders o on o.id = i.order_id
    left join ts_profiles p on p.id = i.reported_by
    left join ts_products pr on pr.id = i.product_id
    where case p_scope
      when 'abiertos' then i.status in ('reportado','esperando_datos','necesita_datos','autorizado','notificado','decidido','esperando_stock')
      when 'aprobacion' then i.status in ('reportado','esperando_datos','necesita_datos') and i.requires_approval
      when 'cerrados' then i.status in ('resuelto','anulado')
      when 'efectivo' then i.compensation_mode = 'efectivo' and i.cash_paid_at is null
      else true end
  ), '[]'::jsonb);
end $function$
;
CREATE OR REPLACE FUNCTION public.ts_admin_list_users()
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
begin
  if not ts_is_admin() then
    raise exception 'Solo el administrador puede ver los usuarios' using errcode = '42501';
  end if;
  return coalesce((
    select jsonb_agg(jsonb_build_object(
      'id', p.id, 'email', u.email, 'full_name', p.full_name, 'phone', p.phone,
      'role', p.role, 'active', p.active, 'scan_delivery', p.scan_delivery,
      'last_sign_in', u.last_sign_in_at, 'created_at', p.created_at,
      'phone_verified', p.phone_verified, 'must_change_password', p.must_change_password,
      'password_changed_at', p.password_changed_at, 'source', p.source,
      'nit', p.nit, 'nrc', p.nrc, 'dui', p.dui, 'address', p.address,
      'billing_name', p.billing_name,
      'referral_code', p.referral_code,
      'email_confirmed', u.email_confirmed_at is not null
    ) order by
      case p.role when 'admin' then 0 when 'operador' then 1 when 'transportista' then 2 else 3 end, p.created_at)
    from ts_profiles p join auth.users u on u.id = p.id
  ), '[]'::jsonb);
end $function$
;
CREATE OR REPLACE FUNCTION public.ts_admin_messages(p_limit integer DEFAULT 80, p_solo_pendientes boolean DEFAULT false)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
begin
  if not ts_is_staff() then
    raise exception 'Solo el personal ve la bandeja' using errcode = '42501';
  end if;

  return coalesce((
    select jsonb_agg(t)
    from (
      select m.id, m.kind, m.title, m.body, m.action, m.action_result,
             m.action_due_at, m.created_at,
             (m.read_at is not null) as leido,
             o.code as order_code, o.customer_name, o.customer_phone,
             p.email
      from ts_messages m
      left join ts_orders o on o.id = m.order_id
      left join ts_profiles p on p.id = m.user_id
      where (not p_solo_pendientes
             or (m.action is not null and m.action_result is null))
      order by m.created_at desc
      limit greatest(coalesce(p_limit, 80), 1)
    ) t
  ), '[]'::jsonb);
end $function$
;
CREATE OR REPLACE FUNCTION public.ts_admin_reagendas(p_scope text DEFAULT 'abiertas'::text)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
declare v jsonb;
begin
  if not ts_is_staff() then raise exception 'Solo el personal' using errcode='42501'; end if;
  select coalesce(jsonb_agg(x order by x->>'created_at' desc), '[]'::jsonb) into v from (
    select jsonb_build_object(
      'id', r.id, 'order_id', r.order_id, 'order_code', o.code,
      'product_name', r.product_name, 'qty', r.qty, 'status', r.status,
      'reason', r.reason, 'reschedules', r.reschedules,
      'qr_code', r.qr_code, 'issued_at', r.issued_at,
      'customer', coalesce(pr.full_name, u.email), 'phone', pr.phone,
      'payment_method', o.payment_method,
      'point_name', p.name, 'slot_date', s.slot_date,
      'slot_start', s.start_time, 'slot_end', s.end_time,
      'courier', (select email from auth.users where id = r.courier_id),
      'cancelled_at', r.cancelled_at, 'cancel_reason', r.cancel_reason,
      'created_at', r.created_at
    ) as x
    from ts_replacements r
    join ts_orders o on o.id = r.order_id
    left join auth.users u on u.id = r.user_id
    left join ts_profiles pr on pr.id = r.user_id
    left join ts_pickup_points p on p.id = r.point_id
    left join ts_delivery_slots s on s.id = r.slot_id
    where case p_scope
      when 'todas' then true
      when 'cerradas' then r.status in ('entregado','cancelado')
      else r.status in ('pendiente','agendado','en_preparacion')
    end
  ) t;
  return v;
end $function$
;
CREATE OR REPLACE FUNCTION public.ts_admin_refund_queue()
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
begin
  if not ts_is_staff() then
    raise exception 'Solo el personal ve los reembolsos' using errcode = '42501';
  end if;

  return coalesce((
    select jsonb_agg(t)
    from (
      select o.id, o.code, o.customer_name, o.total, o.refund_amount,
             o.refund_retained, o.payment_method, o.cancel_reason, o.cancelled_at,
             o.refund_status, o.refund_ref, o.refund_at
      from ts_orders o
      where o.refund_status = 'pendiente'
      order by o.cancelled_at desc nulls last
      limit 100
    ) t
  ), '[]'::jsonb);
end $function$
;
CREATE OR REPLACE FUNCTION public.ts_admin_replacement_status(p_id uuid, p_status text, p_reason text DEFAULT NULL::text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
declare r ts_replacements; v_email text;
begin
  if not ts_is_staff() then raise exception 'Solo el personal' using errcode = '42501'; end if;
  if p_status not in ('pendiente','agendado','en_preparacion','entregado','cancelado') then
    raise exception 'Estado no válido';
  end if;

  select * into r from ts_replacements where id = p_id for update;
  if not found then raise exception 'No encontrado'; end if;

  select email into v_email from auth.users where id = auth.uid();

  update ts_replacements
     set status = p_status,
         delivered_at = case when p_status = 'entregado' then now() else delivered_at end,
         updated_at = now()
   where id = p_id;

  insert into ts_admin_audit (actor_id, actor_email, action, target_id, target_email, reason, details)
  values (auth.uid(), v_email, 'replacement_' || p_status, r.order_id, r.product_name,
          coalesce(nullif(trim(coalesce(p_reason,'')),''), 'cambio de estado del reemplazo'),
          jsonb_build_object('replacement', p_id, 'from', r.status, 'to', p_status));

  return jsonb_build_object('ok', true, 'status', p_status);
end $function$
;
CREATE OR REPLACE FUNCTION public.ts_admin_replacements(p_scope text DEFAULT 'abiertos'::text)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
declare v jsonb;
begin
  if not ts_is_staff() then raise exception 'Solo el personal' using errcode='42501'; end if;
  select coalesce(jsonb_agg(x order by x->>'created_at'), '[]'::jsonb) into v from (
    select jsonb_build_object(
      'id', r.id, 'order_code', o.code, 'order_id', r.order_id,
      'product_name', r.product_name, 'qty', r.qty, 'status', r.status,
      'customer', coalesce(pr.full_name, u.email), 'phone', pr.phone,
      'point_name', p.name, 'slot_date', s.slot_date,
      'slot_start', s.start_time, 'slot_end', s.end_time,
      'scheduled_for', r.scheduled_for, 'created_at', r.created_at
    ) as x
    from ts_replacements r
    join ts_orders o on o.id = r.order_id
    left join auth.users u on u.id = r.user_id
    left join ts_profiles pr on pr.id = r.user_id
    left join ts_pickup_points p on p.id = r.point_id
    left join ts_delivery_slots s on s.id = r.slot_id
    where case when p_scope = 'todos' then true
               else r.status in ('pendiente','agendado','en_preparacion') end
  ) t;
  return v;
end $function$
;
CREATE OR REPLACE FUNCTION public.ts_admin_reset_password(p_user_id uuid, p_reason text, p_password text DEFAULT NULL::text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
declare v_pass text; v_email text; v_actor text;
begin
  if not ts_is_admin() then
    raise exception 'Solo el administrador puede restablecer contrasenas' using errcode = '42501';
  end if;
  if length(coalesce(trim(p_reason),'')) < 8 then
    raise exception 'Escribe el motivo del cambio (minimo 8 caracteres)';
  end if;

  select email into v_email from auth.users where id = p_user_id;
  if not found then raise exception 'Usuario no encontrado'; end if;

  v_pass := coalesce(nullif(trim(p_password),''),
                     substr(md5(random()::text || clock_timestamp()::text), 1, 12));
  if length(v_pass) < 8 then raise exception 'La contrasena debe tener al menos 8 caracteres'; end if;

  update auth.users
     set encrypted_password = extensions.crypt(v_pass, extensions.gen_salt('bf')), updated_at = now()
   where id = p_user_id;

  update ts_profiles set must_change_password = true, password_changed_at = now() where id = p_user_id;

  select email into v_actor from auth.users where id = auth.uid();
  insert into ts_admin_audit (actor_id, actor_email, action, target_id, target_email, reason, details)
  values (auth.uid(), v_actor, 'reset_password', p_user_id, v_email, trim(p_reason),
          jsonb_build_object('must_change', true, 'generated', p_password is null or trim(p_password) = ''));

  return jsonb_build_object('ok', true, 'password', v_pass, 'email', v_email);
end $function$
;
CREATE OR REPLACE FUNCTION public.ts_admin_set_scan_delivery(p_user_id uuid, p_enabled boolean)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
begin
  if not ts_is_admin() then
    raise exception 'Solo el administrador cambia permisos' using errcode = '42501';
  end if;
  update ts_profiles set scan_delivery = p_enabled where id = p_user_id;
  if not found then raise exception 'Usuario no encontrado'; end if;
  return jsonb_build_object('id', p_user_id, 'scan_delivery', p_enabled);
end $function$
;
CREATE OR REPLACE FUNCTION public.ts_admin_set_user_active(p_user_id uuid, p_active boolean)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
begin
  if not ts_is_admin() then
    raise exception 'Solo el administrador puede activar o desactivar cuentas' using errcode = '42501';
  end if;
  if p_user_id = auth.uid() and not p_active then
    raise exception 'No puedes desactivar tu propia cuenta';
  end if;

  update ts_profiles set active = p_active where id = p_user_id;
  if not found then raise exception 'Usuario no encontrado'; end if;

  -- 'infinity' rompe la consulta de GoTrue: se usa una fecha lejana válida.
  update auth.users
     set banned_until = case when p_active then null else (now() + interval '100 years') end
   where id = p_user_id;

  return jsonb_build_object('id', p_user_id, 'active', p_active);
end $function$
;
CREATE OR REPLACE FUNCTION public.ts_admin_set_user_role(p_user_id uuid, p_role ts_staff_role)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
declare
  v_admins int;
begin
  if not ts_is_admin() then
    raise exception 'Solo el administrador puede cambiar roles' using errcode = '42501';
  end if;
  if p_user_id = auth.uid() and p_role <> 'admin' then
    select count(*) into v_admins from ts_profiles where role = 'admin' and active;
    if v_admins <= 1 then
      raise exception 'No puedes quitarte el rol: eres el único administrador activo';
    end if;
  end if;
  update ts_profiles set role = p_role where id = p_user_id;
  if not found then raise exception 'Usuario no encontrado'; end if;
  return jsonb_build_object('id', p_user_id, 'role', p_role);
end $function$
;
CREATE OR REPLACE FUNCTION public.ts_admin_update_user(p_user_id uuid, p_full_name text, p_phone text, p_reason text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
declare v_email text; v_actor text; v_before ts_profiles;
begin
  if not ts_is_admin() then raise exception 'Solo el administrador edita usuarios' using errcode='42501'; end if;
  if length(coalesce(trim(p_reason),'')) < 8 then
    raise exception 'Escribe el motivo del cambio (minimo 8 caracteres)';
  end if;
  select * into v_before from ts_profiles where id = p_user_id;
  if not found then raise exception 'Usuario no encontrado'; end if;
  select email into v_email from auth.users where id = p_user_id;

  update ts_profiles set full_name = coalesce(nullif(trim(p_full_name),''), full_name),
                         phone = coalesce(nullif(trim(p_phone),''), phone)
   where id = p_user_id;

  select email into v_actor from auth.users where id = auth.uid();
  insert into ts_admin_audit (actor_id, actor_email, action, target_id, target_email, reason, details)
  values (auth.uid(), v_actor, 'edit_user', p_user_id, v_email, trim(p_reason),
          jsonb_build_object('antes', jsonb_build_object('full_name', v_before.full_name, 'phone', v_before.phone),
                             'despues', jsonb_build_object('full_name', coalesce(nullif(trim(p_full_name),''), v_before.full_name),
                                                           'phone', coalesce(nullif(trim(p_phone),''), v_before.phone))));
  return jsonb_build_object('ok', true);
end $function$
;
CREATE OR REPLACE FUNCTION public.ts_admin_wipe_orders(p_confirmacion text, p_reason text DEFAULT NULL::text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
declare v_orders int; v_items int; v_pagos int; v_ev int; v_actas int; v_mov int;
begin
  if not exists (select 1 from ts_profiles p where p.id = auth.uid() and p.role::text = 'admin') then
    raise exception 'Solo el administrador puede borrar pedidos' using errcode = '42501';
  end if;
  if upper(trim(coalesce(p_confirmacion,''))) <> 'BORRAR PEDIDOS' then
    raise exception 'La confirmacion no coincide. Hay que escribir: BORRAR PEDIDOS';
  end if;

  select count(*) into v_orders from ts_orders;

  with netos as (
    select m.product_id, sum(m.delta) as neto
    from ts_inventory_movements m
    join ts_orders o on o.id::text = m.order_id::text
    group by m.product_id having sum(m.delta) <> 0
  )
  update ts_products p set stock = coalesce(p.stock,0) - n.neto from netos n where p.id = n.product_id;

  delete from ts_delivery_proofs where order_id::text in (select id::text from ts_orders); get diagnostics v_actas = row_count;
  delete from ts_order_events   where order_id::text in (select id::text from ts_orders); get diagnostics v_ev = row_count;
  delete from ts_payments       where order_id::text in (select id::text from ts_orders); get diagnostics v_pagos = row_count;
  delete from ts_order_items    where order_id::text in (select id::text from ts_orders); get diagnostics v_items = row_count;
  delete from ts_inventory_movements where order_id::text in (select id::text from ts_orders); get diagnostics v_mov = row_count;
  delete from ts_orders where true;

  insert into ts_admin_audit (actor_id, actor_email, action, details, reason)
  values (auth.uid(), (select email from ts_profiles where id = auth.uid()), 'wipe_orders',
          jsonb_build_object('pedidos',v_orders,'items',v_items,'pagos',v_pagos,'eventos',v_ev,'actas',v_actas,'movimientos',v_mov),
          coalesce(nullif(trim(coalesce(p_reason,'')),''), 'Limpieza desde el panel'));

  return jsonb_build_object('pedidos',v_orders,'items',v_items,'pagos',v_pagos,'eventos',v_ev,'actas',v_actas,'movimientos',v_mov);
end $function$
;
CREATE OR REPLACE FUNCTION public.ts_admin_wipe_quotes(p_confirmacion text, p_reason text DEFAULT NULL::text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
declare v_q int; v_i int; v_r int;
begin
  if not exists (select 1 from ts_profiles p where p.id = auth.uid() and p.role::text = 'admin') then
    raise exception 'Solo el administrador puede borrar cotizaciones' using errcode = '42501';
  end if;
  if upper(trim(coalesce(p_confirmacion,''))) <> 'BORRAR COTIZACIONES' then
    raise exception 'La confirmacion no coincide. Hay que escribir: BORRAR COTIZACIONES';
  end if;

  select count(*) into v_q from ts_quotes;
  delete from ts_quote_items where quote_id::text in (select id::text from ts_quotes); get diagnostics v_i = row_count;
  delete from ts_quote_requests where quote_id::text in (select id::text from ts_quotes); get diagnostics v_r = row_count;
  delete from ts_quotes where true;

  insert into ts_admin_audit (actor_id, actor_email, action, details, reason)
  values (auth.uid(), (select email from ts_profiles where id = auth.uid()), 'wipe_quotes',
          jsonb_build_object('cotizaciones', v_q, 'items', v_i, 'solicitudes', v_r),
          coalesce(nullif(trim(coalesce(p_reason,'')),''), 'Limpieza desde el panel'));

  return jsonb_build_object('cotizaciones', v_q, 'items', v_i, 'solicitudes', v_r);
end $function$
;
CREATE OR REPLACE FUNCTION public.ts_apply_self_courier(p_order uuid)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
declare
  v_uid uuid := (ts_setting('delivery')->>'self_courier')::uuid;
begin
  if v_uid is null then return; end if;
  update ts_orders set courier_id = v_uid where id = p_order and courier_id is null;
end $function$
;
CREATE OR REPLACE FUNCTION public.ts_assert_slot_free(p_slot uuid, p_exclude_order uuid DEFAULT NULL::uuid)
 RETURNS ts_delivery_slots
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
declare
  v_slot ts_delivery_slots;
  v_punto uuid;
  v_bloque text;
  v_esperado uuid;
  v_name text;
begin
  select * into v_slot from ts_delivery_slots where id = p_slot;
  if not found then raise exception 'Esa franja de entrega no existe'; end if;

  -- El primero que agenda ese dia fija la orientacion de la jornada:
  -- su punto atiende su franja, y la otra franja atiende el otro punto.
  select o.pickup_point_id, ts_slot_block(s.start_time)
    into v_punto, v_bloque
  from ts_orders o
  join ts_delivery_slots s on s.id = o.slot_id
  where s.slot_date = v_slot.slot_date
    and o.status not in ('cancelado','reembolsado')
    and o.pickup_point_id is not null
    and (p_exclude_order is null or o.id <> p_exclude_order)
  order by o.created_at
  limit 1;

  if v_punto is not null then
    if ts_slot_block(v_slot.start_time) = v_bloque then
      v_esperado := v_punto;
    else
      select p.id into v_esperado from ts_pickup_points p
       where p.active and p.id <> v_punto order by p.name limit 1;
    end if;

    if v_esperado is not null and v_esperado <> v_slot.point_id then
      select name into v_name from ts_pickup_points where id = v_esperado;
      raise exception 'Ese día ya está armado: el primer pedido fijó el punto de cada franja. Para %. Elegí ese punto u otro día.', v_name
        using errcode = '23514';
    end if;
  end if;

  return v_slot;
end $function$
;
CREATE OR REPLACE FUNCTION public.ts_assign_courier(p_order_id uuid, p_courier_id uuid)
 RETURNS ts_orders
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
declare v_order ts_orders; v_name text;
begin
  if not ts_is_staff() then
    raise exception 'Solo el personal puede asignar repartidor' using errcode = '42501';
  end if;

  select * into v_order from ts_orders where id = p_order_id for update;
  if not found then raise exception 'Pedido no encontrado'; end if;
  if v_order.status not in ('pagado','en_preparacion','listo','en_ruta') then
    raise exception 'Solo se asigna repartidor a pedidos pagados, en preparación, listos o en ruta';
  end if;

  if p_courier_id is null then
    update ts_orders set courier_id = null where id = p_order_id returning * into v_order;
    insert into ts_order_events (order_id, from_status, to_status, note, user_id)
    values (p_order_id, v_order.status, v_order.status, 'Repartidor removido', auth.uid());
    return v_order;
  end if;

  select full_name into v_name from ts_profiles
   where id = p_courier_id and role = 'transportista' and active;
  if v_name is null then raise exception 'Ese usuario no es un transportista activo'; end if;

  update ts_orders set courier_id = p_courier_id where id = p_order_id returning * into v_order;
  insert into ts_order_events (order_id, from_status, to_status, note, user_id)
  values (p_order_id, v_order.status, v_order.status, 'Asignado a ' || v_name, auth.uid());
  return v_order;
end $function$
;
CREATE OR REPLACE FUNCTION public.ts_backup_finish(p_id bigint, p_ok boolean, p_tables integer DEFAULT NULL::integer, p_rows integer DEFAULT NULL::integer, p_bytes bigint DEFAULT NULL::bigint, p_file text DEFAULT NULL::text, p_file_id text DEFAULT NULL::text, p_link text DEFAULT NULL::text, p_error text DEFAULT NULL::text)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
begin
  update ts_backup_runs set finished_at = now(),
    status = case when p_ok then 'ok' else 'error' end,
    tables_count = p_tables, rows_count = p_rows, bytes = p_bytes,
    file_name = p_file, drive_file_id = p_file_id, drive_link = p_link, error = left(p_error, 500)
   where id = p_id;
  update ts_backup_config set last_run_at = now(),
    last_status = case when p_ok then 'ok' else 'error' end,
    last_error = case when p_ok then null else left(p_error,500) end,
    updated_at = now()
   where id = 1;
end $function$
;
CREATE OR REPLACE FUNCTION public.ts_backup_start(p_trigger text DEFAULT 'manual'::text)
 RETURNS bigint
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
declare v_id bigint;
begin
  insert into ts_backup_runs (trigger, created_by) values (coalesce(p_trigger,'manual'), auth.uid()) returning id into v_id;
  return v_id;
end $function$
;
CREATE OR REPLACE FUNCTION public.ts_book_slot(p_order_id uuid, p_slot_id uuid, p_point_id uuid, p_token uuid DEFAULT NULL::uuid)
 RETURNS ts_orders
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
declare
  v_order ts_orders;
  v_slot ts_delivery_slots;
begin
  select * into v_order from ts_orders where id = p_order_id for update;
  if not found then raise exception 'Pedido no encontrado'; end if;

  if not (ts_is_staff() or v_order.user_id = auth.uid()
          or (p_token is not null and p_token = v_order.pickup_token)) then
    raise exception 'No autorizado para cambiar esa cita' using errcode = '42501';
  end if;
  if v_order.status in ('entregado','cancelado','reembolsado') then
    raise exception 'Ese pedido ya está cerrado';
  end if;

  -- valida existencia, cupo libre y la regla del punto (excluyendo este pedido)
  v_slot := ts_assert_slot_free(p_slot_id, p_order_id);

  select * into v_slot from ts_delivery_slots where id = p_slot_id for update;
  if v_slot.booked >= v_slot.capacity then
    raise exception 'Esa franja ya se ocupó, elige otra';
  end if;

  if v_order.slot_id is not null and v_order.slot_id <> p_slot_id then
    update ts_delivery_slots set booked = greatest(booked - 1, 0) where id = v_order.slot_id;
  end if;
  if v_order.slot_id is distinct from p_slot_id then
    update ts_delivery_slots set booked = booked + 1 where id = p_slot_id;
  end if;

  update ts_orders set
    slot_id = p_slot_id,
    pickup_point_id = v_slot.point_id,
    fulfillment = 'retiro',
    pickup_confirmed_at = null,
    status = case when status = 'no_show' then 'listo'::ts_order_status else status end,
    reschedule_count = case when status = 'no_show' then reschedule_count + 1 else reschedule_count end,
    updated_at = now()
  where id = p_order_id returning * into v_order;

  perform ts_apply_self_courier(v_order.id);

  insert into ts_order_events (order_id, from_status, to_status, note, user_id)
  values (p_order_id, v_order.status, v_order.status,
          'Cita: ' || v_slot.slot_date || ' ' || to_char(v_slot.start_time, 'HH24:MI'), auth.uid());

  return v_order;
end $function$
;
CREATE OR REPLACE FUNCTION public.ts_calendar(p_from date, p_to date)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
begin
  if not ts_is_staff() then
    raise exception 'Solo el personal ve el calendario' using errcode = '42501';
  end if;
  return coalesce((
    select jsonb_agg(jsonb_build_object(
      'order_id', o.id, 'code', o.code, 'status', o.status,
      'customer', o.customer_name, 'phone', o.customer_phone,
      'total', o.total, 'confirmed', o.pickup_confirmed_at is not null,
      'date', s.slot_date, 'start', to_char(s.start_time,'HH24:MI'),
      'end', to_char(s.end_time,'HH24:MI'),
      'block', ts_slot_block(s.start_time),
      'point', pp.name, 'point_id', pp.id, 'rank', ts_route_rank(pp.id),
      'token', o.pickup_token, 'slot_id', s.id,
      'no_show_count', o.no_show_count)
      order by s.slot_date, ts_route_rank(pp.id), s.start_time)
    from ts_orders o
    join ts_delivery_slots s on s.id = o.slot_id
    join ts_pickup_points pp on pp.id = o.pickup_point_id
    where s.slot_date between p_from and p_to
      and o.status not in ('cancelado','reembolsado')
  ), '[]'::jsonb);
end $function$
;
CREATE OR REPLACE FUNCTION public.ts_calendar_slots(p_from date, p_to date)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
begin
  if not ts_is_staff() then
    raise exception 'Solo el personal ve el calendario' using errcode = '42501';
  end if;
  perform ts_generate_slots(35);
  return coalesce((
    select jsonb_agg(jsonb_build_object(
      'id', s.id, 'date', s.slot_date, 'start', to_char(s.start_time,'HH24:MI'),
      'end', to_char(s.end_time,'HH24:MI'), 'point', p.name,
      'point_id', p.id, 'free', s.capacity - s.booked)
      order by s.slot_date, p.sort, s.start_time)
    from ts_delivery_slots s
    join ts_pickup_points p on p.id = s.point_id
    where s.slot_date between p_from and p_to and p.active
  ), '[]'::jsonb);
end $function$
;
CREATE OR REPLACE FUNCTION public.ts_cancel_no_show(p_order_id uuid)
 RETURNS ts_orders
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
declare
  v_order ts_orders;
  v_ret numeric(10,2);
  v_item record;
begin
  if not ts_is_staff() then
    raise exception 'Solo el personal cancela por inasistencia' using errcode = '42501';
  end if;
  select * into v_order from ts_orders where id = p_order_id for update;
  if not found then raise exception 'Pedido no encontrado'; end if;
  if v_order.status <> 'no_show' then
    raise exception 'Solo se cancela un pedido marcado como inasistencia';
  end if;

  v_ret := round(coalesce(v_order.total,0) * 0.20, 2);

  for v_item in select * from ts_order_items where order_id = v_order.id loop
    update ts_products set stock = stock + v_item.qty where id = v_item.product_id;
    insert into ts_inventory_movements (product_id, delta, reason, order_id, note, user_id)
    values (v_item.product_id, v_item.qty, 'cancelacion', v_order.id,
            'Cancelación por inasistencia ' || v_order.code, auth.uid());
  end loop;

  update ts_orders set status = 'cancelado', cancelled_at = now(),
                       refund_retained = v_ret, updated_at = now()
   where id = p_order_id returning * into v_order;

  insert into ts_order_events (order_id, from_status, to_status, note, user_id)
  values (p_order_id, 'no_show', 'cancelado',
          'Cancelado por segunda inasistencia · retención 20% (' || v_ret || ')', auth.uid());

  return v_order;
end $function$
;
CREATE OR REPLACE FUNCTION public.ts_cancel_replacement(p_id uuid, p_reason text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
declare r ts_replacements; v_slot uuid; v_motivo text;
begin
  -- auth.uid() nulo = llamada del sistema (cron de inasistencias)
  if auth.uid() is not null and not ts_is_staff() then
    raise exception 'Solo el personal' using errcode='42501';
  end if;
  select * into r from ts_replacements where id = p_id for update;
  if not found then raise exception 'No encontrado'; end if;
  if r.status = 'cancelado' then return jsonb_build_object('ok', true, 'mensaje', 'Ya estaba cancelado'); end if;
  if r.status = 'entregado' then raise exception 'Ya se entregó: no se puede cancelar'; end if;

  v_motivo := coalesce(nullif(trim(coalesce(p_reason,'')),''), 'cancelado por el negocio');
  v_slot := r.slot_id;
  if v_slot is not null then
    update ts_delivery_slots set booked = greatest(coalesce(booked,0) - 1, 0) where id = v_slot;
  end if;

  if r.product_id is not null and coalesce(r.qty,0) > 0 then
    update ts_products set stock = coalesce(stock,0) + r.qty where id = r.product_id;
  end if;

  update ts_replacements
     set status = 'cancelado', cancelled_at = now(), cancel_reason = v_motivo, updated_at = now()
   where id = p_id;

  insert into ts_order_events (order_id, note, user_id)
  values (r.order_id,
     'Reemplazo cancelado · ' || coalesce(r.product_name,'producto') || ' · ' || v_motivo || ' · stock devuelto',
     auth.uid());

  return jsonb_build_object('ok', true, 'mensaje', 'Reemplazo cancelado y stock devuelto');
end $function$
;
CREATE OR REPLACE FUNCTION public.ts_case_close(p_case_id uuid, p_code text, p_notes text, p_satisfaction smallint DEFAULT NULL::smallint)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
begin
  if not ts_is_manager() then raise exception 'Solo el personal cierra casos' using errcode='42501'; end if;
  if coalesce(trim(p_code),'') = '' then raise exception 'Elige el tipo de solucion'; end if;
  if length(coalesce(trim(p_notes),'')) < 10 then
    raise exception 'Escribe que se hizo para resolverlo (minimo 10 caracteres)';
  end if;
  update ts_cases set status = 'cerrado', resolution_code = p_code, resolution_notes = trim(p_notes),
         satisfaction = p_satisfaction, resolved_at = coalesce(resolved_at, now()),
         closed_at = now(), updated_at = now()
   where id = p_case_id;
  if not found then raise exception 'Caso no encontrado'; end if;
  insert into ts_case_events (case_id, actor_id, action, note) values (p_case_id, auth.uid(), 'cerrado', p_code || ': ' || trim(p_notes));
end $function$
;
CREATE OR REPLACE FUNCTION public.ts_case_list(p_status text DEFAULT NULL::text, p_limit integer DEFAULT 100)
 RETURNS SETOF ts_cases
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
  select * from ts_cases
   where (ts_is_manager() or user_id = auth.uid())
     and (p_status is null or status = p_status)
   order by case when status in ('nuevo','escalado') then 0 when status in ('en_proceso','esperando_cliente') then 1 else 2 end,
            created_at desc
   limit greatest(1, least(coalesce(p_limit,100), 500));
$function$
;
CREATE OR REPLACE FUNCTION public.ts_case_open(p jsonb)
 RETURNS ts_cases
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
declare
  v ts_cases; v_code text; v_prio text; v_h1 int; v_h2 int; v_recent int;
  v_phone text; v_email text;
begin
  if coalesce(trim(p->>'subject'),'') = '' then raise exception 'Escribe el asunto del caso'; end if;
  if coalesce(trim(p->>'contact_name'),'') = '' then raise exception 'Falta el nombre de la persona'; end if;

  v_phone := nullif(trim(coalesce(p->>'contact_phone','')), '');
  v_email := nullif(trim(coalesce(p->>'contact_email','')), '');
  if v_phone is null and v_email is null then
    raise exception 'Deja un telefono o un correo para responder';
  end if;

  if not ts_is_manager() then
    select count(*) into v_recent from ts_cases
     where created_at > now() - interval '1 day'
       and ((v_phone is not null and contact_phone = v_phone) or (v_email is not null and contact_email = v_email));
    if v_recent >= 3 then
      raise exception 'Ya hay 3 casos abiertos hoy con este contacto. Revisa tu correo o espera la respuesta.';
    end if;
  end if;

  v_prio := coalesce(nullif(p->>'priority',''), 'normal');
  v_h1 := case v_prio when 'urgente' then 4 when 'alta' then 8 else 24 end;
  v_h2 := case v_prio when 'urgente' then 24 when 'alta' then 48 else 72 end;
  v_code := 'ATC-' || lpad(nextval('ts_case_seq')::text, 5, '0');

  insert into ts_cases (code, user_id, contact_name, contact_phone, contact_email, channel, category,
                        subject, priority, status, assigned_to, order_id, due_first, due_resolve, created_by)
  values (v_code, auth.uid(), trim(p->>'contact_name'), v_phone, v_email,
          coalesce(nullif(p->>'channel',''), 'whatsapp'),
          coalesce(nullif(p->>'category',''), 'otro'),
          trim(p->>'subject'), v_prio, 'nuevo',
          case when ts_is_manager() then auth.uid() end,
          nullif(p->>'order_id','')::uuid,
          now() + (v_h1 || ' hours')::interval, now() + (v_h2 || ' hours')::interval,
          auth.uid())
  returning * into v;

  insert into ts_case_messages (case_id, direction, channel, author_id, author_name, body)
  values (v.id, 'cliente', v.channel, auth.uid(), v.contact_name, coalesce(nullif(trim(p->>'message'),''), v.subject));

  insert into ts_case_events (case_id, actor_id, action, note)
  values (v.id, auth.uid(), 'creado', 'Caso abierto por ' || coalesce(v.channel,'whatsapp'));

  return v;
end $function$
;
CREATE OR REPLACE FUNCTION public.ts_case_reply(p_case_id uuid, p_body text, p_direction text DEFAULT 'agente'::text)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
declare v ts_cases;
begin
  select * into v from ts_cases where id = p_case_id;
  if not found then raise exception 'Caso no encontrado'; end if;
  if p_direction = 'agente' and not ts_is_manager() then
    raise exception 'Solo el personal responde como agente' using errcode='42501';
  end if;
  if p_direction = 'cliente' and not (ts_is_manager() or v.user_id = auth.uid()) then
    raise exception 'No puedes escribir en este caso' using errcode='42501';
  end if;
  if coalesce(trim(p_body),'') = '' then raise exception 'Escribe la respuesta'; end if;

  insert into ts_case_messages (case_id, direction, channel, author_id, body)
  values (p_case_id, p_direction, 'panel', auth.uid(), trim(p_body));

  if p_direction = 'agente' then
    update ts_cases set first_response_at = coalesce(first_response_at, now()),
                        status = case when status = 'nuevo' then 'en_proceso' else status end,
                        updated_at = now()
     where id = p_case_id;
    insert into ts_case_events (case_id, actor_id, action) values (p_case_id, auth.uid(), 'respuesta_agente');
  else
    update ts_cases set status = case when status = 'esperando_cliente' then 'en_proceso' else status end,
                        updated_at = now()
     where id = p_case_id;
    insert into ts_case_events (case_id, actor_id, action) values (p_case_id, auth.uid(), 'respuesta_cliente');
  end if;
end $function$
;
CREATE OR REPLACE FUNCTION public.ts_case_set_status(p_case_id uuid, p_status text, p_note text DEFAULT NULL::text)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
begin
  if not ts_is_manager() then raise exception 'Solo el personal cambia el estado' using errcode='42501'; end if;
  if p_status not in ('nuevo','en_proceso','esperando_cliente','escalado','resuelto','cerrado') then
    raise exception 'Estado no valido';
  end if;
  update ts_cases set status = p_status, updated_at = now(),
         resolved_at = case when p_status = 'resuelto' then now() else resolved_at end
   where id = p_case_id;
  if not found then raise exception 'Caso no encontrado'; end if;
  insert into ts_case_events (case_id, actor_id, action, note) values (p_case_id, auth.uid(), 'estado_' || p_status, p_note);
end $function$
;
CREATE OR REPLACE FUNCTION public.ts_cash_close(p_counted numeric, p_breakdown jsonb DEFAULT NULL::jsonb, p_notes text DEFAULT NULL::text)
 RETURNS ts_cash_sessions
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
declare
  v_s ts_cash_sessions;
  v_expected numeric(10,2);
begin
  if not ts_is_staff() then
    raise exception 'Solo el personal cierra caja' using errcode = '42501';
  end if;
  if p_counted is null or p_counted < 0 then raise exception 'El efectivo contado no puede ser negativo'; end if;

  select * into v_s from ts_cash_sessions where opened_by = auth.uid() and status = 'abierta' for update;
  if not found then raise exception 'No tienes una caja abierta'; end if;

  v_expected := (ts_cash_summary(v_s.id) ->> 'expected')::numeric;

  update ts_cash_sessions set
    status = 'cerrada',
    closed_by = auth.uid(),
    closed_at = now(),
    counted_amount = round(p_counted, 2),
    expected_amount = v_expected,
    difference = round(p_counted - v_expected, 2),
    counted_breakdown = p_breakdown,
    notes = coalesce(p_notes, notes)
  where id = v_s.id
  returning * into v_s;

  return v_s;
end $function$
;
CREATE OR REPLACE FUNCTION public.ts_cash_current()
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
declare
  v_s ts_cash_sessions;
begin
  if not ts_is_staff() then
    raise exception 'Solo el personal ve la caja' using errcode = '42501';
  end if;

  select * into v_s from ts_cash_sessions where opened_by = auth.uid() and status = 'abierta';
  if not found then return null; end if;

  return jsonb_build_object('session', to_jsonb(v_s), 'summary', ts_cash_summary(v_s.id),
    'orders', coalesce((select jsonb_agg(jsonb_build_object(
        'code', o.code, 'total', o.total, 'created_at', o.paid_at, 'customer_name', o.customer_name,
        'provider', (select p.provider from ts_payments p where p.order_id = o.id and p.status = 'aprobado' order by p.created_at desc limit 1))
        order by o.paid_at desc)
      from ts_orders o where o.cash_session_id = v_s.id and o.status not in ('cancelado','reembolsado')), '[]'::jsonb),
    'movements', coalesce((select jsonb_agg(jsonb_build_object(
        'id', m.id, 'kind', m.kind, 'amount', m.amount, 'reason', m.reason, 'created_at', m.created_at)
        order by m.created_at desc)
      from ts_cash_movements m where m.session_id = v_s.id), '[]'::jsonb));
end $function$
;
CREATE OR REPLACE FUNCTION public.ts_cash_detail(p_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
declare
  v_s ts_cash_sessions;
begin
  if not ts_is_staff() then
    raise exception 'Solo el personal ve la caja' using errcode = '42501';
  end if;
  select * into v_s from ts_cash_sessions where id = p_id;
  if not found then raise exception 'Turno no encontrado'; end if;
  if not (ts_is_admin() or v_s.opened_by = auth.uid()) then
    raise exception 'Ese turno no es tuyo' using errcode = '42501';
  end if;
  return jsonb_build_object('session', to_jsonb(v_s), 'summary', ts_cash_summary(v_s.id),
    'orders', coalesce((select jsonb_agg(jsonb_build_object('code', o.code, 'total', o.total, 'created_at', o.paid_at,
        'customer_name', o.customer_name, 'status', o.status,
        'provider', (select p.provider from ts_payments p where p.order_id = o.id and p.status = 'aprobado' order by p.created_at desc limit 1))
        order by o.paid_at desc)
      from ts_orders o where o.cash_session_id = v_s.id), '[]'::jsonb),
    'movements', coalesce((select jsonb_agg(jsonb_build_object('kind', m.kind, 'amount', m.amount, 'reason', m.reason, 'created_at', m.created_at)
        order by m.created_at)
      from ts_cash_movements m where m.session_id = v_s.id), '[]'::jsonb));
end $function$
;
CREATE OR REPLACE FUNCTION public.ts_cash_list(p_limit integer DEFAULT 30)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
begin
  if not ts_is_staff() then
    raise exception 'Solo el personal ve el historial de caja' using errcode = '42501';
  end if;
  return coalesce((
    select jsonb_agg(t.row_obj order by t.opened_at desc)
    from (
      select jsonb_build_object(
        'id', s.id, 'code', s.code, 'status', s.status,
        'opened_at', s.opened_at, 'closed_at', s.closed_at,
        'opening_amount', s.opening_amount, 'counted_amount', s.counted_amount,
        'expected_amount', s.expected_amount, 'difference', s.difference,
        'notes', s.notes,
        'opened_by_name', (select p.full_name from ts_profiles p where p.id = s.opened_by),
        'sales_total', (ts_cash_summary(s.id) ->> 'sales_total')::numeric
      ) as row_obj, s.opened_at
      from ts_cash_sessions s
      where ts_is_admin() or s.opened_by = auth.uid()
      order by s.opened_at desc
      limit p_limit
    ) t
  ), '[]'::jsonb);
end $function$
;
CREATE OR REPLACE FUNCTION public.ts_cash_movement(p_kind text, p_amount numeric, p_reason text DEFAULT NULL::text)
 RETURNS ts_cash_movements
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
declare
  v_s ts_cash_sessions;
  v_m ts_cash_movements;
begin
  if not ts_is_staff() then
    raise exception 'Solo el personal registra movimientos de caja' using errcode = '42501';
  end if;
  if p_kind not in ('ingreso','egreso','retiro') then raise exception 'Tipo de movimiento inválido'; end if;
  if p_amount is null or p_amount <= 0 then raise exception 'El monto debe ser mayor que cero'; end if;

  select * into v_s from ts_cash_sessions where opened_by = auth.uid() and status = 'abierta';
  if not found then raise exception 'No tienes una caja abierta'; end if;

  insert into ts_cash_movements (session_id, kind, amount, reason, user_id)
  values (v_s.id, p_kind, round(p_amount, 2), p_reason, auth.uid())
  returning * into v_m;
  return v_m;
end $function$
;
CREATE OR REPLACE FUNCTION public.ts_cash_open(p_opening numeric DEFAULT 0, p_notes text DEFAULT NULL::text)
 RETURNS ts_cash_sessions
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
declare
  v_s ts_cash_sessions;
begin
  if not ts_is_staff() then
    raise exception 'Solo el personal abre caja' using errcode = '42501';
  end if;
  if p_opening is null or p_opening < 0 then raise exception 'El fondo inicial no puede ser negativo'; end if;
  if exists (select 1 from ts_cash_sessions where opened_by = auth.uid() and status = 'abierta') then
    raise exception 'Ya tienes una caja abierta. Ciérrala antes de abrir otra.';
  end if;

  insert into ts_cash_sessions (code, opened_by, opening_amount, notes)
  values ('CJ-' || lpad(nextval('ts_cash_seq')::text, 5, '0'), auth.uid(), p_opening, p_notes)
  returning * into v_s;
  return v_s;
end $function$
;
CREATE OR REPLACE FUNCTION public.ts_cash_summary(p_session uuid)
 RETURNS jsonb
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
  with s as (select * from ts_cash_sessions where id = p_session),
  orders as (
    select o.* from ts_orders o
    where o.cash_session_id = p_session
      and o.status not in ('cancelado','reembolsado')
  ),
  pays as (
    select p.provider, sum(p.amount) as amount
    from ts_payments p join orders o on o.id = p.order_id
    where p.status = 'aprobado'
    group by p.provider
  ),
  mov as (
    select kind, sum(amount) as amount from ts_cash_movements where session_id = p_session group by kind
  )
  select jsonb_build_object(
    'sales_count', (select count(*) from orders),
    'sales_total', coalesce((select sum(total) from orders), 0),
    'cash_sales', coalesce((select amount from pays where provider = 'efectivo'), 0),
    'other_sales', coalesce((select sum(amount) from pays where provider <> 'efectivo'), 0),
    'by_provider', coalesce((select jsonb_object_agg(provider, amount) from pays), '{}'::jsonb),
    'ingresos', coalesce((select amount from mov where kind = 'ingreso'), 0),
    'egresos', coalesce((select amount from mov where kind = 'egreso'), 0),
    'retiros', coalesce((select amount from mov where kind = 'retiro'), 0),
    'expected', (select round(opening_amount
                      + coalesce((select amount from pays where provider = 'efectivo'), 0)
                      + coalesce((select amount from mov where kind = 'ingreso'), 0)
                      - coalesce((select amount from mov where kind = 'egreso'), 0)
                      - coalesce((select amount from mov where kind = 'retiro'), 0), 2) from s)
  );
$function$
;
CREATE OR REPLACE FUNCTION public.ts_chat_area_for_role(p_role text)
 RETURNS text
 LANGUAGE sql
 IMMUTABLE
AS $function$
  select case p_role
    when 'admin' then 'gerencia'
    when 'operador' then 'bodega'
    when 'transportista' then 'transporte'
    when 'cajero' then 'ventas'
    when 'vendedor' then 'ventas'
    else null end;
$function$
;
CREATE OR REPLACE FUNCTION public.ts_chat_bootstrap()
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
declare v_role text; v_area text; v_id uuid; r record;
begin
  if auth.uid() is null then raise exception 'Hay que iniciar sesión' using errcode='42501'; end if;

  insert into ts_conversations (kind, title, area)
  select 'area', initcap(a), a from unnest(array['gerencia','bodega','transporte','ventas']) a
  on conflict do nothing;

  select role into v_role from ts_profiles where id = auth.uid();
  v_area := ts_chat_area_for_role(v_role);

  for v_id in select id from ts_conversations where kind='area' and (area = v_area or v_role = 'admin')
  loop
    insert into ts_conversation_members (conversation_id, user_id) values (v_id, auth.uid()) on conflict do nothing;
  end loop;

  -- el cliente ve una conversación por cada pedido suyo reciente
  if v_role = 'cliente' then
    for r in select id, code, courier_id from ts_orders
              where user_id = auth.uid() and status not in ('cancelado','reembolsado')
              order by code desc limit 5
    loop
      insert into ts_conversations (kind, title, order_id, created_by)
      values ('pedido', 'Pedido ' || r.code, r.id, auth.uid()) on conflict do nothing;
      select id into v_id from ts_conversations where kind='pedido' and order_id = r.id;
      insert into ts_conversation_members (conversation_id, user_id) values (v_id, auth.uid()) on conflict do nothing;
      if r.courier_id is not null then
        insert into ts_conversation_members (conversation_id, user_id) values (v_id, r.courier_id) on conflict do nothing;
      end if;
    end loop;
  end if;

  return ts_chat_list();
end $function$
;
CREATE OR REPLACE FUNCTION public.ts_chat_contactos()
 RETURNS jsonb
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
  select coalesce(jsonb_agg(jsonb_build_object('id', id, 'nombre', full_name, 'rol', role)
         order by full_name), '[]'::jsonb)
  from ts_profiles
  where id <> auth.uid()
    and role in ('admin','operador','cajero','vendedor','transportista');
$function$
;
CREATE OR REPLACE FUNCTION public.ts_chat_folder_conv(p_name text)
 RETURNS uuid
 LANGUAGE sql
 IMMUTABLE
AS $function$
  select case when (storage.foldername(p_name))[1] ~ '^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}'
              then ((storage.foldername(p_name))[1])::uuid else null end;
$function$
;
CREATE OR REPLACE FUNCTION public.ts_chat_list()
 RETURNS jsonb
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
  select coalesce(jsonb_agg(x order by x->>'last_message_at' desc), '[]'::jsonb) from (
    select jsonb_build_object(
      'id', c.id, 'kind', c.kind, 'title', c.title, 'area', c.area, 'order_id', c.order_id,
      'last_message_at', c.last_message_at,
      'unread', (select count(*) from ts_chat_messages m
                  where m.conversation_id = c.id and m.deleted_at is null
                    and m.created_at > mem.last_read_at
                    and m.author_id is distinct from auth.uid()),
      'last', (select jsonb_build_object('body', m.body, 'kind', m.kind, 'at', m.created_at,
                                         'author', (select p.full_name from ts_profiles p where p.id = m.author_id))
                 from ts_chat_messages m where m.conversation_id = c.id and m.deleted_at is null
                 order by m.created_at desc limit 1)
    ) as x
    from ts_conversations c
    join ts_conversation_members mem on mem.conversation_id = c.id and mem.user_id = auth.uid()
    where c.archived_at is null
  ) s;
$function$
;
CREATE OR REPLACE FUNCTION public.ts_chat_messages(p_conv uuid, p_before timestamp with time zone DEFAULT NULL::timestamp with time zone, p_limit integer DEFAULT 60)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
begin
  if not ts_is_member(p_conv) then raise exception 'No participás de esa conversación' using errcode='42501'; end if;
  return coalesce((
    select jsonb_agg(t order by t->>'created_at')
    from (
      select jsonb_build_object('id', m.id, 'body', m.body, 'kind', m.kind,
               'attachment_path', m.attachment_path, 'reply_to', m.reply_to,
               'created_at', m.created_at, 'author_id', m.author_id, 'deleted_at', m.deleted_at,
               'author', p.full_name, 'rol', p.role) as t
      from ts_chat_messages m
      left join ts_profiles p on p.id = m.author_id
      where m.conversation_id = p_conv
        and (p_before is null or m.created_at < p_before)
      order by m.created_at desc limit least(coalesce(p_limit,60), 200)
    ) s
  ), '[]'::jsonb);
end $function$
;
CREATE OR REPLACE FUNCTION public.ts_chat_open_direct(p_user uuid)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
declare v_id uuid; v_me uuid := auth.uid(); v_titulo text; v_key text;
begin
  if v_me is null then raise exception 'Hay que iniciar sesión' using errcode='42501'; end if;
  if p_user = v_me then raise exception 'No podés escribirte a vos mismo'; end if;
  if not ts_is_staff() then raise exception 'Solo el personal abre chats directos' using errcode='42501'; end if;
  if not exists (select 1 from ts_profiles where id = p_user) then raise exception 'Esa persona no existe'; end if;

  -- clave determinista: una sola conversación por pareja
  v_key := least(v_me::text, p_user::text) || ':' || greatest(v_me::text, p_user::text);

  select id into v_id from ts_conversations where kind = 'directo' and dm_key = v_key;

  if v_id is null then
    select string_agg(full_name, ' · ' order by full_name) into v_titulo
      from ts_profiles where id in (v_me, p_user);
    insert into ts_conversations (kind, title, created_by, dm_key)
    values ('directo', coalesce(v_titulo, 'Directo'), v_me, v_key)
    on conflict do nothing
    returning id into v_id;
    if v_id is null then
      select id into v_id from ts_conversations where kind = 'directo' and dm_key = v_key;
    end if;
  end if;

  insert into ts_conversation_members (conversation_id, user_id)
  values (v_id, v_me), (v_id, p_user) on conflict do nothing;

  return v_id;
end $function$
;
CREATE OR REPLACE FUNCTION public.ts_chat_open_order(p_order uuid)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
declare v_ord ts_orders; v_id uuid;
begin
  select * into v_ord from ts_orders where id = p_order;
  if not found then raise exception 'Pedido no encontrado'; end if;
  if not (ts_is_staff() or v_ord.user_id = auth.uid() or v_ord.courier_id = auth.uid()) then
    raise exception 'No autorizado' using errcode='42501';
  end if;

  select id into v_id from ts_conversations where kind = 'pedido' and order_id = p_order;
  if v_id is null then
    insert into ts_conversations (kind, title, order_id, created_by)
    values ('pedido', 'Pedido ' || v_ord.code, p_order, auth.uid()) returning id into v_id;
  end if;

  if v_ord.user_id is not null then
    insert into ts_conversation_members (conversation_id, user_id) values (v_id, v_ord.user_id)
    on conflict do nothing;
  end if;
  if v_ord.courier_id is not null then
    insert into ts_conversation_members (conversation_id, user_id) values (v_id, v_ord.courier_id)
    on conflict do nothing;
  end if;
  insert into ts_conversation_members (conversation_id, user_id) values (v_id, auth.uid())
  on conflict do nothing;

  return v_id;
end $function$
;
CREATE OR REPLACE FUNCTION public.ts_chat_read(p_conv uuid)
 RETURNS void
 LANGUAGE sql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
  update ts_conversation_members set last_read_at = now()
   where conversation_id = p_conv and user_id = auth.uid();
$function$
;
CREATE OR REPLACE FUNCTION public.ts_chat_send(p_conv uuid, p_body text DEFAULT NULL::text, p_kind text DEFAULT 'texto'::text, p_path text DEFAULT NULL::text, p_reply uuid DEFAULT NULL::uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
declare v_m ts_chat_messages;
begin
  if auth.uid() is null then raise exception 'Hay que iniciar sesión' using errcode='42501'; end if;
  if not ts_is_member(p_conv) then raise exception 'No participás de esa conversación' using errcode='42501'; end if;
  if coalesce(btrim(p_body),'') = '' and p_path is null then raise exception 'El mensaje está vacío'; end if;
  if length(coalesce(p_body,'')) > 4000 then raise exception 'Mensaje demasiado largo (máx 4000)'; end if;

  insert into ts_chat_messages (conversation_id, author_id, body, kind, attachment_path, reply_to)
  values (p_conv, auth.uid(), nullif(btrim(p_body),''), coalesce(p_kind,'texto'), p_path, p_reply)
  returning * into v_m;

  update ts_conversations set last_message_at = v_m.created_at where id = p_conv;
  update ts_conversation_members set last_read_at = v_m.created_at
   where conversation_id = p_conv and user_id = auth.uid();

  return jsonb_build_object('id', v_m.id, 'conversation_id', p_conv, 'body', v_m.body,
    'kind', v_m.kind, 'attachment_path', v_m.attachment_path, 'reply_to', v_m.reply_to,
    'created_at', v_m.created_at, 'author_id', v_m.author_id,
    'author', (select full_name from ts_profiles where id = auth.uid()));
end $function$
;
CREATE OR REPLACE FUNCTION public.ts_confirm_by_phone(p_order_id uuid, p_note text DEFAULT NULL::text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
declare
  v_o ts_orders;
begin
  if not ts_is_staff() then
    raise exception 'Solo el personal' using errcode = '42501';
  end if;

  select * into v_o from ts_orders where id = p_order_id for update;
  if not found then raise exception 'Ese pedido no existe'; end if;
  if v_o.status in ('entregado','cancelado','reembolsado') then
    raise exception 'Ese pedido ya está cerrado';
  end if;

  update ts_orders
  set pickup_confirmed_at = now(),
      pickup_confirm_channel = 'telefono',
      updated_at = now()
  where id = p_order_id;

  -- el aviso pendiente del cliente queda resuelto: ya no tiene que responder
  update ts_messages
  set action_result = 'confirmado_telefono', action_at = now(), read_at = coalesce(read_at, now())
  where order_id = p_order_id and action = 'confirmar_entrega' and action_result is null;

  insert into ts_order_events (order_id, from_status, to_status, note, user_id)
  values (p_order_id, v_o.status, v_o.status,
          coalesce(nullif(trim(p_note), ''), 'El transportista confirmó por teléfono'), auth.uid());

  return jsonb_build_object('ok', true, 'code', v_o.code);
end $function$
;
CREATE OR REPLACE FUNCTION public.ts_confirm_payment(p_order_id uuid, p_provider text DEFAULT 'simulado'::text, p_reference text DEFAULT NULL::text)
 RETURNS ts_orders
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
declare v_order ts_orders; v_item record; v_prod ts_products; v_uid uuid := auth.uid(); v_session uuid; v_pm text;
begin
  select * into v_order from ts_orders where id = p_order_id for update;
  if not found then raise exception 'Pedido no encontrado'; end if;
  if v_order.status <> 'pendiente_pago' then return v_order; end if;

  if not (
    ts_is_staff()
    or (v_order.user_id = v_uid and p_provider = 'simulado')
    or (auth.role() = 'service_role' and p_provider in ('wompi','contra_entrega'))
  ) then
    raise exception 'No autorizado para confirmar este pago' using errcode = '42501';
  end if;

  if v_order.channel = 'pos' then
    select id into v_session from ts_cash_sessions where opened_by = v_uid and status = 'abierta';
    if v_session is null then raise exception 'Abre la caja antes de cobrar en el punto de venta'; end if;
  end if;

  for v_item in select * from ts_order_items where order_id = v_order.id loop
    update ts_products set stock = stock - v_item.qty
      where id = v_item.product_id and stock >= v_item.qty
      returning * into v_prod;
    if not found then raise exception 'Stock insuficiente de % al confirmar el pago', v_item.name; end if;
    insert into ts_inventory_movements (product_id, delta, reason, order_id, note, user_id)
    values (v_item.product_id, -v_item.qty, 'venta', v_order.id, 'Venta ' || v_order.code, v_uid);
  end loop;

  insert into ts_payments (order_id, provider, status, amount, reference, raw)
  values (v_order.id, p_provider, 'aprobado', v_order.total, p_reference,
          jsonb_build_object('simulado', p_provider = 'simulado'));

  if v_order.promo_id is not null and v_order.discount > 0 then
    insert into ts_promo_redemptions (promo_id, order_id, user_id, amount)
    values (v_order.promo_id, v_order.id, v_order.user_id, v_order.discount);
    update ts_promos set used_count = used_count + 1 where id = v_order.promo_id;
  end if;

  v_pm := case
    when p_provider in ('tarjeta','wompi','card','simulado') then 'tarjeta'
    when p_provider = 'transferencia' then 'transferencia'
    else 'efectivo' end;

  update ts_orders set status = 'pagado', paid_at = now(), cash_session_id = v_session,
         payment_method = v_pm
    where id = v_order.id returning * into v_order;

  insert into ts_order_events (order_id, from_status, to_status, note, user_id)
  values (v_order.id, 'pendiente_pago', 'pagado',
          'Pago confirmado (' || p_provider || ')'
          || case when v_session is not null then ' · caja ' || v_session::text else '' end, v_uid);

  return v_order;
end $function$
;
CREATE OR REPLACE FUNCTION public.ts_confirm_phone_code(p_code text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
declare
  v_uid uuid := auth.uid();
  v_row ts_phone_verifications;
begin
  if v_uid is null then raise exception 'Inicia sesión primero' using errcode = '28000'; end if;

  select * into v_row from ts_phone_verifications
   where user_id = v_uid and verified_at is null
   order by created_at desc limit 1;
  if not found then raise exception 'Pide un código nuevo'; end if;
  if v_row.expires_at < now() then raise exception 'El código venció. Pide otro.'; end if;
  if v_row.attempts >= 5 then raise exception 'Demasiados intentos con ese código. Pide otro.'; end if;

  if trim(p_code) <> v_row.code then
    update ts_phone_verifications set attempts = attempts + 1 where id = v_row.id;
    raise exception 'Código incorrecto';
  end if;

  update ts_phone_verifications set verified_at = now() where id = v_row.id;

  perform set_config('ts.skip_phone_guard', '1', true);
  update ts_profiles set phone = v_row.phone, phone_verified = true where id = v_uid;
  perform set_config('ts.skip_phone_guard', '0', true);

  return jsonb_build_object('ok', true, 'phone', v_row.phone);
end $function$
;
CREATE OR REPLACE FUNCTION public.ts_courier_can_scan()
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
  select exists (select 1 from ts_profiles p
                 where p.id = auth.uid() and p.role = 'transportista' and p.scan_delivery);
$function$
;
CREATE OR REPLACE FUNCTION public.ts_courier_deliver(p_order_id uuid)
 RETURNS ts_orders
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
declare
  v_order ts_orders;
  v_state jsonb;
  v_proof ts_delivery_proofs;
  v_antes ts_order_status;
  v_courier boolean;
  v_retiro boolean;
begin
  select * into v_order from ts_orders where id = p_order_id for update;
  if not found then raise exception 'Pedido no encontrado'; end if;

  v_courier := ts_is_courier() and v_order.courier_id = auth.uid();
  v_retiro  := v_order.channel = 'online' and v_order.fulfillment = 'retiro' and ts_is_staff();

  if not v_courier and not v_retiro then
    raise exception 'Solo el transportista asignado puede cerrar esta entrega' using errcode = '42501';
  end if;

  if v_courier then
    if v_order.status <> 'en_ruta' then
      raise exception 'El pedido no está en ruta (estado %)', v_order.status;
    end if;
    v_state := ts_order_scan_state(p_order_id);
    if (v_state->>'scanned')::int < (v_state->>'required')::int then
      raise exception 'Faltan bultos por escanear (% de %)',
        (v_state->>'scanned')::int, (v_state->>'required')::int;
    end if;
  else
    if v_order.status not in ('pagado','en_preparacion','listo') then
      raise exception 'Ese pedido no está pendiente de retiro (estado %)', v_order.status;
    end if;
  end if;

  select * into v_proof from ts_delivery_proofs
   where order_id = p_order_id::text order by created_at desc limit 1;
  if not found then
    raise exception 'Falta el acta de entrega: el cliente debe firmar';
  end if;
  if v_proof.conformidad is not true then
    raise exception 'El cliente no dio su conformidad';
  end if;
  if coalesce(v_proof.signature_path,'') = '' then
    raise exception 'Falta la firma del cliente';
  end if;

  v_antes := v_order.status;

  update ts_orders set status = 'entregado', delivered_at = now()
   where id = p_order_id returning * into v_order;

  insert into ts_order_events (order_id, from_status, to_status, note, user_id)
  values (p_order_id, v_antes, 'entregado',
          'Entregado: DUI verificado y firma del cliente' ||
          case when v_retiro then ' (retiro en punto)' else '' end, auth.uid());

  return v_order;
end $function$
;
CREATE OR REPLACE FUNCTION public.ts_courier_incident_offer(p_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
declare v_inc ts_incidents; v_ord ts_orders; v_stock int; v_opts jsonb := '[]'::jsonb; v_tok uuid; v_hours int; v_cfg jsonb; v_otros int; v_from ts_incident_status;
begin
  if auth.uid() is null then raise exception 'Inicia sesión' using errcode='28000'; end if;
  select * into v_inc from ts_incidents where id = p_id for update;
  if not found then raise exception 'Contingencia no encontrada'; end if;
  select * into v_ord from ts_orders where id = v_inc.order_id;

  if not ts_is_staff() and v_ord.courier_id is distinct from auth.uid() then
    raise exception 'Este pedido no está asignado a ti' using errcode='42501';
  end if;
  if v_inc.status not in ('reportado','autorizado') then
    raise exception 'La contingencia ya fue ofrecida (estado %)', v_inc.status;
  end if;

  select coalesce(stock,0) into v_stock from ts_products where id = v_inc.product_id;
  v_cfg := ts_incident_cfg();
  v_hours := coalesce((v_cfg->>'response_hours')::int, 24);
  select count(*) into v_otros from ts_order_items where order_id = v_inc.order_id and id <> v_inc.order_item_id;

  if v_inc.functional and v_inc.discount_pct > 0 then
    v_opts := v_opts || jsonb_build_object('action','aceptar_averia',
      'label','Llevármelo así, con el detalle, y con ' || v_inc.discount_pct || '% de descuento',
      'detalle','Descuento de $' || v_inc.discount_amount || ' sobre este producto',
      'discount_pct', v_inc.discount_pct, 'discount_amount', v_inc.discount_amount);
  end if;

  if v_stock > 0 then
    v_opts := v_opts || jsonb_build_object('action','sustituir',
      'label','Que me lo cambien por uno nuevo',
      'detalle','Se reagenda la entrega con un producto sin daño');
  end if;

  v_opts := v_opts || jsonb_build_object('action','cancelar_item',
    'label', case when v_otros > 0 then 'Cancelar solo este producto y entregar el resto' else 'Cancelar este producto' end,
    'detalle','Se devuelve $' || round(v_inc.unit_price * v_inc.qty, 2),
    'refund', round(v_inc.unit_price * v_inc.qty, 2));

  if v_otros > 0 then
    v_opts := v_opts || jsonb_build_object('action','cancelar_todo',
      'label','Cancelar todo el pedido', 'detalle','Se devuelve $' || v_ord.total, 'refund', v_ord.total);
  end if;

  v_from := v_inc.status;
  insert into ts_incident_offers (incident_id, options) values (p_id, v_opts) returning token into v_tok;
  update ts_incidents set status='notificado', offered_at=now(), authorized_by=auth.uid(), authorized_at=now(),
         expires_at=now() + (v_hours || ' hours')::interval, updated_at=now()
   where id=p_id;
  insert into ts_incident_events (incident_id, from_status, to_status, note, user_id)
  values (p_id, v_from, 'notificado', 'Opciones mostradas al cliente en la entrega', auth.uid());

  return jsonb_build_object('token', v_tok, 'options', v_opts, 'folio', v_inc.code,
    'producto', v_inc.product_name, 'severidad', v_inc.severity::text,
    'descuento_pct', v_inc.discount_pct, 'expires_in_hours', v_hours);
end $function$
;
CREATE OR REPLACE FUNCTION public.ts_courier_open_incidents()
 RETURNS jsonb
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
  select coalesce(jsonb_agg(jsonb_build_object(
    'order_id', i.order_id, 'incident_id', i.id, 'group_id', i.group_id,
    'code', i.code, 'product_name', i.product_name, 'status', i.status,
    'severity', i.severity, 'requires_approval', coalesce(i.requires_approval,false)
  ) order by i.created_at), '[]'::jsonb)
  from public.ts_incidents i
  join public.ts_orders o on o.id = i.order_id
  where o.courier_id = auth.uid()
    and i.status not in ('resuelto','anulado');
$function$
;
CREATE OR REPLACE FUNCTION public.ts_courier_order_detail(p_order_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
declare v_o ts_orders; v_p ts_profiles; v_items jsonb; v_acta jsonb; v_retiro boolean;
begin
  select * into v_o from ts_orders where id = p_order_id;
  if not found then raise exception 'Pedido no encontrado'; end if;

  v_retiro := (v_o.channel = 'online' and v_o.fulfillment = 'retiro');

  if not ( (ts_is_courier() and v_o.courier_id = auth.uid()) or (v_retiro and ts_is_staff()) ) then
    raise exception 'No podés ver el acta de ese pedido' using errcode = '42501';
  end if;

  select * into v_p from ts_profiles where id = v_o.user_id;

  select coalesce(jsonb_agg(jsonb_build_object('name',i.name,'sku',i.sku,'qty',i.qty)), '[]'::jsonb)
    into v_items from ts_order_items i where i.order_id = p_order_id;

  select to_jsonb(d.*) into v_acta from ts_delivery_proofs d
   where d.order_id = p_order_id::text order by d.created_at desc limit 1;

  return jsonb_build_object(
    'id', v_o.id, 'code', v_o.code, 'status', v_o.status::text,
    'total', v_o.total, 'fulfillment', v_o.fulfillment::text,
    'customer_name', coalesce(v_p.full_name, v_o.customer_name),
    'dui', v_p.dui, 'phone', v_p.phone,
    'address', coalesce(nullif(v_o.ship_line1,''), v_p.address),
    'city', v_o.ship_city, 'notes', v_o.ship_notes,
    'items', v_items, 'acta', v_acta);
end $function$
;
CREATE OR REPLACE FUNCTION public.ts_courier_orders(p_scope text DEFAULT 'today'::text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
declare
  v_uid uuid := auth.uid();
  v_today date := (now() at time zone 'America/El_Salvador')::date;
begin
  if not ts_is_courier() then
    raise exception 'Solo el transportista ve sus entregas' using errcode='42501';
  end if;

  return coalesce((
    select jsonb_agg(row_obj order by prio, created_at desc)
    from (
      select jsonb_build_object(
        'id', o.id, 'code', o.code, 'status', o.status, 'total', o.total,
        'fulfillment', o.fulfillment, 'created_at', o.created_at,
        'customer_name', o.customer_name, 'customer_phone', o.customer_phone,
        'ship_line1', o.ship_line1, 'ship_city', o.ship_city,
        'ship_department', o.ship_department, 'ship_notes', o.ship_notes,
        'scan_state', ts_order_scan_state(o.id, case when o.status='en_ruta' then 'entrega' else 'carga' end),
        'packages', (select coalesce(jsonb_agg(jsonb_build_object(
                       'id', pk.id, 'seq', pk.seq, 'qr_code', pk.qr_code,
                       'label', coalesce(pk.label, 'Bulto '||pk.seq),
                       'scanned', exists(select 1 from ts_delivery_scans s
                                          where s.package_id = pk.id
                                            and s.phase = case when o.status='en_ruta' then 'entrega' else 'carga' end),
                       'items', (select coalesce(jsonb_agg(jsonb_build_object(
                                     'name', i.name, 'qty', i.qty, 'sku', i.sku)), '[]'::jsonb)
                                   from ts_package_items pi join ts_order_items i on i.id = pi.order_item_id
                                  where pi.package_id = pk.id))
                       order by pk.seq), '[]'::jsonb)
                     from ts_packages pk where pk.order_id = o.id),
        'items', (select jsonb_agg(jsonb_build_object(
                    'id', i.id, 'name', i.name, 'qty', i.qty, 'sku', i.sku)
                    order by i.name)
                   from ts_order_items i where i.order_id = o.id)
      ) as row_obj,
      o.created_at,
      case when o.status in ('listo','en_ruta') then 0 else 1 end as prio
      from ts_orders o
      where o.courier_id = v_uid
        and case p_scope
              when 'pending' then o.status in ('listo','en_ruta')
                                  and (o.paid_at at time zone 'America/El_Salvador')::date < v_today
              when 'done'    then o.status = 'entregado'
              else (o.paid_at at time zone 'America/El_Salvador')::date = v_today
            end
      order by o.created_at desc
      limit 80
    ) t
  ), '[]'::jsonb);
end $function$
;
CREATE OR REPLACE FUNCTION public.ts_courier_repl_scan(p_id uuid, p_code text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
declare r ts_replacements; v_code text := upper(trim(coalesce(p_code,'')));
begin
  if not ts_is_courier() then raise exception 'Solo el transportista registra escaneos' using errcode='42501'; end if;
  if v_code = '' then raise exception 'Código vacío'; end if;

  select * into r from ts_replacements where id = p_id for update;
  if not found then raise exception 'Reemplazo no encontrado'; end if;
  if r.courier_id is not null and r.courier_id <> auth.uid() then
    raise exception 'Ese reemplazo está asignado a otro transportista' using errcode='42501';
  end if;
  if r.qr_code is null then raise exception 'Ese reemplazo no tiene etiqueta todavía'; end if;
  if r.qr_code is distinct from v_code then
    raise exception 'El código % no es la etiqueta de este reemplazo', v_code;
  end if;
  if r.status not in ('agendado','en_preparacion') then
    raise exception 'Este reemplazo no está en reparto (estado %)', r.status;
  end if;

  if r.loaded_at is null then
    update ts_replacements
       set loaded_at = now(), courier_id = coalesce(r.courier_id, auth.uid()),
           status = 'en_preparacion', updated_at = now()
     where id = r.id;
    insert into ts_delivery_scans (order_id, code, scanned_by, phase)
    values (r.order_id, v_code, auth.uid(), 'repl_carga');
    insert into ts_order_events (order_id, note, user_id)
    values (r.order_id, 'Reemplazo cargado en bodega · ' || coalesce(r.product_name,'producto'), auth.uid());
    return jsonb_build_object('result','carga','phase','carga',
      'mensaje','Reemplazo verificado: lo llevás a la entrega');
  end if;

  if exists (select 1 from ts_delivery_scans
             where order_id = r.order_id and code = v_code and phase = 'repl_entrega') then
    return jsonb_build_object('result','duplicate','phase','entrega',
      'mensaje','Ese reemplazo ya se escaneó en la puerta');
  end if;

  insert into ts_delivery_scans (order_id, code, scanned_by, phase)
  values (r.order_id, v_code, auth.uid(), 'repl_entrega');
  insert into ts_order_events (order_id, note, user_id)
  values (r.order_id, 'Reemplazo en la puerta · ' || coalesce(r.product_name,'producto') || ' · falta el acta', auth.uid());

  return jsonb_build_object('result','entrega','phase','entrega',
    'mensaje','En la puerta: falta que el cliente firme el acta');
end $function$
;
CREATE OR REPLACE FUNCTION public.ts_courier_replacements()
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
declare v_uid uuid := auth.uid();
begin
  if not ts_is_courier() then raise exception 'Solo el transportista ve sus entregas' using errcode='42501'; end if;
  return coalesce((
    select jsonb_agg(jsonb_build_object(
      'id', r.id, 'order_id', r.order_id, 'order_code', o.code,
      'product_name', r.product_name, 'qty', r.qty, 'status', r.status,
      'qr_code', r.qr_code, 'loaded', r.loaded_at is not null,
      'point_name', p.name,
      'slot_date', s.slot_date, 'slot_start', s.start_time, 'slot_end', s.end_time,
      'customer_name', o.customer_name, 'customer_phone', o.customer_phone
    ) order by s.slot_date, s.start_time)
    from ts_replacements r
    join ts_orders o on o.id = r.order_id
    left join ts_pickup_points p on p.id = r.point_id
    left join ts_delivery_slots s on s.id = r.slot_id
    where r.status in ('agendado','en_preparacion')
      and (r.courier_id is null or r.courier_id = v_uid)
  ), '[]'::jsonb);
end $function$
;
CREATE OR REPLACE FUNCTION public.ts_courier_scan(p_order_id uuid, p_code text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
declare
  v_order ts_orders; v_code text := upper(trim(coalesce(p_code, '')));
  v_pkg ts_packages; v_state jsonb; v_estado text; v_dup boolean;
  v_fase text; v_por_folio boolean := false; v_n int; v_completo boolean;
begin
  if not ts_is_courier() then raise exception 'Solo el transportista registra escaneos' using errcode = '42501'; end if;
  if not ts_courier_can_scan() then raise exception 'El escaneo está deshabilitado en tu perfil' using errcode = '42501'; end if;
  if v_code = '' then raise exception 'Código vacío'; end if;

  select * into v_order from ts_orders where id = p_order_id;
  if not found then raise exception 'Pedido no encontrado'; end if;
  if v_order.courier_id is distinct from auth.uid() then
    raise exception 'Ese pedido no está asignado a ti' using errcode = '42501';
  end if;
  if v_order.status not in ('listo','en_ruta') then
    raise exception 'El pedido no está en reparto (estado %)', v_order.status;
  end if;

  select count(*) into v_n from ts_packages where order_id = p_order_id;
  if v_n = 0 then perform ts_ensure_package(p_order_id); v_n := 1; end if;
  v_fase := case when v_order.status = 'en_ruta' then 'entrega' else 'carga' end;

  -- el QR del bulto
  select * into v_pkg from ts_packages where order_id = p_order_id and qr_code = v_code;

  -- si el pedido lleva un solo bulto, tambien vale el folio
  if v_pkg.id is null and v_code = upper(v_order.code) then
    if v_n > 1 then
      raise exception 'Este pedido lleva % bultos: escaneá el QR de cada etiqueta', v_n;
    end if;
    select * into v_pkg from ts_packages where order_id = p_order_id order by seq limit 1;
    v_por_folio := true;
  end if;

  if v_pkg.id is null then
    raise exception 'El código % no es el QR de un bulto de este pedido', v_code;
  end if;

  select exists(select 1 from ts_delivery_scans
                 where order_id = p_order_id and package_id = v_pkg.id and phase = v_fase) into v_dup;

  v_state := ts_order_scan_state(p_order_id, v_fase);

  if v_dup then
    return jsonb_build_object('result','duplicate','label', v_pkg.label || ' (' || v_pkg.qr_code || ')',
      'scanned', (v_state->>'scanned')::int, 'required', (v_state->>'required')::int,
      'complete', (v_state->>'scanned')::int >= (v_state->>'required')::int,
      'status', v_order.status::text, 'phase', v_fase);
  end if;

  insert into ts_delivery_scans (order_id, code, package_id, scanned_by, phase)
  values (p_order_id, v_code, v_pkg.id, auth.uid(), v_fase);

  v_state := ts_order_scan_state(p_order_id, v_fase);
  v_completo := (v_state->>'scanned')::int >= (v_state->>'required')::int;
  v_estado := v_order.status::text;

  if v_fase = 'carga' and v_completo then
    update ts_orders set status = 'en_ruta' where id = p_order_id;
    insert into ts_order_events (order_id, from_status, to_status, note, user_id)
    values (p_order_id, 'listo', 'en_ruta',
            'Salió a ruta: ' || v_n || ' bulto(s) escaneados', auth.uid());
    v_estado := 'en_ruta';
  end if;

  return jsonb_build_object('result', case when v_fase='entrega' and v_completo then 'delivery' else 'package' end,
    'label', v_pkg.label || ' (' || v_pkg.qr_code || ')', 'por_folio', v_por_folio,
    'scanned', (v_state->>'scanned')::int, 'required', (v_state->>'required')::int,
    'complete', v_completo, 'status', v_estado, 'phase', v_fase);
end $function$
;
CREATE OR REPLACE FUNCTION public.ts_courier_set_status(p_order_id uuid, p_status ts_order_status)
 RETURNS ts_orders
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
declare v_order ts_orders; v_from ts_order_status; v_state jsonb;
begin
  if not ts_is_courier() then
    raise exception 'Solo el transportista puede marcar sus entregas' using errcode='42501';
  end if;

  -- la entrega NO se marca desde aqui: exige escaneo + firma del cliente
  if p_status = 'entregado' then
    raise exception 'La entrega se registra escaneando el pedido y con la firma del cliente';
  end if;
  if p_status <> 'en_ruta' then
    raise exception 'Estado no permitido para el transportista';
  end if;

  select * into v_order from ts_orders where id = p_order_id for update;
  if not found then raise exception 'Pedido no encontrado'; end if;
  if v_order.courier_id is distinct from auth.uid() then
    raise exception 'Ese pedido no está asignado a ti' using errcode='42501';
  end if;
  if v_order.status <> 'listo' then
    raise exception 'El pedido no está listo (estado %)', v_order.status;
  end if;

  -- sin escanear no sale a ruta
  v_state := ts_order_scan_state(p_order_id);
  if (v_state->>'scanned')::int < (v_state->>'required')::int then
    raise exception 'Faltan bultos por escanear (% de %)',
      (v_state->>'scanned')::int, (v_state->>'required')::int;
  end if;

  v_from := v_order.status;
  update ts_orders set status = 'en_ruta' where id = v_order.id returning * into v_order;

  insert into ts_order_events (order_id, from_status, to_status, note, user_id)
  values (v_order.id, v_from, 'en_ruta', 'Salió a ruta: bultos escaneados y verificados', auth.uid());

  return v_order;
end $function$
;
CREATE OR REPLACE FUNCTION public.ts_custody_reserve()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO 'public', 'pg_temp'
AS $function$
begin
  if new.condition = 'con_reserva' and new.reserves_until is null then
    new.reserves_until := coalesce(new.signed_at, now()) + interval '4 hours';
  end if;
  return new;
end $function$
;
CREATE OR REPLACE FUNCTION public.ts_customer_detail(p_user_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
declare
  v_profile record;
begin
  if not ts_is_staff() then
    raise exception 'Solo el personal puede ver la ficha del cliente' using errcode = '42501';
  end if;

  select * into v_profile from ts_profiles where id = p_user_id;

  return jsonb_build_object(
    'profile', case when v_profile.id is null then null else jsonb_build_object(
      'id', v_profile.id, 'email', v_profile.email, 'full_name', v_profile.full_name,
      'phone', v_profile.phone, 'active', v_profile.active, 'created_at', v_profile.created_at) end,
    'orders', coalesce((
      select jsonb_agg(jsonb_build_object(
        'id', o.id, 'code', o.code, 'status', o.status, 'total', o.total,
        'created_at', o.created_at, 'channel', o.channel, 'fulfillment', o.fulfillment,
        'items', (select count(*) from ts_order_items i where i.order_id = o.id))
        order by o.created_at desc)
      from ts_orders o
      where o.user_id = p_user_id and o.channel = 'online' limit 50
    ), '[]'::jsonb),
    'addresses', coalesce((
      select jsonb_agg(jsonb_build_object('line1', a.line1, 'city', a.city, 'department', a.department, 'phone', a.phone, 'label', a.label))
      from ts_addresses a where a.user_id = p_user_id
    ), '[]'::jsonb),
    'notes', coalesce((
      select jsonb_agg(jsonb_build_object('id', n.id, 'note', n.note, 'created_at', n.created_at) order by n.created_at desc)
      from ts_customer_notes n where n.user_id = p_user_id
    ), '[]'::jsonb)
  );
end $function$
;
CREATE OR REPLACE FUNCTION public.ts_customer_extra(p_user_id uuid)
 RETURNS jsonb
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
  select case when ts_is_staff() then (
    select jsonb_build_object('dui', dui, 'nit', nit, 'nrc', nrc, 'address', address, 'source', source)
    from ts_profiles where id = p_user_id
  ) else null end;
$function$
;
CREATE OR REPLACE FUNCTION public.ts_customer_update(p_user_id uuid, p_full_name text, p_phone text, p_dui text, p_nit text, p_nrc text, p_address text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
declare v_row ts_profiles;
begin
  if not ts_is_staff() then
    raise exception 'Solo el personal puede editar clientes' using errcode = '42501';
  end if;
  if not exists (select 1 from ts_profiles where id = p_user_id and role::text = 'cliente') then
    raise exception 'La cuenta indicada no es de cliente';
  end if;

  update ts_profiles set
    full_name = coalesce(nullif(trim(p_full_name), ''), full_name),
    phone     = coalesce(nullif(trim(p_phone), ''), phone),
    dui       = nullif(trim(p_dui), ''),
    nit       = nullif(trim(p_nit), ''),
    nrc       = nullif(trim(p_nrc), ''),
    address   = nullif(trim(p_address), '')
  where id = p_user_id
  returning * into v_row;

  return jsonb_build_object('ok', true, 'full_name', v_row.full_name, 'nit', v_row.nit);
end $function$
;
CREATE OR REPLACE FUNCTION public.ts_customers_list()
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
begin
  if not ts_is_staff() then
    raise exception 'Solo el personal puede ver los clientes' using errcode = '42501';
  end if;

  return coalesce((
    with clientes as (
      select p.id as user_id, p.full_name as name, p.email, p.phone, p.active
      from ts_profiles p
      where coalesce(p.role::text,'cliente') = 'cliente'
    ),
    base as (
      select o.* from ts_orders o
      join ts_profiles p on p.id = o.user_id
      where o.user_id is not null and o.channel = 'online'
        and coalesce(p.role::text,'cliente') = 'cliente'
    ),
    agg as (
      select user_id, count(*) as orders, sum(total) as spent,
             min(created_at) as first_at, max(created_at) as last_at,
             count(*) filter (where status = 'entregado') as delivered
      from base where status not in ('cancelado','reembolsado') group by user_id
    ),
    last_order as (
      select distinct on (user_id) user_id, customer_name, ship_city
      from base order by user_id, created_at desc
    )
    select jsonb_agg(jsonb_build_object(
      'user_id', c.user_id,
      'name', coalesce(nullif(c.name,''), l.customer_name, 'Cliente'),
      'email', c.email, 'phone', c.phone, 'city', l.ship_city,
      'orders', coalesce(a.orders,0), 'spent', coalesce(a.spent,0),
      'delivered', coalesce(a.delivered,0),
      'first_at', a.first_at, 'last_at', a.last_at,
      'active', coalesce(c.active,true)
    ) order by coalesce(a.spent,0) desc, c.name)
    from clientes c
    left join agg a on a.user_id = c.user_id
    left join last_order l on l.user_id = c.user_id
  ), '[]'::jsonb);
end $function$
;
CREATE OR REPLACE FUNCTION public.ts_day_check(p_date date DEFAULT NULL::date)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
declare
  v_day date := coalesce(p_date, (now() at time zone 'America/El_Salvador')::date);
  v_plan jsonb;
  v_row record;
  v_avisos int := 0;
begin
  if not ts_is_staff() then
    raise exception 'Solo el personal revisa el día' using errcode = '42501';
  end if;

  for v_row in
    select o.id, o.user_id, o.code, o.customer_phone, o.customer_name, o.pickup_token
    from ts_orders o join ts_delivery_slots s on s.id = o.slot_id
    where s.slot_date = v_day and o.pickup_confirmed_at is null
      and o.status not in ('cancelado','reembolsado','no_show')
  loop
    insert into ts_outbound_messages (user_id, order_id, channel, template, phone, body, status)
    values (v_row.user_id, v_row.id, 'whatsapp', 'recordatorio_entrega', v_row.customer_phone,
            'Hola ' || coalesce(v_row.customer_name,'') || ', hoy es tu entrega (' || v_row.code || '). Confirma aquí: cita.html?t=' || v_row.pickup_token,
            'simulado');
    v_avisos := v_avisos + 1;
  end loop;

  v_plan := ts_delivery_plan(v_day);
  return jsonb_build_object('date', v_day, 'avisos', v_avisos, 'plan', v_plan);
end $function$
;
CREATE OR REPLACE FUNCTION public.ts_delete_my_account(p_confirmacion text, p_reason text DEFAULT NULL::text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
declare
  v_uid uuid := auth.uid();
  v_email text;
  v_reason text := coalesce(nullif(btrim(coalesce(p_reason,'')),''), '');
  v_activos int;
  v_pedidos int;
begin
  if v_uid is null then raise exception 'Inicia sesión primero' using errcode = '28000'; end if;

  if upper(btrim(coalesce(p_confirmacion,''))) <> 'ELIMINAR' then
    raise exception 'Escribe ELIMINAR para confirmar la baja';
  end if;
  if length(v_reason) < 5 then
    raise exception 'Escribe el motivo de la baja (mínimo 5 caracteres)';
  end if;

  select count(*) into v_activos from ts_orders
   where user_id = v_uid
     and status in ('pendiente_pago','pagado','en_preparacion','listo','en_ruta');
  if v_activos > 0 then
    raise exception 'Tenés % pedido(s) en curso. Esperá a que se entreguen o cancelalos antes de darte de baja.', v_activos;
  end if;

  select email into v_email from auth.users where id = v_uid;
  if v_email is null then raise exception 'La cuenta no existe'; end if;

  -- los pedidos quedan para métricas, sin ningún dato personal
  update ts_orders set
    user_id = null,
    customer_name = 'Cliente eliminado',
    customer_phone = null,
    customer_email = null,
    ship_line1 = null,
    ship_line2 = null,
    ship_city = null,
    ship_department = null,
    ship_notes = null
  where user_id = v_uid;
  get diagnostics v_pedidos = row_count;

  -- libera el WhatsApp para que otro pueda usarlo
  delete from ts_phone_verifications where user_id = v_uid;

  insert into ts_admin_audit (actor_id, actor_email, action, target_id, target_email, reason, details)
  values (null, v_email, 'self_delete_account', v_uid, v_email, v_reason,
          jsonb_build_object('pedidos_anonimizados', v_pedidos, 'origen', 'cliente'));

  delete from ts_profiles where id = v_uid;
  delete from auth.users where id = v_uid;

  return jsonb_build_object('ok', true, 'pedidos_conservados', v_pedidos);
end $function$
;
CREATE OR REPLACE FUNCTION public.ts_delete_secret(p_key text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
begin
  if not ts_is_admin() then
    raise exception 'Solo el administrador borra credenciales' using errcode = '42501';
  end if;
  delete from ts_secrets where key = p_key;
  return jsonb_build_object('key', p_key, 'configured', false);
end $function$
;
CREATE OR REPLACE FUNCTION public.ts_delivery_plan(p_date date DEFAULT NULL::date)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
declare
  v_day date := coalesce(p_date, (now() at time zone 'America/El_Salvador')::date);
begin
  if not ts_is_staff() then
    raise exception 'Solo el personal ve el plan de entregas' using errcode = '42501';
  end if;

  return coalesce((
    select jsonb_agg(jsonb_build_object(
      'bloque', t.bloque,
      'total', t.total,
      'confirmed', t.confirmed,
      'pending', t.pending,
      'decision', case when t.confirmed = 0 then 'no_ir' else 'ir' end,
      'stops', t.stops,
      'route', ts_journey_route(v_day, t.bloque)
    ) order by t.bloque)
    from (
      select ts_slot_block(s.start_time) as bloque,
             count(*) as total,
             count(*) filter (where o.pickup_confirmed_at is not null) as confirmed,
             count(*) filter (where o.pickup_confirmed_at is null) as pending,
             jsonb_agg(jsonb_build_object(
               'order_id', o.id, 'code', o.code, 'customer', o.customer_name,
               'phone', o.customer_phone, 'start', to_char(s.start_time,'HH24:MI'),
               'confirmed', o.pickup_confirmed_at is not null,
               'point', pp.name, 'point_id', pp.id, 'rank', ts_route_rank(pp.id),
               'address', o.ship_line1, 'total', o.total)
               order by ts_route_rank(pp.id), s.start_time) as stops
      from ts_orders o
      join ts_delivery_slots s on s.id = o.slot_id
      join ts_pickup_points pp on pp.id = o.pickup_point_id
      where s.slot_date = v_day
        and o.status not in ('cancelado','reembolsado','no_show')
      group by ts_slot_block(s.start_time)
    ) t
  ), '[]'::jsonb);
end $function$
;
CREATE OR REPLACE FUNCTION public.ts_dinero(p numeric)
 RETURNS text
 LANGUAGE sql
 IMMUTABLE
AS $function$ select '$' || to_char(coalesce(p,0), 'FM999,999,990.00'); $function$
;
CREATE OR REPLACE FUNCTION public.ts_disculpa_coupon(p_user uuid, p_order uuid, p_amount numeric, p_pct numeric DEFAULT 15)
 RETURNS text
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
declare v_code text; v_i int;
begin
  if p_user is null then return null; end if;
  for v_i in 1..10 loop
    v_code := 'DISCLP-' || upper(substr(replace(gen_random_uuid()::text,'-',''),1,5));
    begin
      insert into ts_promos (code, name, kind, discount_type, discount_value, min_subtotal,
        starts_at, ends_at, max_uses, max_uses_per_user, used_count, scope,
        new_customers_only, owner_id, active)
      values (v_code, 'Cupon de disculpa · pedido con inconveniente', 'cupon', 'percent', p_pct, 0,
        now(), now() + interval '90 days', 1, 1, 0, 'all', false, p_user, true);
      return v_code;
    exception when unique_violation then null;
    end;
  end loop;
  return null;
end $function$
;
CREATE OR REPLACE FUNCTION public.ts_dte_demo_mark(p_doc uuid, p_sello text, p_codigo text DEFAULT NULL::text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
declare v_env text; v_doc ts_pos_docs;
begin
  if not ts_is_admin() then
    raise exception 'Solo el administrador marca documentos fiscales' using errcode='42501';
  end if;

  select dte_environment into v_env from ts_fiscal_config where id = 1;
  if coalesce(v_env,'pruebas') <> 'pruebas' then
    raise exception 'Este marcado es solo para el ambiente de pruebas';
  end if;

  -- la marca de demostracion no se puede disfrazar de sello real
  if coalesce(trim(p_sello),'') = '' or upper(trim(p_sello)) not like 'DEMO-%' then
    raise exception 'En modo demostracion el sello debe empezar con DEMO- (ej: DEMO-2026-000123)';
  end if;

  select * into v_doc from ts_pos_docs where id = p_doc;
  if not found then raise exception 'Documento no encontrado'; end if;

  update ts_pos_docs set
    dte_status = 'transmitido',
    dte_sello = upper(trim(p_sello)),
    dte_sent_at = now(),
    dte_error = null,
    fiscal_valid = false            -- jamas se vuelve valido con un sello de prueba
   where id = p_doc;

  insert into ts_dte_log (doc_id, step, ok, detail)
  values (p_doc, 'demo_marcado', true, 'Sello de demostracion: ' || upper(trim(p_sello)) || coalesce(' · codigo ' || p_codigo, ''));

  return jsonb_build_object('ok', true, 'demo', true, 'fiscal_valid', false,
    'aviso', 'Documento de prueba: no es valido fiscalmente ni fue transmitido al MH');
end $function$
;
CREATE OR REPLACE FUNCTION public.ts_ensure_package(p_order_id uuid)
 RETURNS ts_packages
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
declare v_p ts_packages; v_base text; v_n int;
begin
  select * into v_p from ts_packages where order_id = p_order_id order by seq limit 1;
  if found then
    -- normalizar etiqueta
    update ts_packages set base_code = coalesce(base_code, qr_code),
           total = (select count(*) from ts_packages p2 where p2.order_id = p_order_id),
           label = coalesce(label, 'Bulto ' || seq)
     where id = v_p.id and (label is null or base_code is null);
    return v_p;
  end if;

  v_base := 'PKG-' || upper(substr(replace(gen_random_uuid()::text,'-',''),1,6));
  insert into ts_packages (order_id, qr_code, base_code, seq, total, label)
  values (p_order_id, v_base, v_base, 1, 1, 'Bulto 1 de 1') returning * into v_p;
  return v_p;
end $function$
;
CREATE OR REPLACE FUNCTION public.ts_expire_confirmations()
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
declare v_n int := 0;
begin
  if auth.uid() is not null and not ts_is_staff() then
    raise exception 'Solo el personal' using errcode = '42501';
  end if;

  -- sin respuesta: NO se cancela solo. El transportista todavia puede llamar.
  update ts_messages
  set action_result = 'sin_respuesta', action_at = now()
  where action = 'confirmar_entrega'
    and action_result is null
    and action_due_at is not null
    and action_due_at < now();
  get diagnostics v_n = row_count;

  return jsonb_build_object('vencidas_sin_respuesta', v_n);
end $function$
;
CREATE OR REPLACE FUNCTION public.ts_expire_incidents()
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
declare
  r record; n_venc int := 0; n_stock int := 0; v_res jsonb;
begin
  if auth.uid() is not null and not ts_is_staff() then
    raise exception 'Solo el personal o el sistema' using errcode='42501';
  end if;

  -- 1. ofertas vencidas sin respuesta -> reembolso
  for r in
    select id, order_id, product_name from ts_incidents
    where status = 'notificado' and expires_at is not null and expires_at < now()
  loop
    update ts_incidents set
      customer_action = 'reembolso'::ts_incident_action,
      status = 'decidido'::ts_incident_status,
      decided_at = now(),
      notes = coalesce(notes,'') || ' | venció sin respuesta: reembolso automático'
     where id = r.id;

    insert into ts_order_events(order_id, note, user_id)
    values (r.order_id, 'Se venció el plazo sin respuesta · ' || r.product_name ||
            ' · se aplicó reembolso', null);

    v_res := ts_incident_execute(r.id);
    if coalesce((v_res->>'ok')::boolean, false) then n_venc := n_venc + 1; end if;
  end loop;

  -- 2. esperando stock hace mas de 30 dias
  for r in
    select id, order_id, product_name from ts_incidents
    where status = 'esperando_stock' and created_at < now() - interval '30 days'
  loop
    update ts_incidents set
      customer_action = 'reembolso'::ts_incident_action,
      status = 'decidido'::ts_incident_status,
      decided_at = now(),
      notes = coalesce(notes,'') || ' | 30 dias esperando stock: reembolso + cupón'
     where id = r.id;

    insert into ts_order_events(order_id, note, user_id)
    values (r.order_id, 'Esperó 30 días sin reposición · ' || r.product_name ||
            ' · reembolso + cupón de disculpa', null);

    v_res := ts_incident_execute(r.id);
    if coalesce((v_res->>'ok')::boolean, false) then n_stock := n_stock + 1; end if;
  end loop;

  return jsonb_build_object('ok', true, 'vencidas', n_venc, 'sin_reposicion', n_stock);
end $function$
;
CREATE OR REPLACE FUNCTION public.ts_expire_no_show_windows()
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
declare
  v_n int := 0;
  v_r record;
  v_item record;
  v_ret numeric(10,2);
  v_total numeric(10,2);
  v_dev numeric(10,2);
  v_codigos text[] := '{}';
begin
  if auth.uid() is not null and not ts_is_staff() then
    raise exception 'Solo el personal' using errcode = '42501';
  end if;

  for v_r in
    select o.* from ts_orders o
    where o.status = 'no_show'
      and exists (
        select 1 from ts_messages m
        where m.order_id = o.id and m.action = 'reagenda_obligatoria' and m.action_due_at < now()
      )
    for update of o
  loop
    for v_item in select * from ts_order_items where order_id = v_r.id loop
      update ts_products set stock = stock + v_item.qty where id = v_item.product_id;
      insert into ts_inventory_movements (product_id, delta, reason, order_id, note, user_id)
      values (v_item.product_id, v_item.qty, 'cancelacion', v_r.id,
              'No reagendó en 24 horas · ' || v_r.code, null);
    end loop;

    v_total := coalesce(v_r.total, 0);
    -- gasto de honrar la entrega (20% abajo de 50, $10 fijos de 50 en adelante)
    v_ret := ts_no_show_fee(v_total);
    v_dev := greatest(v_total - v_ret, 0);

    update ts_orders set
      status = 'cancelado',
      cancelled_at = now(),
      cancel_reason = 'No reagendó dentro de las 24 horas',
      refund_retained = v_ret,
      refund_amount = v_dev,
      refund_status = case when v_dev > 0 and payment_method = 'tarjeta' then 'pendiente' else null end,
      updated_at = now()
    where id = v_r.id;

    update ts_messages
    set action_result = 'vencido_sin_reagenda', action_at = now(), read_at = coalesce(read_at, now())
    where order_id = v_r.id and action = 'reagenda_obligatoria' and action_result is null;

    insert into ts_order_events (order_id, from_status, to_status, note, user_id)
    values (v_r.id, v_r.status, 'cancelado',
            'Cancelado automáticamente: no eligió nueva fecha en 24 horas · retención ' ||
            to_char(v_ret,'FM999999.00'), null);

    v_codigos := array_append(v_codigos, v_r.code);
    v_n := v_n + 1;
  end loop;

  return jsonb_build_object('cancelados', v_n, 'pedidos', to_jsonb(v_codigos));
end $function$
;
CREATE OR REPLACE FUNCTION public.ts_expire_reagendas()
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
declare r record; n int := 0; v_limite timestamptz; v_res jsonb;
begin
  if auth.uid() is not null and not ts_is_staff() then
    raise exception 'Solo el personal o el sistema' using errcode='42501';
  end if;

  for r in
    select rp.id, s.slot_date
    from ts_replacements rp
    join ts_delivery_slots s on s.id = rp.slot_id
    where rp.status in ('agendado','en_preparacion')
  loop
    -- se tolera lo que quede del dia de la cita y el siguiente dia de reparto completo
    v_limite := ((ts_next_delivery_day(r.slot_date) + time '23:59:59') at time zone 'America/El_Salvador');
    if now() > v_limite then
      v_res := ts_cancel_replacement(r.id,
        'inasistencia: no llegó en su cita ni en el siguiente día de entrega (' ||
        to_char(ts_next_delivery_day(r.slot_date), 'DD/MM') || ')');
      if (v_res->>'ok')::boolean then n := n + 1; end if;
    end if;
  end loop;

  return jsonb_build_object('ok', true, 'canceladas', n);
end $function$
;
CREATE OR REPLACE FUNCTION public.ts_fecha_hablada(p date)
 RETURNS text
 LANGUAGE sql
 IMMUTABLE
 SET search_path TO 'public', 'pg_temp'
AS $function$
  select case when p is null then null else
    (array['domingo','lunes','martes','miércoles','jueves','viernes','sábado'])[extract(dow from p)::int + 1]
    || ' ' || extract(day from p)::int || ' de '
    || (array['enero','febrero','marzo','abril','mayo','junio','julio','agosto','septiembre','octubre','noviembre','diciembre'])[extract(month from p)::int]
  end
$function$
;
CREATE OR REPLACE FUNCTION public.ts_generate_slots(p_days integer DEFAULT 21)
 RETURNS integer
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
declare
  v_day date := (now() at time zone 'America/El_Salvador')::date;
  v_last date := v_day + (p_days || ' days')::interval;
  v_created int := 0;
  v_point record;
  v_slot_start time;
begin
  for v_point in select id from ts_pickup_points where active loop
    while v_day <= v_last loop
      if extract(dow from v_day) in (3, 6) then
        foreach v_slot_start in array array['09:00','09:30','10:00','10:30','11:00','11:30',
                                             '14:00','14:30','15:00','15:30','16:00','16:30']::time[] loop
          insert into ts_delivery_slots (point_id, slot_date, start_time, end_time)
          values (v_point.id, v_day, v_slot_start, v_slot_start + interval '30 minutes')
          on conflict (point_id, slot_date, start_time) do nothing;
          if found then v_created := v_created + 1; end if;
        end loop;
      end if;
      v_day := v_day + 1;
    end loop;
    v_day := (now() at time zone 'America/El_Salvador')::date;
  end loop;
  return v_created;
end $function$
;
CREATE OR REPLACE FUNCTION public.ts_grant_welcome_coupon(p_user uuid)
 RETURNS text
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
declare
  v_code text;
  v_n int := 0;
begin
  if exists (select 1 from ts_promos where owner_id = p_user and kind = 'bienvenida') then
    return null;
  end if;
  loop
    v_code := 'BIENVENIDA-' || upper(substr(md5(random()::text), 1, 5));
    exit when not exists (select 1 from ts_promos where code = v_code);
    v_n := v_n + 1;
    if v_n > 20 then raise exception 'No se pudo generar el cupón'; end if;
  end loop;

  insert into ts_promos (code, name, kind, discount_type, discount_value, max_uses_per_user,
                         scope, new_customers_only, owner_id, ends_at)
  values (v_code, 'Bienvenida 10%', 'bienvenida', 'percent', 10, 1,
          'all', true, p_user, now() + interval '90 days');
  return v_code;
end $function$
;
CREATE OR REPLACE FUNCTION public.ts_guard_phone_change()
 RETURNS trigger
 LANGUAGE plpgsql
AS $function$
begin
  if coalesce(current_setting('ts.skip_phone_guard', true), '0') <> '1'
     and new.phone is distinct from old.phone then
    new.phone_verified := false;
  end if;
  return new;
end $function$
;
CREATE OR REPLACE FUNCTION public.ts_handle_new_user()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
begin
  insert into ts_profiles (id, email, full_name, phone)
  values (new.id, new.email,
          coalesce(new.raw_user_meta_data->>'full_name', ''),
          new.raw_user_meta_data->>'phone')
  on conflict (id) do nothing;

  begin
    perform ts_grant_welcome_coupon(new.id);
  exception when others then
    null; -- un fallo del cupón nunca debe impedir el registro
  end;
  return new;
end $function$
;
CREATE OR REPLACE FUNCTION public.ts_hora_hablada(p time without time zone)
 RETURNS text
 LANGUAGE sql
 IMMUTABLE
 SET search_path TO 'public', 'pg_temp'
AS $function$
  select case when p is null then null else
    (case when extract(hour from p)::int % 12 = 0 then 12 else extract(hour from p)::int % 12 end)::text
    || ':' || lpad(extract(minute from p)::int::text, 2, '0')
    || case when extract(hour from p) >= 12 then ' p.m.' else ' a.m.' end
  end
$function$
;
CREATE OR REPLACE FUNCTION public.ts_incident_after_sustituir()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
declare v_ord ts_orders;
begin
  if new.customer_action = 'sustituir'
     and old.customer_action is distinct from 'sustituir' then
    select * into v_ord from ts_orders where id = new.order_id;
    if v_ord.user_id is not null
       and not exists (select 1 from ts_replacements where incident_id = new.id) then
      insert into ts_replacements (incident_id, order_id, order_item_id, user_id,
                                   product_id, product_name, qty, courier_id)
      values (new.id, new.order_id, new.order_item_id, v_ord.user_id,
              new.product_id, new.product_name, coalesce(new.qty,1),
              coalesce(new.reported_by, v_ord.courier_id));
    end if;
  end if;
  return new;
end $function$
;
CREATE OR REPLACE FUNCTION public.ts_incident_anular(p_id uuid, p_reason text)
 RETURNS ts_incidents
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
declare v_inc ts_incidents; v_prev ts_incident_status;
begin
  if not ts_is_admin() then raise exception 'Solo el CEO anula contingencias' using errcode='42501'; end if;
  if coalesce(trim(p_reason),'') = '' then raise exception 'Escribe el motivo'; end if;
  select * into v_inc from ts_incidents where id = p_id for update;
  if v_inc.status = 'resuelto' then raise exception 'Una contingencia resuelta no se anula'; end if;
  v_prev := v_inc.status;
  update ts_incidents set status='anulado', notes = p_reason, updated_at=now() where id=p_id returning * into v_inc;
  insert into ts_incident_events (incident_id, from_status, to_status, note, user_id)
  values (p_id, v_prev, 'anulado', p_reason, auth.uid());
  return v_inc;
end $function$
;
CREATE OR REPLACE FUNCTION public.ts_incident_approve(p_id uuid, p_ok boolean, p_reason text DEFAULT NULL::text, p_severity ts_incident_severity DEFAULT NULL::ts_incident_severity)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
declare i ts_incidents; v_opts jsonb;
begin
  if not ts_is_admin() then raise exception 'Solo el CEO aprueba contingencias' using errcode='42501'; end if;
  select * into i from ts_incidents where id = p_id for update;
  if not found then raise exception 'No encontrado'; end if;
  if i.status::text not in ('reportado','esperando_datos','necesita_datos') then
    raise exception 'Ese caso ya fue autorizado o cerrado (%)', i.status;
  end if;

  if p_severity is not null and p_severity <> i.severity then
    update ts_incidents set severity = p_severity,
      liquidation_pct = ts_incident_liquidation_pct(p_severity) where id = p_id;
    insert into ts_order_events(order_id, note, user_id)
    values (i.order_id, 'Nivel corregido: ' || i.severity || ' → ' || p_severity ||
            coalesce(' · ' || p_reason, ''), auth.uid());
    select * into i from ts_incidents where id = p_id;
  end if;

  v_opts := ts_incident_options(p_id);

  if not p_ok then
    update ts_incidents set status='anulado'::ts_incident_status,
      notes=coalesce(p_reason,'anulado por el administrador'),
      resolved_at=now(), resolved_by=auth.uid() where id=p_id;
    insert into ts_order_events(order_id, note, user_id)
    values (i.order_id, 'Incidencia anulada · ' || coalesce(p_reason,'sin motivo'), auth.uid());
    return jsonb_build_object('ok', true, 'status','anulado');
  end if;

  update ts_incidents set
    status = 'autorizado'::ts_incident_status, authorized_by = auth.uid(), authorized_at = now(),
    offer_snapshot = v_opts, requires_approval = false, approval_reason = null
   where id = p_id;

  insert into ts_order_events(order_id, note, user_id)
  values (i.order_id, 'Incidencia autorizada · ' || i.product_name || coalesce(' · ' || p_reason,''), auth.uid());

  return jsonb_build_object('ok', true, 'status','autorizado', 'options', v_opts);
end $function$
;
CREATE OR REPLACE FUNCTION public.ts_incident_authorize(p_id uuid)
 RETURNS ts_incidents
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
declare v_inc ts_incidents;
begin
  if not ts_is_admin() then raise exception 'Solo el CEO autoriza contingencias' using errcode='42501'; end if;
  select * into v_inc from ts_incidents where id = p_id for update;
  if not found then raise exception 'Contingencia no encontrada'; end if;
  if v_inc.status <> 'reportado' then raise exception 'Solo se autoriza una contingencia reportada'; end if;
  if not exists (select 1 from ts_incident_docs where incident_id = p_id) then
    raise exception 'Sube la foto del dano antes de autorizar';
  end if;
  update ts_incidents set status='autorizado', authorized_by=auth.uid(), authorized_at=now(), updated_at=now()
   where id=p_id returning * into v_inc;
  insert into ts_incident_events (incident_id, from_status, to_status, note, user_id)
  values (p_id,'reportado','autorizado','Autorizada por el CEO', auth.uid());
  return v_inc;
end $function$
;
CREATE OR REPLACE FUNCTION public.ts_incident_bank(p_token uuid, p_bank text, p_type text, p_number text, p_holder text, p_dui text DEFAULT NULL::text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
declare v_o ts_incident_offers; v_i ts_incidents; v_ord ts_orders; v_amt numeric;
begin
  select * into v_o from ts_incident_offers where token = p_token;
  if not found then raise exception 'Enlace no valido'; end if;
  select * into v_i from ts_incidents where id = v_o.incident_id for update;
  if v_i.status <> 'esperando_datos' then raise exception 'Esta contingencia no espera datos bancarios'; end if;
  if coalesce(trim(p_bank),'') = '' or coalesce(trim(p_number),'') = '' or coalesce(trim(p_holder),'') = '' then
    raise exception 'Completa banco, numero de cuenta y titular';
  end if;
  if p_type not in ('ahorro','corriente') then raise exception 'Tipo de cuenta invalido'; end if;

  select * into v_ord from ts_orders where id = v_i.order_id;
  v_amt := coalesce(v_i.refund_amount, 0);

  insert into ts_refund_accounts (incident_id, order_id, bank, account_type, account_number,
    holder, holder_dui, amount, captured_by)
  values (v_i.id, v_ord.id, trim(p_bank), p_type, trim(p_number), trim(p_holder),
    nullif(trim(coalesce(p_dui,'')),''), v_amt, auth.uid());

  update ts_incidents set status='resuelto', refund_reference='transferencia',
         resolved_at=now(), resolved_by=auth.uid(), updated_at=now() where id = v_i.id;
  insert into ts_incident_events (incident_id, from_status, to_status, note)
  values (v_i.id,'esperando_datos','resuelto','Datos bancarios registrados · transferencia por $' || v_amt);

  insert into ts_admin_alerts (kind, order_id, incident_id, title, body, amount, payload)
  values ('transferencia', v_ord.id, v_i.id,
    'Transferir $' || v_amt || ' al cliente',
    'El cliente acepto el producto con averia y pidio su devolucion por transferencia.',
    v_amt, jsonb_build_object('banco', trim(p_bank), 'tipo', p_type, 'cuenta', trim(p_number),
                              'titular', trim(p_holder), 'dui', p_dui, 'producto', v_i.product_name));

  return jsonb_build_object('ok', true, 'amount', v_amt,
    'mensaje','Datos guardados. La tienda le transfiere $' || v_amt || ' a su cuenta.');
end $function$
;
CREATE OR REPLACE FUNCTION public.ts_incident_can_see(p_inc uuid)
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
  select exists (
    select 1 from ts_incidents i join ts_orders o on o.id = i.order_id
     where i.id = p_inc and (ts_is_staff() or o.user_id = auth.uid())
  );
$function$
;
CREATE OR REPLACE FUNCTION public.ts_incident_cfg()
 RETURNS jsonb
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
  select coalesce((select value from ts_settings where key='contingency'),
   '{"leve":5,"moderado":10,"grave":20,"min_amount":2,"response_hours":24,"coupon_days":90,"coupon_value":5}'::jsonb);
$function$
;
CREATE OR REPLACE FUNCTION public.ts_incident_chat(p_id uuid, p_body text DEFAULT NULL::text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
declare i ts_incidents; v_rol text; v_nombre text;
begin
  select * into i from ts_incidents where id = p_id;
  if not found then raise exception 'Caso no encontrado'; end if;

  if ts_is_staff() then
    v_rol := 'equipo';
  elsif exists (select 1 from ts_orders o where o.id = i.order_id and o.user_id = auth.uid()) then
    v_rol := 'cliente';
  else
    raise exception 'No autorizado' using errcode='42501';
  end if;

  if p_body is not null and length(trim(p_body)) > 0 then
    select coalesce(full_name, email, 'Usuario') into v_nombre from ts_profiles where id = auth.uid();
    insert into ts_incident_messages(incident_id, sender_role, sender_id, sender_name, body)
    values (p_id, v_rol, auth.uid(), coalesce(v_nombre, v_rol), trim(p_body));
  end if;

  return coalesce((
    select jsonb_agg(jsonb_build_object(
      'id', m.id, 'role', m.sender_role, 'name', m.sender_name, 'body', m.body,
      'mine', m.sender_role = v_rol, 'created_at', m.created_at) order by m.created_at)
    from ts_incident_messages m where m.incident_id = p_id
  ), '[]'::jsonb);
end $function$
;
CREATE OR REPLACE FUNCTION public.ts_incident_compensation(p_severity ts_incident_severity)
 RETURNS integer
 LANGUAGE sql
 IMMUTABLE
AS $function$
  select case p_severity
    when 'leve' then 5
    when 'moderado' then 10
    when 'grave' then 20
    else 0 end;
$function$
;
CREATE OR REPLACE FUNCTION public.ts_incident_coupon(p_inc ts_incidents, p_pct numeric, p_tipo text)
 RETURNS text
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
declare v_code text; v_uid uuid; v_days int;
begin
  select user_id into v_uid from ts_orders where id = p_inc.order_id;
  v_days := coalesce((ts_incident_cfg()->>'coupon_days')::int, 90);
  v_code := (case when p_tipo='disculpa' then 'DIS-' else 'AVR-' end)
            || replace(p_inc.code,'CON-','') || '-' || upper(substr(md5(random()::text),1,10));
  insert into ts_promos (code,name,kind,discount_type,discount_value,min_subtotal,starts_at,ends_at,
                         max_uses,max_uses_per_user,used_count,scope,new_customers_only,owner_id,active)
  values (v_code,
          (case when p_tipo='disculpa' then 'Disculpa por contingencia ' else 'Compensacion por averia ' end) || p_inc.code,
          'cupon','percent',p_pct,0,now(), now() + (v_days || ' days')::interval,
          1,1,0,'all',false,v_uid,true);
  return v_code;
end $function$
;
CREATE OR REPLACE FUNCTION public.ts_incident_create(p_item uuid, p_severity text, p_description text, p_photo_path text DEFAULT NULL::text)
 RETURNS ts_incidents
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
declare v_it record; v_ord record; v_cfg jsonb; v_pct numeric := 0; v_cap numeric; v_inc ts_incidents; v_func boolean;
        v_cust uuid; v_phase public.ts_custody_phase; v_area text;
begin
  if p_severity not in ('leve','moderado','grave','no_funcional') then raise exception 'Gravedad no válida'; end if;
  if coalesce(trim(p_description),'') = '' then raise exception 'Describe el daño'; end if;

  select * into v_it from ts_order_items where id = p_item;
  if not found then raise exception 'La línea del pedido no existe'; end if;
  select * into v_ord from ts_orders where id = v_it.order_id;

  if not ts_is_staff() and v_ord.courier_id is distinct from auth.uid() then
    raise exception 'Solo el personal o el transportista asignado reporta contingencias' using errcode='42501';
  end if;

  if v_ord.status in ('entregado','cancelado','reembolsado') then
    raise exception 'El pedido ya está en estado %', v_ord.status;
  end if;
  if exists (select 1 from ts_incidents where order_item_id = p_item and status not in ('resuelto','anulado')) then
    raise exception 'Esa línea ya tiene una contingencia abierta';
  end if;

  v_cfg := ts_incident_cfg();
  v_func := p_severity <> 'no_funcional';
  if v_func then v_pct := coalesce((v_cfg->>p_severity)::numeric, 0); end if;

  select contingency_cap into v_cap from ts_products where id = v_it.product_id;
  if v_cap is not null and v_pct > v_cap then v_pct := v_cap; end if;

  insert into ts_incidents (order_id, order_item_id, product_id, sku, product_name, qty,
      severity, functional, description, unit_price, discount_pct, discount_amount, reported_by)
  values (v_it.order_id, v_it.id, v_it.product_id, v_it.sku, v_it.name, v_it.qty,
      p_severity::ts_incident_severity, v_func, p_description, v_it.unit_price, v_pct,
      round(v_it.unit_price * v_it.qty * v_pct / 100.0, 2), auth.uid())
  returning * into v_inc;

  -- la fase y la responsabilidad salen del acta vigente, no de quien reporta
  select c.id, c.phase, c.to_area into v_cust, v_phase, v_area
    from ts_custody c where c.order_id = v_it.order_id
    order by c.signed_at desc limit 1;
  if v_phase is null then
    if v_ord.status = 'en_ruta' then
      v_phase := 'en_ruta'; v_area := 'transporte';
    else
      v_phase := 'bodega_interna'; v_area := 'bodega';
    end if;
  end if;
  update ts_incidents set phase = v_phase, custody_id = v_cust, area_responsable = v_area
   where id = v_inc.id;
  v_inc.phase := v_phase;

  if p_photo_path is not null then
    insert into ts_incident_docs (incident_id, kind, file_path, uploaded_by)
    values (v_inc.id, 'foto', p_photo_path, auth.uid());
  end if;

  insert into ts_incident_events (incident_id, to_status, note, user_id)
  values (v_inc.id, 'reportado', 'Daño ' || p_severity || ': ' || p_description, auth.uid());
  return v_inc;
end $function$
;
CREATE OR REPLACE FUNCTION public.ts_incident_create_group(p_items uuid[], p_severity text, p_description text, p_photo_path text DEFAULT NULL::text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
declare
  v_group uuid := gen_random_uuid();
  v_inc ts_incidents;
  v_res jsonb := '[]'::jsonb;
  v_it uuid;
  v_ord uuid;
begin
  if coalesce(array_length(p_items, 1), 0) = 0 then
    raise exception 'Marcá al menos un producto';
  end if;

  select order_id into v_ord from ts_order_items where id = p_items[1];
  if v_ord is null then raise exception 'La línea del pedido no existe'; end if;
  if exists (select 1 from ts_order_items where id = any(p_items) and order_id <> v_ord) then
    raise exception 'Los productos deben ser del mismo pedido';
  end if;

  foreach v_it in array p_items loop
    -- reutiliza las validaciones y el cálculo de descuento de siempre
    v_inc := ts_incident_create(v_it, p_severity, p_description, p_photo_path);
    update ts_incidents set group_id = v_group where id = v_inc.id;
    insert into ts_incident_items (incident_id, order_item_id, qty_damaged, severity)
      select v_inc.id, v_it, coalesce(q.qty, 1), p_severity::ts_incident_severity
      from ts_order_items q where q.id = v_it
      on conflict (incident_id, order_item_id) do nothing;
    v_res := v_res || jsonb_build_object('id', v_inc.id, 'code', v_inc.code, 'product_name', v_inc.product_name);
  end loop;

  return jsonb_build_object('group_id', v_group, 'productos', array_length(p_items, 1), 'casos', v_res);
end $function$
;
CREATE OR REPLACE FUNCTION public.ts_incident_decide(p_token uuid, p_action text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
declare
  v_o ts_incident_offers; v_i ts_incidents; v_ord ts_orders; v_ok boolean;
  v_pay text; v_reembolso numeric := 0; v_cupon text; v_alerta uuid;
  v_kind text; v_title text; v_body text; v_need_bank boolean := false;
  v_hay_otros int;
begin
  select * into v_o from ts_incident_offers where token = p_token;
  if not found then raise exception 'Enlace no valido'; end if;
  select * into v_i from ts_incidents where id = v_o.incident_id for update;
  if v_o.answered_at is not null then raise exception 'Ya registramos tu respuesta'; end if;
  if v_i.status not in ('notificado') then raise exception 'Esta contingencia ya no admite respuesta'; end if;

  select exists (select 1 from jsonb_array_elements(v_o.options) e where e->>'action' = p_action) into v_ok;
  if not v_ok then raise exception 'Esa opcion no se te ofrecio'; end if;

  select * into v_ord from ts_orders where id = v_i.order_id;
  v_pay := coalesce(v_ord.payment_method, 'efectivo');
  select count(*) into v_hay_otros from ts_order_items where order_id = v_i.order_id and id <> v_i.order_item_id;

  update ts_incidents set customer_action = p_action::ts_incident_action, decided_at = now(), updated_at = now()
   where id = v_i.id;
  update ts_incident_offers set answered_at = now() where id = v_o.id;

  if p_action = 'aceptar_averia' then
    v_reembolso := v_i.discount_amount;

    if v_pay = 'transferencia' then
      -- el cliente ya pago por transferencia: hay que devolverle, y necesita dar su cuenta
      update ts_incidents set status='esperando_datos', refund_amount=v_reembolso, updated_at=now()
       where id = v_i.id;
      v_need_bank := true;
      insert into ts_incident_events (incident_id, from_status, to_status, note)
      values (v_i.id,'notificado','esperando_datos','Cliente acepta con descuento; falta su cuenta bancaria');
      return jsonb_build_object('ok',true,'action',p_action,'need_bank',true,
        'amount', v_reembolso, 'payment', v_pay,
        'mensaje','Pedile al cliente los datos de su cuenta para transferirle $' || v_reembolso);
    end if;

    if v_pay in ('tarjeta','wompi') then
      v_kind := 'tarjeta';
      v_title := 'Reembolso a tarjeta por $' || v_reembolso;
      v_body := 'El cliente aceptó el producto con avería. Devolver por la pasarela a su tarjeta.';
    else
      v_kind := 'efectivo';
      v_title := 'Autorizar devolución en efectivo de $' || v_reembolso;
      v_body := 'El cliente aceptó el producto con avería. El transportista devuelve el efectivo al entregar.';
    end if;

    update ts_incidents set status='resuelto', refund_amount=v_reembolso,
           refund_reference = v_kind, resolved_at=now(), resolved_by=auth.uid(), updated_at=now()
     where id = v_i.id;
    insert into ts_incident_events (incident_id, from_status, to_status, note)
    values (v_i.id,'notificado','resuelto','Cliente aceptó con descuento · devolución por ' || v_kind);

    insert into ts_admin_alerts (kind, order_id, incident_id, title, body, amount, payload)
    values (v_kind, v_ord.id, v_i.id, v_title, v_body, v_reembolso,
            jsonb_build_object('producto', v_i.product_name, 'pct', v_i.discount_pct, 'pago', v_pay))
    returning id into v_alerta;

    return jsonb_build_object('ok',true,'action',p_action,'need_bank',false,
      'amount', v_reembolso, 'payment', v_pay, 'metodo', v_kind, 'alerta', v_alerta,
      'mensaje', case when v_kind='efectivo'
        then 'Entregale $' || v_reembolso || ' en efectivo y pedile que firme el acta'
        else 'Listo: el descuento se devuelve a su tarjeta' end);
  end if;

  if p_action = 'sustituir' then
    update ts_incidents set status='resuelto', resolved_at=now(), resolved_by=auth.uid(),
           refund_reference='reagenda', updated_at=now() where id = v_i.id;
    insert into ts_incident_events (incident_id, from_status, to_status, note)
    values (v_i.id,'notificado','resuelto','Cliente pide cambio; entrega reagendada');
    insert into ts_admin_alerts (kind, order_id, incident_id, title, body, payload)
    values ('reagenda', v_ord.id, v_i.id,
      'Reagendar entrega · ' || v_i.product_name,
      'El cliente pidió cambio por uno nuevo. Reprogramar en la próxima ventana.',
      jsonb_build_object('producto', v_i.product_name));
    return jsonb_build_object('ok',true,'action',p_action,'mensaje','Se reagenda la entrega con un producto nuevo');
  end if;

  -- cancelaciones
  if p_action = 'cancelar_item' then
    v_reembolso := round(v_i.unit_price * v_i.qty, 2);
  else
    v_reembolso := coalesce(v_ord.total, 0);
  end if;

  v_cupon := ts_disculpa_coupon(v_ord.user_id, v_ord.id, v_reembolso);

  update ts_incidents set status='resuelto', refund_amount=v_reembolso, coupon_code=v_cupon,
         resolved_at=now(), resolved_by=auth.uid(), updated_at=now() where id = v_i.id;

  if p_action = 'cancelar_todo' then
    update ts_orders set status='cancelado', cancelled_at=now(), updated_at=now() where id = v_ord.id;
    insert into ts_order_events (order_id, from_status, to_status, note, user_id)
    values (v_ord.id, v_ord.status, 'cancelado', 'El cliente canceló el pedido en la entrega por producto dañado', auth.uid());
  end if;

  insert into ts_incident_events (incident_id, from_status, to_status, note)
  values (v_i.id,'notificado','resuelto',
    'Cliente canceló ' || case when p_action='cancelar_todo' then 'todo el pedido' else 'ese producto' end
    || ' · devolución $' || v_reembolso || coalesce(' · cupón ' || v_cupon, ''));

  insert into ts_admin_alerts (kind, order_id, incident_id, title, body, amount, payload)
  values ('cancelacion', v_ord.id, v_i.id,
    'Canceló por producto dañado · devolver $' || v_reembolso,
    case when p_action='cancelar_todo' then 'Canceló todo el pedido.' else 'Canceló solo ' || v_i.product_name || '.' end
    || coalesce(' Se le emitió el cupón ' || v_cupon || '.', ''),
    v_reembolso, jsonb_build_object('producto', v_i.product_name, 'cupon', v_cupon, 'pago', v_pay, 'total', p_action='cancelar_todo'));

  return jsonb_build_object('ok',true,'action',p_action,'amount',v_reembolso,
    'cupon', v_cupon, 'payment', v_pay,
    'mensaje', case when p_action='cancelar_todo' then 'Pedido cancelado' else 'Producto cancelado, el resto se entrega' end
      || coalesce(' · le enviamos el cupón ' || v_cupon, ''));
end $function$
;
CREATE OR REPLACE FUNCTION public.ts_incident_decide(p_id uuid, p_action text, p_pago text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
declare i ts_incidents; v_opts jsonb; v_monto numeric; v_pct int; v_ok boolean := false;
begin
  select * into i from ts_incidents where id = p_id for update;
  if not found then raise exception 'No encontrado'; end if;
  if not (ts_is_staff() or exists (select 1 from ts_orders o where o.id = i.order_id and o.user_id = auth.uid())) then
    raise exception 'No autorizado' using errcode='42501';
  end if;
  if i.status::text not in ('notificado','decidido') then
    raise exception 'El caso no está en oferta (está en %)', i.status;
  end if;

  v_opts := coalesce(i.offer_snapshot, '{}'::jsonb);
  select true into v_ok from jsonb_array_elements(coalesce(v_opts->'options','[]'::jsonb)) e
   where e->>'action' = p_action limit 1;
  if not coalesce(v_ok,false) then raise exception 'Esa opción no se le ofreció al cliente'; end if;
  if p_action = 'descuento' and coalesce(p_pago,'') not in ('efectivo','transferencia','cupon') then
    raise exception 'Elegí cómo recibir el descuento: efectivo, transferencia o cupón';
  end if;

  v_pct := coalesce((v_opts->>'pct')::int, ts_incident_compensation(i.severity));
  v_monto := coalesce((v_opts->>'monto')::numeric,
    round(coalesce(i.unit_price,0) * v_pct / 100.0, 2));

  update ts_incidents set
    customer_action = p_action::ts_incident_action,
    compensation_mode = case when p_action='descuento' then p_pago else null end,
    discount_pct = case when p_action='descuento' then v_pct else discount_pct end,
    discount_amount = case when p_action='descuento' then v_monto else discount_amount end,
    status = 'decidido'::ts_incident_status, decided_at = now()
   where id = p_id;

  insert into ts_order_events(order_id, note, user_id)
  values (i.order_id, 'El cliente eligió: ' || p_action ||
          case when p_action='descuento' then ' (' || p_pago || ')' else '' end ||
          ' · ' || i.product_name, auth.uid());

  return jsonb_build_object('ok',true,'action',p_action,'monto',v_monto,'mode',p_pago,
    'requiere_pago_en_mano', p_action='descuento' and p_pago='efectivo');
end $function$
;
CREATE OR REPLACE FUNCTION public.ts_incident_execute(p_id uuid, p_reserve boolean DEFAULT true)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
declare i ts_incidents; pr ts_products; v_repl uuid; v_mensaje text;
begin
  -- auth.uid() nulo = llamada del sistema (barrido de vencimientos)
  if auth.uid() is not null and not ts_is_staff() then
    raise exception 'Solo el personal' using errcode='42501';
  end if;
  select * into i from ts_incidents where id = p_id for update;
  if not found then raise exception 'No encontrado'; end if;
  if i.status::text <> 'decidido' then raise exception 'El caso no está decidido (está en %)', i.status; end if;
  if i.resolved_at is not null then return jsonb_build_object('ok',true,'ya_resuelto',true); end if;
  select * into pr from ts_products where id = i.product_id;

  if i.customer_action = 'descuento' then
    if i.compensation_mode = 'cupon' then
      v_mensaje := 'Cupón del ' || coalesce(i.discount_pct,0) || '% emitido por $' || coalesce(i.discount_amount,0);
      update ts_incidents set coupon_code = 'DAÑO-' || upper(substr(md5(id::text),1,6)) where id = p_id;
    else
      v_mensaje := 'Compensación de $' || coalesce(i.discount_amount,0) || ' (' || coalesce(i.compensation_mode,'pendiente') || ')';
    end if;
    update ts_incidents set status='resuelto'::ts_incident_status, resolved_at=now(),
      resolved_by=auth.uid() where id=p_id;

  elsif i.customer_action = 'sustituir' then
    if coalesce(pr.stock,0) < 1 then
      raise exception 'No hay stock normal para sustituir: revisá el inventario';
    end if;
    update ts_products set stock = stock - 1 where id = pr.id;
    insert into ts_replacements (incident_id, order_id, order_item_id, user_id, product_id,
        product_name, qty, status, point_id, reason, issued_at, notes)
    select i.id, i.order_id, i.order_item_id, o.user_id, i.product_id, i.product_name, 1,
           'pendiente', o.pickup_point_id, 'contingencia', now(), 'Reservada por sustitución'
      from ts_orders o where o.id = i.order_id
    returning id into v_repl;
    v_mensaje := 'Unidad reservada. El cliente debe elegir día de entrega.';
    update ts_incidents set status='resuelto'::ts_incident_status, resolved_at=now(),
      resolved_by=auth.uid(), replacement_sku = i.sku where id=p_id;

  elsif i.customer_action = 'esperar' then
    insert into ts_replacements (incident_id, order_id, order_item_id, user_id, product_id,
        product_name, qty, status, point_id, reason, notes)
    select i.id, i.order_id, i.order_item_id, o.user_id, i.product_id, i.product_name, 1,
           'pendiente', o.pickup_point_id, 'contingencia', 'Esperando reposición de stock'
      from ts_orders o where o.id = i.order_id
    returning id into v_repl;
    update ts_incidents set status='esperando_stock'::ts_incident_status where id=p_id;
    v_mensaje := 'En lista de espera. Se avisa cuando entre el stock.';

  else
    update ts_incidents set status='resuelto'::ts_incident_status, resolved_at=now(),
      resolved_by=auth.uid(), refund_amount = coalesce(unit_price,0),
      coupon_code = 'DISCULPA-' || upper(substr(md5(id::text),1,6)) where id=p_id;
    v_mensaje := 'Reembolso de $' || coalesce(i.unit_price,0) || ' + cupón de disculpa del 20%';
  end if;

  insert into ts_order_events(order_id, note, user_id)
  values (i.order_id, 'Resolución: ' || v_mensaje, auth.uid());

  return jsonb_build_object('ok',true,'mensaje',v_mensaje,'replacement_id',v_repl);
end $function$
;
CREATE OR REPLACE FUNCTION public.ts_incident_expire()
 RETURNS integer
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
declare v_n int;
begin
  update ts_incidents set notes = coalesce(notes,'') || ' [aviso vencido]', updated_at = now()
   where status = 'notificado' and expires_at < now();
  get diagnostics v_n = row_count;
  return v_n;
end $function$
;
CREATE OR REPLACE FUNCTION public.ts_incident_liquidation_pct(p_severity ts_incident_severity)
 RETURNS integer
 LANGUAGE sql
 IMMUTABLE
AS $function$
  select case p_severity when 'leve' then 30 else 50 end;
$function$
;
CREATE OR REPLACE FUNCTION public.ts_incident_log_event()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
begin
  if tg_op = 'INSERT' then
    insert into ts_order_events (order_id, note, user_id)
    values (new.order_id,
      'Contingencia reportada (' || coalesce(new.severity::text, 'otro') || ') · ' ||
      coalesce(new.product_name, 'producto') ||
      case when new.description is not null and length(trim(new.description)) > 0
           then ': ' || left(trim(new.description), 120) else '' end,
      auth.uid());
    return new;
  end if;

  if new.customer_action is not null
     and old.customer_action is distinct from new.customer_action then
    insert into ts_order_events (order_id, note, user_id)
    values (new.order_id,
      'El cliente eligió: ' || case new.customer_action
        when 'aceptar_averia' then 'acepta la avería con descuento'
        when 'sustituir' then 'sustitución por un producto nuevo'
        when 'cancelar_item' then 'cancelar solo este producto'
        when 'cancelar_todo' then 'cancelar todo el pedido'
        else new.customer_action::text end ||
      ' · ' || coalesce(new.product_name, 'producto'),
      auth.uid());
  end if;
  return new;
end $function$
;
CREATE OR REPLACE FUNCTION public.ts_incident_offer(p_id uuid, p_options jsonb DEFAULT NULL::jsonb)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
declare i ts_incidents; v_snap jsonb; v_desc jsonb; v_limite timestamptz; v_dia date; v_tok uuid;
begin
  if not ts_is_staff() then raise exception 'Solo el personal' using errcode='42501'; end if;
  select * into i from ts_incidents where id = p_id for update;
  if not found then raise exception 'No encontrado'; end if;

  if i.status::text = 'reportado' and not coalesce(i.requires_approval, false) then
    if not exists (select 1 from ts_incident_docs where incident_id = p_id) then
      raise exception 'Sube la foto del daño antes de enviarlo al cliente';
    end if;
    update ts_incidents set authorized_by = auth.uid(), authorized_at = now() where id = p_id;
    select * into i from ts_incidents where id = p_id;
  elsif i.status::text <> 'autorizado' and i.status::text <> 'notificado' then
    raise exception 'El caso no está autorizado (está en %)', i.status;
  end if;

  if p_options is null then
    v_snap := coalesce(nullif(i.offer_snapshot, '{}'::jsonb), ts_incident_options(p_id));
  else
    if jsonb_typeof(p_options) <> 'array' or jsonb_array_length(p_options) = 0 then
      raise exception 'La oferta necesita al menos una opción';
    end if;
    if jsonb_array_length(p_options) > 6 then raise exception 'Máximo 6 opciones'; end if;
    if exists (select 1 from jsonb_array_elements(p_options) e
               where not (e ? 'action') or not (e ? 'label')) then
      raise exception 'Cada opción necesita acción y texto';
    end if;
    v_snap := ts_incident_options(p_id) || jsonb_build_object('options', p_options);
    select e into v_desc from jsonb_array_elements(p_options) e where e->>'action' = 'descuento' limit 1;
    if v_desc is not null then
      v_snap := v_snap || jsonb_build_object(
        'pct', coalesce((v_desc->>'pct')::numeric, (v_snap->>'pct')::numeric),
        'monto', coalesce((v_desc->>'monto')::numeric, (v_snap->>'monto')::numeric));
      update ts_incidents set
        discount_pct = coalesce((v_desc->>'pct')::numeric, discount_pct),
        discount_amount = coalesce((v_desc->>'monto')::numeric, discount_amount)
      where id = p_id;
    end if;
  end if;

  v_dia := (now() at time zone 'America/El_Salvador')::date;
  v_limite := ((ts_next_delivery_day(v_dia) + time '23:59:59') at time zone 'America/El_Salvador');

  -- el enlace que recibe el cliente (esta fila es la que lee ts_incident_public)
  insert into ts_incident_offers (incident_id, options)
  values (p_id, coalesce(v_snap->'options', '[]'::jsonb))
  returning token into v_tok;

  update ts_incidents set status='notificado'::ts_incident_status, offered_at=now(),
    expires_at=v_limite, offer_snapshot = v_snap where id = p_id;

  insert into ts_order_events(order_id, note, user_id)
  values (i.order_id, 'Opciones ofrecidas al cliente · ' || i.product_name ||
          ' · vence ' || to_char(v_limite at time zone 'America/El_Salvador','DD/MM HH24:MI'), auth.uid());

  return jsonb_build_object('ok',true,'token',v_tok,'expires_at',v_limite,'options',v_snap);
end $function$
;
CREATE OR REPLACE FUNCTION public.ts_incident_options(p_incident_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
declare
  i ts_incidents; pr ts_products;
  v_pct int; v_amount numeric; v_opts jsonb := '[]'::jsonb;
  v_stock int; v_reemplazo text; v_base numeric;
  v_aprueba boolean := false; v_motivo text; v_perdida numeric := 0;
begin
  select * into i from ts_incidents where id = p_incident_id;
  if not found then raise exception 'Incidencia no encontrada'; end if;
  select * into pr from ts_products where id = i.product_id;
  if not found then raise exception 'Producto no encontrado'; end if;

  -- base: lo que el cliente pagó en este pedido, no el precio de hoy
  v_base := coalesce(i.unit_price, pr.price, 0);
  v_pct := ts_incident_compensation(i.severity);
  v_amount := round(v_base * v_pct / 100.0, 2);
  v_stock := coalesce(pr.stock, 0);

  v_reemplazo := case when v_stock > 0 then 'hoy'
                      when coalesce(pr.product_kind,'unico') = 'ciclico' then 'espera'
                      else 'no' end;

  if v_reemplazo = 'no' then
    v_aprueba := true; v_motivo := 'Reembolso obligatorio: es pieza única sin stock';
  end if;
  -- sin tope por precio: la pérdida real es lo que cuesta la decisión
  v_perdida := case when v_reemplazo = 'hoy' then v_base else v_amount end;
  if i.severity in ('grave','no_funcional') then
    v_aprueba := true;
    v_motivo := coalesce(nullif(v_motivo,''),'') ||
      case when v_motivo is null then 'Validar daño ' || i.severity else ' · validar daño' end;
  end if;
  if v_perdida > 0 then
    v_motivo := coalesce(v_motivo || ' · pérdida estimada $' || v_perdida, v_motivo);
  end if;

  if i.severity <> 'no_funcional' then
    v_opts := v_opts || jsonb_build_array(jsonb_build_object(
      'action','descuento', 'label','Quedármelo con ' || v_pct || '% de descuento',
      'detalle','$' || v_amount || ' a mi favor', 'monto', v_amount, 'pct', v_pct,
      'pago', jsonb_build_array('efectivo','transferencia','cupon')));
  end if;

  if v_reemplazo = 'hoy' then
    v_opts := v_opts || jsonb_build_array(jsonb_build_object(
      'action','sustituir','label','Cambiarlo por uno nuevo',
      'detalle','Entregamos en uno de los 2 próximos días de entrega'));
  elsif v_reemplazo = 'espera' then
    v_opts := v_opts || jsonb_build_array(jsonb_build_object(
      'action','esperar','label','Esperar que entre el producto',
      'detalle','Te avisamos cuando llegue y agendás la entrega'));
  end if;

  v_opts := v_opts || jsonb_build_array(jsonb_build_object(
    'action','reembolso','label','Devolverme el dinero',
    'detalle','$' || v_base || ' en total' ||
      case when v_reemplazo = 'no' then ' + cupón del 20%' else '' end));

  return jsonb_build_object('options', v_opts, 'severity', i.severity,
    'pct', v_pct, 'monto', v_amount, 'base', v_base, 'stock', v_stock,
    'kind', coalesce(pr.product_kind,'unico'), 'reemplazo', v_reemplazo,
    'requires_approval', v_aprueba, 'approval_reason', nullif(trim(coalesce(v_motivo,'')),''),
    'liquidation_pct', ts_incident_liquidation_pct(i.severity));
end $function$
;
CREATE OR REPLACE FUNCTION public.ts_incident_public(p_token uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
declare v_o ts_incident_offers; v_i ts_incidents; v_ord ts_orders;
begin
  select * into v_o from ts_incident_offers where token = p_token;
  if not found then raise exception 'Enlace no valido'; end if;
  select * into v_i from ts_incidents where id = v_o.incident_id;
  select * into v_ord from ts_orders where id = v_i.order_id;
  update ts_incident_offers set viewed_at = coalesce(viewed_at, now()) where id = v_o.id;
  return jsonb_build_object(
    'folio', v_i.code, 'estado', v_i.status, 'pedido', v_ord.code,
    'cliente', v_ord.customer_name, 'producto', v_i.product_name, 'sku', v_i.sku,
    'severidad', v_i.severity, 'descripcion', v_i.description,
    'descuento_pct', v_i.discount_pct, 'descuento_monto', v_i.discount_amount,
    'expira', v_i.expires_at, 'opciones', v_o.options,
    'respondido', v_o.answered_at is not null, 'decision', v_i.customer_action, 'decidido', v_i.decided_at);
end $function$
;
CREATE OR REPLACE FUNCTION public.ts_incident_report(p_item uuid, p_severity ts_incident_severity, p_description text, p_photo_path text DEFAULT NULL::text, p_units integer DEFAULT 1)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
declare
  o ts_orders; it ts_order_items; pr ts_products;
  v_uid uuid := auth.uid(); v_opts jsonb; v_liq int; v_precio numeric; v_id uuid; v_aprueba boolean;
begin
  if not ts_is_courier() and not ts_is_staff() then
    raise exception 'Solo el transportista o el personal' using errcode='42501';
  end if;

  select * into it from ts_order_items where id = p_item;
  if not found then raise exception 'El producto no está en el pedido'; end if;
  select * into o from ts_orders where id = it.order_id;
  if not found then raise exception 'Pedido no encontrado'; end if;
  select * into pr from ts_products where id = it.product_id;

  if p_description is null or length(trim(p_description)) < 10 then
    raise exception 'Describí qué pasó (mínimo 10 caracteres)';
  end if;
  if p_severity in ('grave','no_funcional') and coalesce(p_photo_path,'') = '' then
    raise exception 'En daño grave o que no funciona, la foto es obligatoria';
  end if;

  select id into v_id from ts_incidents
   where order_item_id = p_item and status not in ('resuelto','anulado')
   order by created_at desc limit 1;

  if v_id is not null then
    update ts_incidents set severity = p_severity, description = trim(p_description),
      units_damaged = coalesce(p_units,1), qty = coalesce(p_units,1),
      notes = coalesce(p_photo_path, notes), updated_at = now()
     where id = v_id;
  else
    insert into ts_incidents (order_id, order_item_id, product_id, sku, product_name, qty,
        severity, functional, description, unit_price, status, reported_by, units_damaged, notes)
    values (o.id, it.id, it.product_id, it.sku, it.name, coalesce(p_units,1),
        p_severity, p_severity <> 'no_funcional', trim(p_description),
        coalesce(it.unit_price, pr.price), 'reportado'::ts_incident_status, v_uid,
        coalesce(p_units,1), p_photo_path)
    returning id into v_id;
  end if;

  v_liq := ts_incident_liquidation_pct(p_severity);
  v_precio := round(coalesce(pr.price, it.unit_price) * (100 - v_liq) / 100.0, 2);

  update ts_products set
     stock = greatest(coalesce(stock,0) - coalesce(p_units,1), 0),
     stock_damaged = coalesce(stock_damaged,0) + coalesce(p_units,1),
     damaged_price = v_precio
   where id = pr.id;

  update ts_incidents set liquidation_pct = v_liq where id = v_id;

  v_opts := ts_incident_options(v_id);
  v_aprueba := (v_opts->>'requires_approval')::boolean;

  update ts_incidents set
     offer_snapshot = v_opts,
     requires_approval = v_aprueba,
     approval_reason = v_opts->>'approval_reason',
     status = (case when v_aprueba then 'reportado' else 'autorizado' end)::ts_incident_status
   where id = v_id;

  insert into ts_order_events (order_id, note, user_id)
  values (o.id, 'Daño reportado · ' || it.name || ' · ' || p_severity || ' · ' ||
          coalesce(p_units,1) || ' u. · ' || trim(p_description), v_uid);

  return jsonb_build_object('id', v_id, 'options', v_opts,
    'requires_approval', v_aprueba, 'approval_reason', v_opts->>'approval_reason');
end $function$
;
CREATE OR REPLACE FUNCTION public.ts_incident_resolve(p_id uuid)
 RETURNS ts_incidents
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
declare v_inc ts_incidents; v_ord ts_orders; v_dmg uuid; v_refund numeric := 0;
        v_coupon text; v_costo numeric; v_disc_pct numeric;
begin
  if not ts_is_admin() then raise exception 'Solo el CEO resuelve contingencias' using errcode='42501'; end if;
  select * into v_inc from ts_incidents where id = p_id for update;
  if not found then raise exception 'Contingencia no encontrada'; end if;
  if v_inc.status <> 'decidido' then raise exception 'El cliente aun no ha decidido'; end if;
  select * into v_ord from ts_orders where id = v_inc.order_id;
  select coalesce(cost,0) into v_costo from ts_product_costs where product_id = v_inc.product_id;

  if v_inc.customer_action = 'sustituir' then
    if coalesce((select stock from ts_products where id = v_inc.product_id),0) < 1 then
      raise exception 'Ya no hay stock para sustituir: usa el descuento o la cancelacion';
    end if;
    update ts_products set stock = stock - 1 where id = v_inc.product_id;
    insert into ts_inventory_movements (product_id, delta, reason, note, user_id)
    values (v_inc.product_id, -1, 'ajuste', 'Sustitucion por contingencia ' || v_inc.code, auth.uid());
    insert into ts_damaged_stock (product_id, sku, name, qty, cost, severity, incident_id, notes)
    values (v_inc.product_id, v_inc.sku, v_inc.product_name, 1, v_costo, v_inc.severity, v_inc.id,
            'Retirada por sustitucion ' || v_inc.code)
    returning id into v_dmg;
    update ts_incidents set damaged_stock_id = v_dmg, replacement_sku = v_inc.sku where id = p_id;

  elsif v_inc.customer_action = 'aceptar_averia' then
    v_disc_pct := v_inc.discount_pct;
    v_coupon := ts_incident_coupon(v_inc, v_disc_pct, 'averia');
    update ts_incidents set coupon_code = v_coupon where id = p_id;

  elsif v_inc.customer_action in ('cancelar_item','cancelar_todo') then
    insert into ts_damaged_stock (product_id, sku, name, qty, cost, severity, incident_id, notes)
    values (v_inc.product_id, v_inc.sku, v_inc.product_name, 1, v_costo, v_inc.severity, v_inc.id,
            'Retirada por cancelacion ' || v_inc.code)
    returning id into v_dmg;
    update ts_incidents set damaged_stock_id = v_dmg where id = p_id;

    if v_inc.customer_action = 'cancelar_item' then
      v_refund := round(v_inc.unit_price * v_inc.qty, 2);
      if v_inc.qty > 1 and v_inc.order_item_id is not null then
        update ts_order_items set qty = qty - 1, line_total = unit_price * (qty - 1)
         where id = v_inc.order_item_id;
      elsif v_inc.order_item_id is not null then
        delete from ts_order_items where id = v_inc.order_item_id;
      end if;
      update ts_orders o set
        subtotal = coalesce((select sum(line_total) from ts_order_items where order_id = o.id), 0),
        total = coalesce((select sum(line_total) from ts_order_items where order_id = o.id), 0) - o.discount + o.shipping_cost,
        updated_at = now()
      where o.id = v_ord.id;
      if not exists (select 1 from ts_order_items where order_id = v_ord.id) then
        update ts_orders set status = 'cancelado', cancelled_at = now() where id = v_ord.id;
      end if;
    else
      v_refund := v_ord.total;
      update ts_orders set status = 'reembolsado', cancelled_at = now(), updated_at = now()
       where id = v_ord.id;
    end if;

    insert into ts_payments (order_id, provider, status, amount, reference, raw)
    values (v_ord.id, 'reembolso_contingencia', 'reembolsado', v_refund, 'CON ' || v_inc.code,
            jsonb_build_object('incident', v_inc.code, 'accion', v_inc.customer_action,
                               'metodo_original', (select provider from ts_payments where order_id = v_ord.id and status='aprobado' order by created_at limit 1)));

    v_coupon := ts_incident_coupon(v_inc, coalesce((ts_incident_cfg()->>'coupon_value')::numeric, 5), 'disculpa');
  end if;

  update ts_incidents set status = 'resuelto', resolved_at = now(), resolved_by = auth.uid(),
         refund_amount = v_refund, coupon_code = coalesce(v_coupon, coupon_code), updated_at = now()
   where id = p_id returning * into v_inc;

  insert into ts_incident_events (incident_id, from_status, to_status, note, user_id)
  values (p_id, 'decidido', 'resuelto',
          'Resuelto: ' || v_inc.customer_action ||
          case when v_refund > 0 then ' · reembolso ' || v_refund else '' end ||
          case when v_coupon is not null then ' · cupon ' || v_coupon else '' end,
          auth.uid());
  return v_inc;
end $function$
;
CREATE OR REPLACE FUNCTION public.ts_is_accountant()
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
  select exists (select 1 from ts_profiles p where p.id = auth.uid()
                 and p.role in ('admin','contador'));
$function$
;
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
$function$
;
CREATE OR REPLACE FUNCTION public.ts_is_cashier()
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
  select exists (select 1 from ts_profiles p where p.id = auth.uid()
                 and p.role in ('admin','operador','cajero','vendedor'));
$function$
;
CREATE OR REPLACE FUNCTION public.ts_is_courier()
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
  select exists (select 1 from ts_profiles p where p.id = auth.uid() and p.role = 'transportista');
$function$
;
CREATE OR REPLACE FUNCTION public.ts_is_manager()
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
  select exists (select 1 from ts_profiles p where p.id = auth.uid() and p.role in ('admin','operador'));
$function$
;
CREATE OR REPLACE FUNCTION public.ts_is_marketing()
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
  select exists (
    select 1 from ts_profiles p
     where p.id = auth.uid()
       and p.role in ('admin','community_manager')
  );
$function$
;
CREATE OR REPLACE FUNCTION public.ts_is_member(p_conv uuid)
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
  select exists (select 1 from ts_conversation_members m
                 where m.conversation_id = p_conv and m.user_id = auth.uid());
$function$
;
CREATE OR REPLACE FUNCTION public.ts_is_staff()
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
  select exists (select 1 from ts_profiles p where p.id = auth.uid()
                 and p.role in ('admin','operador','cajero','vendedor'));
$function$
;
CREATE OR REPLACE FUNCTION public.ts_issue_replacement_qr(p_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
declare r ts_replacements; v_qr text;
begin
  if not ts_is_staff() then raise exception 'Solo el personal emite etiquetas' using errcode='42501'; end if;
  select * into r from ts_replacements where id = p_id for update;
  if not found then raise exception 'No encontrado'; end if;
  if r.status in ('cancelado','entregado') then raise exception 'Ese reemplazo ya está cerrado'; end if;
  v_qr := coalesce(r.qr_code, 'REP-' || upper(substr(md5(gen_random_uuid()::text),1,6)));
  update ts_replacements set qr_code = v_qr, issued_at = now(), updated_at = now() where id = p_id;
  if r.qr_code is null then
    insert into ts_order_events (order_id, note, user_id)
    values (r.order_id, 'Etiqueta de reemplazo emitida: ' || v_qr, auth.uid());
  end if;
  return jsonb_build_object('ok', true, 'qr_code', v_qr);
end $function$
;
CREATE OR REPLACE FUNCTION public.ts_journey_locks()
 RETURNS TABLE(slot_date date, bloque text, point_id uuid)
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
  with primero as (
    select distinct on (s.slot_date)
           s.slot_date,
           ts_slot_block(s.start_time) as bloque,
           o.pickup_point_id as punto
    from ts_orders o
    join ts_delivery_slots s on s.id = o.slot_id
    where o.status not in ('cancelado','reembolsado')
      and o.pickup_point_id is not null
      and s.slot_date >= (now() at time zone 'America/El_Salvador')::date
    order by s.slot_date, o.created_at
  )
  select f.slot_date, f.bloque, f.punto
  from primero f
  union all
  select f.slot_date,
         case when f.bloque = 'manana' then 'tarde' else 'manana' end,
         (select p.id from ts_pickup_points p
           where p.active and p.id <> f.punto
           order by p.name
           limit 1)
  from primero f
  where exists (select 1 from ts_pickup_points p2 where p2.active and p2.id <> f.punto);
$function$
;
CREATE OR REPLACE FUNCTION public.ts_journey_route(p_day date, p_block text)
 RETURNS jsonb
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
  select coalesce(jsonb_agg(jsonb_build_object('name', x.name, 'rank', x.sort) order by x.sort), '[]'::jsonb)
  from (
    select distinct pp.name, pp.sort
    from ts_orders o
    join ts_delivery_slots s on s.id = o.slot_id
    join ts_pickup_points pp on pp.id = o.pickup_point_id
    where s.slot_date = p_day
      and ts_slot_block(s.start_time) = p_block
      and o.status not in ('cancelado','reembolsado','no_show')
  ) x;
$function$
;
CREATE OR REPLACE FUNCTION public.ts_list_couriers()
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
begin
  if not ts_is_staff() then
    raise exception 'Solo el personal puede ver los repartidores' using errcode = '42501';
  end if;
  return coalesce((
    select jsonb_agg(jsonb_build_object(
      'id', p.id, 'full_name', p.full_name, 'email', p.email, 'phone', p.phone,
      'active', p.active,
      'assigned', (select count(*) from ts_orders o
                    where o.courier_id = p.id and o.status in ('listo','en_ruta'))
    ) order by p.active desc, p.full_name)
    from ts_profiles p where p.role = 'transportista'
  ), '[]'::jsonb);
end $function$
;
CREATE OR REPLACE FUNCTION public.ts_mark_cash_paid(p_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
declare i ts_incidents;
begin
  if not ts_is_staff() then raise exception 'Solo el personal' using errcode='42501'; end if;
  select * into i from ts_incidents where id = p_id for update;
  if i.compensation_mode <> 'efectivo' then raise exception 'Este caso no se paga en efectivo'; end if;
  update ts_incidents set cash_paid_at = now(), cash_paid_by = auth.uid(), status='resuelto',
    resolved_at = coalesce(resolved_at, now()) where id = p_id;
  insert into ts_order_events(order_id, note, user_id)
  values (i.order_id, 'Efectivo entregado al cliente · $' || coalesce(i.discount_amount,0), auth.uid());
  return jsonb_build_object('ok',true);
end $function$
;
CREATE OR REPLACE FUNCTION public.ts_mark_no_show(p_order_id uuid)
 RETURNS ts_orders
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
declare
  v_order ts_orders;
  v_antes ts_order_status;
  v_body text;
  v_item record;
  v_fee numeric(10,2);
  v_dev numeric(10,2);
  v_previas int;
begin
  if not ts_is_staff() then
    raise exception 'Solo el personal marca inasistencias' using errcode = '42501';
  end if;

  select * into v_order from ts_orders where id = p_order_id for update;
  if not found then raise exception 'Pedido no encontrado'; end if;
  if v_order.status not in ('pagado','en_preparacion','listo','en_ruta') then
    raise exception 'Ese pedido no está pendiente de entrega';
  end if;
  v_antes := v_order.status;
  v_previas := coalesce(v_order.no_show_count, 0);

  update ts_orders set status = 'no_show', no_show_count = no_show_count + 1, updated_at = now()
   where id = p_order_id returning * into v_order;

  insert into ts_order_events (order_id, from_status, to_status, note, user_id)
  values (p_order_id, v_antes, 'no_show', 'Cliente no se presentó', auth.uid());

  if v_previas >= 1 then
    for v_item in select * from ts_order_items where order_id = v_order.id loop
      update ts_products set stock = stock + v_item.qty where id = v_item.product_id;
      insert into ts_inventory_movements (product_id, delta, reason, order_id, note, user_id)
      values (v_item.product_id, v_item.qty, 'cancelacion', v_order.id,
              'Segunda inasistencia · ' || v_order.code, auth.uid());
    end loop;

    v_fee := ts_no_show_fee(v_order.total);
    v_dev := greatest(coalesce(v_order.total, 0) - v_fee, 0);

    update ts_orders set
      status = 'cancelado',
      cancelled_at = now(),
      cancel_reason = 'No llegó a la cita reagendada',
      refund_retained = v_fee,
      refund_amount = v_dev,
      refund_status = case when v_dev > 0 and payment_method = 'tarjeta' then 'pendiente' else null end,
      updated_at = now()
    where id = p_order_id returning * into v_order;

    insert into ts_order_events (order_id, from_status, to_status, note, user_id)
    values (p_order_id, 'no_show', 'cancelado',
            'Cancelado: no llegó a la cita reagendada · retención ' || ts_dinero(v_fee),
            auth.uid());

    if v_order.user_id is not null then
      insert into ts_messages (user_id, order_id, kind, title, body, channel, dedupe_key)
      values (
        v_order.user_id, v_order.id, 'pedido_cancelado', 'Tu pedido fue cancelado',
        'No llegaste a la cita de ' || v_order.code || ' que habías reagendado, así que el pedido quedó cancelado. ' ||
        'Te devolvemos ' || ts_dinero(v_dev) || ' y retenemos ' || ts_dinero(v_fee) ||
        ' por los gastos de la entrega y el retorno del paquete.',
        'web', 'cancel2-' || v_order.id || '-' || v_order.no_show_count
      )
      on conflict (dedupe_key) do nothing;
    end if;

    v_body := 'Tu pedido ' || v_order.code || ' quedó cancelado por no recibirlo en la cita reagendada.';
    insert into ts_outbound_messages (user_id, order_id, channel, template, phone, body, status)
    values (v_order.user_id, v_order.id, 'whatsapp', 'no_show_cancelado',
            v_order.customer_phone, v_body, 'simulado');

    return v_order;
  end if;

  v_body := 'Lamentamos que no pudieras llegar, ' || coalesce(v_order.customer_name,'') ||
            '. Puedes reagendar tu paquete aquí: ' || v_order.code;
  insert into ts_outbound_messages (user_id, order_id, channel, template, phone, body, status)
  values (v_order.user_id, v_order.id, 'whatsapp', 'no_show_reagendar',
          v_order.customer_phone, v_body, 'simulado');

  if v_order.user_id is not null then
    insert into ts_messages (user_id, order_id, kind, title, body, action, action_due_at,
                             channel, dedupe_key)
    values (
      v_order.user_id, v_order.id, 'reagenda_obligatoria',
      'No llegaste a tu cita',
      'Tu pedido ' || v_order.code || ' quedó sin entregar. Elegí un nuevo día de entrega: tenés 24 horas. ' ||
      'Podés tomar cualquier miércoles o sábado que tenga cupo libre, en la hora y el punto que quieras. ' ||
      'Si no elegís, el pedido se cancela y se devuelve el dinero.',
      'reagenda_obligatoria',
      now() + interval '24 hours',
      'web',
      'noshow-' || v_order.id || '-' || coalesce(v_order.no_show_count, 0)
    )
    on conflict (dedupe_key) do nothing;
  end if;

  return v_order;
end $function$
;
CREATE OR REPLACE FUNCTION public.ts_marketing_products(p_q text DEFAULT NULL::text)
 RETURNS TABLE(id uuid, sku text, name text, brand text, price numeric, stock integer, image_url text, images jsonb, category_id uuid)
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
begin
  if not ts_is_marketing() then
    raise exception 'Solo marketing puede consultar el catálogo para publicaciones' using errcode = '42501';
  end if;
  return query
    select p.id, p.sku, p.name, p.brand, p.price, p.stock, p.image_url, p.images, p.category_id
      from ts_products p
     where p.active
       and (p_q is null or p_q = '' or p.name ilike '%'||p_q||'%' or p.sku ilike '%'||p_q||'%'
            or coalesce(p.brand,'') ilike '%'||p_q||'%')
     order by p.name
     limit 50;
end $function$
;
CREATE OR REPLACE FUNCTION public.ts_message_mark_read(p_message_id uuid)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
begin
  update ts_messages set read_at = coalesce(read_at, now())
  where id = p_message_id and user_id = auth.uid();
end $function$
;
CREATE OR REPLACE FUNCTION public.ts_message_respond(p_message_id uuid, p_action text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
declare
  v_uid uuid := auth.uid();
  v_msg ts_messages;
  v_estado ts_order_status;
  v_accion text := lower(trim(coalesce(p_action,'')));
  v_res jsonb;
begin
  if v_uid is null then raise exception 'Inicia sesión primero' using errcode = '28000'; end if;

  select * into v_msg from ts_messages where id = p_message_id and user_id = v_uid for update;
  if not found then
    raise exception 'Ese mensaje no es de tu cuenta' using errcode = '42501';
  end if;

  if v_msg.action is null then raise exception 'Ese mensaje no necesita respuesta'; end if;
  if v_msg.action_result is not null then raise exception 'Ya respondiste este mensaje'; end if;
  if v_msg.action_due_at is not null and v_msg.action_due_at < now() then
    raise exception 'El plazo para responder ya venció';
  end if;

  if v_msg.action = 'reagenda_obligatoria' then
    if v_accion <> 'reagenda' then
      raise exception 'Este aviso solo sirve para elegir un nuevo día de entrega';
    end if;
  elsif v_accion not in ('llego','reagenda','cancela') then
    raise exception 'Respuesta no válida';
  end if;

  select o.status into v_estado from ts_orders o where o.id = v_msg.order_id for update;
  if v_estado is null then raise exception 'Ese pedido ya no existe'; end if;
  if v_estado in ('entregado','cancelado','reembolsado') then
    update ts_messages set action_result = 'cerrado', action_at = now(),
           read_at = coalesce(read_at, now())
    where id = p_message_id;
    raise exception 'Ese pedido ya está cerrado';
  end if;
  if v_estado = 'en_ruta' and v_accion <> 'llego' then
    raise exception 'El pedido ya va en camino. Escribinos por WhatsApp para resolverlo.';
  end if;

  if v_accion = 'llego' then
    if v_msg.action = 'reagenda_obligatoria' then
      raise exception 'Este aviso es para elegir un nuevo día, no para confirmar llegada';
    end if;
    update ts_orders set pickup_confirmed_at = now(), pickup_confirm_channel = 'cliente', updated_at = now()
    where id = v_msg.order_id;
    insert into ts_order_events (order_id, from_status, to_status, note, user_id)
    values (v_msg.order_id, v_estado, v_estado, 'El cliente confirmó que llegará', v_uid);

  elsif v_accion = 'cancela' then
    v_res := ts_my_cancel_order(v_msg.order_id, 'canceló desde el aviso del día de entrega');

  elsif v_accion = 'reagenda' then
    insert into ts_order_events (order_id, from_status, to_status, note, user_id)
    values (v_msg.order_id, v_estado, v_estado, 'El cliente pidió cambiar la fecha desde el aviso', v_uid);
  end if;

  update ts_messages
  set action_result = v_accion, action_at = now(), read_at = coalesce(read_at, now())
  where id = p_message_id;

  return jsonb_build_object('ok', true, 'respuesta', v_accion, 'cancelacion', v_res);
end $function$
;
CREATE OR REPLACE FUNCTION public.ts_my_cancel_order(p_order_id uuid, p_reason text DEFAULT NULL::text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
declare
  v_uid uuid := auth.uid();
  v_order ts_orders;
  v_item record;
  v_reembolso numeric(10,2) := 0;
  v_stock int := 0;
  v_motivo text := nullif(trim(coalesce(p_reason,'')),'');
begin
  if v_uid is null then raise exception 'Inicia sesión primero' using errcode = '28000'; end if;

  select * into v_order from ts_orders where id = p_order_id and user_id = v_uid for update;
  if not found then
    raise exception 'Ese pedido no es de tu cuenta' using errcode = '42501';
  end if;

  if v_order.status in ('entregado','cancelado','reembolsado') then
    raise exception 'Ese pedido ya está cerrado';
  end if;
  if v_order.status = 'en_ruta' then
    raise exception 'El pedido ya va en camino. Escribinos por WhatsApp para resolverlo.';
  end if;

  -- devolver stock
  for v_item in select * from ts_order_items where order_id = v_order.id loop
    update ts_products set stock = stock + v_item.qty where id = v_item.product_id;
    insert into ts_inventory_movements (product_id, delta, reason, order_id, note, user_id)
    values (v_item.product_id, v_item.qty, 'cancelacion', v_order.id,
            'Cancelado por el cliente · ' || v_order.code, v_uid);
    v_stock := v_stock + v_item.qty;
  end loop;

  -- si pagó con tarjeta, el reembolso queda pendiente (se ejecuta al conectar Wompi)
  if v_order.payment_method = 'tarjeta'
     and v_order.status in ('pagado','en_preparacion','listo','no_show') then
    v_reembolso := coalesce(v_order.total, 0);
  end if;

  update ts_orders set
    status = 'cancelado',
    cancelled_at = now(),
    cancel_reason = v_motivo,
    refund_retained = 0,
    refund_amount = v_reembolso,
    refund_status = case when v_reembolso > 0 then 'pendiente' else null end,
    updated_at = now()
  where id = p_order_id returning * into v_order;

  insert into ts_order_events (order_id, from_status, to_status, note, user_id)
  values (p_order_id, v_order.status, 'cancelado',
          'Cancelado por el cliente' || coalesce(': ' || v_motivo, ''), v_uid);

  return jsonb_build_object(
    'ok', true,
    'code', v_order.code,
    'stock_devuelto', v_stock,
    'reembolso', v_reembolso,
    'reembolso_pendiente', v_reembolso > 0
  );
end $function$
;
CREATE OR REPLACE FUNCTION public.ts_my_coupons()
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
declare
  v_uid uuid := auth.uid();
begin
  if v_uid is null then return '[]'::jsonb; end if;
  return coalesce((
    select jsonb_agg(jsonb_build_object(
      'code', p.code, 'name', p.name, 'kind', p.kind,
      'discount_type', p.discount_type, 'discount_value', p.discount_value,
      'ends_at', p.ends_at, 'active', p.active,
      'uses', (select count(*) from ts_promo_redemptions r where r.promo_id = p.id and r.user_id = v_uid),
      'max_uses', p.max_uses_per_user)
      order by p.created_at desc)
    from ts_promos p
    where p.owner_id = v_uid
      and p.active
      and p.kind <> 'bienvenida'
      and (p.ends_at is null or p.ends_at > now())
      and (p.max_uses_per_user = 0
           or (select count(*) from ts_promo_redemptions r
               where r.promo_id = p.id and r.user_id = v_uid) < p.max_uses_per_user)
  ), '[]'::jsonb);
end $function$
;
CREATE OR REPLACE FUNCTION public.ts_my_incidents()
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
begin
  return coalesce((
    select jsonb_agg(jsonb_build_object(
      'id', i.id, 'order_code', o.code, 'product_name', i.product_name,
      'severity', i.severity, 'status', i.status, 'customer_action', i.customer_action,
      'options', i.offer_snapshot, 'expires_at', i.expires_at,
      'discount_pct', i.discount_pct, 'discount_amount', i.discount_amount,
      'compensation_mode', i.compensation_mode, 'refund_amount', i.refund_amount,
      'replacement_id', (select r.id from ts_replacements r where r.incident_id = i.id limit 1),
      'created_at', i.created_at) order by i.created_at desc)
    from ts_incidents i join ts_orders o on o.id = i.order_id
    where o.user_id = auth.uid() and i.status <> 'anulado'
  ), '[]'::jsonb);
end $function$
;
CREATE OR REPLACE FUNCTION public.ts_my_messages()
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
declare v_uid uuid := auth.uid();
begin
  if v_uid is null then raise exception 'Inicia sesión primero' using errcode = '28000'; end if;
  return coalesce((
    select jsonb_agg(jsonb_build_object(
      'id', m.id, 'kind', m.kind, 'title', m.title, 'body', m.body,
      'order_id', m.order_id, 'order_code', o.code,
      'action', m.action, 'action_due_at', m.action_due_at,
      'action_result', m.action_result, 'action_at', m.action_at,
      'leido', m.read_at is not null, 'created_at', m.created_at,
      'vencida', (m.action is not null and m.action_result is null
                  and m.action_due_at is not null and m.action_due_at < now())
    ) order by m.created_at desc)
    from ts_messages m
    left join ts_orders o on o.id = m.order_id
    where m.user_id = v_uid
  ), '[]'::jsonb);
end $function$
;
CREATE OR REPLACE FUNCTION public.ts_my_order_tracking(p_order_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
declare v_uid uuid := auth.uid(); v_o ts_orders; v_items jsonb; v_ev jsonb; v_pkgs jsonb;
begin
  if v_uid is null then raise exception 'Inicia sesión primero' using errcode='28000'; end if;
  select * into v_o from ts_orders where id = p_order_id and user_id = v_uid;
  if not found then raise exception 'Ese pedido no es tuyo' using errcode='42501'; end if;

  select coalesce(jsonb_agg(jsonb_build_object(
           'name', i.name, 'sku', i.sku, 'qty', i.qty,
           'unit_price', i.unit_price, 'line_total', i.line_total,
           'product_id', i.product_id,
           'stock', (select p.stock from ts_products p where p.id = i.product_id),
           'active', (select p.active from ts_products p where p.id = i.product_id))
         order by i.name), '[]'::jsonb)
    into v_items from ts_order_items i where i.order_id = p_order_id;

  select coalesce(jsonb_agg(jsonb_build_object('from', e.from_status::text, 'to', e.to_status::text,
           'note', e.note, 'at', e.created_at) order by e.created_at), '[]'::jsonb)
    into v_ev from ts_order_events e where e.order_id = p_order_id;

  select coalesce(jsonb_agg(jsonb_build_object(
           'seq', pk.seq, 'label', coalesce(pk.label,'Bulto '||pk.seq),
           'qr_code', pk.qr_code,
           'items', (select coalesce(jsonb_agg(jsonb_build_object('name', i.name, 'qty', i.qty) order by i.name), '[]'::jsonb)
                       from ts_package_items pi join ts_order_items i on i.id = pi.order_item_id
                      where pi.package_id = pk.id))
           order by pk.seq), '[]'::jsonb)
    into v_pkgs from ts_packages pk where pk.order_id = p_order_id;

  return jsonb_build_object(
    'id', v_o.id, 'code', v_o.code, 'status', v_o.status::text,
    'total', v_o.total, 'subtotal', v_o.subtotal, 'discount', v_o.discount,
    'shipping_cost', v_o.shipping_cost, 'fulfillment', v_o.fulfillment::text,
    'created_at', v_o.created_at, 'paid_at', v_o.paid_at,
    'preparing_at', v_o.preparing_at, 'ready_at', v_o.ready_at,
    'delivered_at', v_o.delivered_at, 'cancelled_at', v_o.cancelled_at,
    'ship_line1', v_o.ship_line1, 'ship_city', v_o.ship_city,
    'entrega', case
      when v_o.slot_id is null then jsonb_build_object('tipo', v_o.fulfillment::text)
      else (
        select jsonb_build_object(
                 'tipo', v_o.fulfillment::text,
                 'fecha', s.slot_date,
                 'desde', to_char(s.start_time, 'HH24:MI'),
                 'hasta', to_char(s.end_time, 'HH24:MI'),
                 'punto', p.name,
                 'direccion', p.address)
          from ts_delivery_slots s
          left join ts_pickup_points p on p.id = coalesce(v_o.pickup_point_id, s.point_id)
         where s.id = v_o.slot_id)
    end,
    'items', v_items, 'events', v_ev, 'packages', v_pkgs);
end $function$
;
CREATE OR REPLACE FUNCTION public.ts_my_referral()
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
declare v_uid uuid := auth.uid(); v_code text; v_total int; v_exitosos int; v_ano int;
begin
  if v_uid is null then raise exception 'Inicia sesión primero' using errcode='28000'; end if;
  select referral_code into v_code from ts_profiles where id = v_uid;
  select count(*) into v_total from ts_referrals where referrer_id = v_uid;
  select count(*) into v_exitosos from ts_referrals
   where referrer_id = v_uid and status='completado'
     and completed_at > now() - interval '1 year';
  return jsonb_build_object('code', v_code, 'invitados', coalesce(v_total,0),
    'exitosos', coalesce(v_exitosos,0), 'limite_anual', 10, 'disponibles', greatest(0, 10 - coalesce(v_exitosos,0)));
end $function$
;
CREATE OR REPLACE FUNCTION public.ts_my_replacements()
 RETURNS jsonb
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
  select coalesce(jsonb_agg(x order by x->>'created_at'), '[]'::jsonb) from (
    select jsonb_build_object(
      'id', r.id, 'order_code', o.code, 'product_name', r.product_name,
      'qty', r.qty, 'status', r.status,
      'point_id', r.point_id, 'point_name', p.name, 'point_address', p.address,
      'scheduled_for', r.scheduled_for,
      'slot_date', s.slot_date, 'slot_start', s.start_time, 'slot_end', s.end_time,
      'created_at', r.created_at
    ) as x
    from ts_replacements r
    join ts_orders o on o.id = r.order_id
    left join ts_pickup_points p on p.id = r.point_id
    left join ts_delivery_slots s on s.id = r.slot_id
    where r.user_id = auth.uid() and r.status <> 'cancelado'
  ) t;
$function$
;
CREATE OR REPLACE FUNCTION public.ts_my_reschedule_order(p_order_id uuid, p_slot_id uuid, p_reason text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
declare
  v_uid uuid := auth.uid();
  v_order ts_orders;
  v_slot ts_delivery_slots;
  v_motivo text := nullif(trim(coalesce(p_reason,'')),'');
  v_antes text;
  v_limite timestamptz;
begin
  if v_uid is null then raise exception 'Inicia sesión primero' using errcode = '28000'; end if;

  select * into v_order from ts_orders where id = p_order_id and user_id = v_uid for update;
  if not found then
    raise exception 'Ese pedido no es de tu cuenta' using errcode = '42501';
  end if;
  if v_order.status in ('entregado','cancelado','reembolsado') then
    raise exception 'Ese pedido ya está cerrado';
  end if;
  if v_order.status = 'en_ruta' then
    raise exception 'El pedido ya va en camino. Escribinos por WhatsApp para resolverlo.';
  end if;

  if v_order.status <> 'no_show' then
    -- cambio voluntario: una sola vez
    if coalesce(v_order.voluntary_reschedules,0) >= 1 then
      raise exception 'Ya usaste tu cambio de fecha para este pedido. Si tenés un problema, escribinos por WhatsApp.';
    end if;
  else
    -- reagenda obligatoria por inasistencia: 24 horas desde el aviso
    select m.action_due_at into v_limite
    from ts_messages m
    where m.order_id = p_order_id and m.action = 'reagenda_obligatoria'
    order by m.created_at desc limit 1;
    if v_limite is not null and v_limite < now() then
      raise exception 'Se venció el plazo de 24 horas para reagendar. Escribinos por WhatsApp.';
    end if;
  end if;

  if v_motivo is null or length(v_motivo) < 4 then
    raise exception 'Contanos por qué necesitás cambiar la fecha';
  end if;
  if length(v_motivo) > 300 then
    raise exception 'El motivo es demasiado largo';
  end if;

  select * into v_slot from ts_delivery_slots where id = p_slot_id;
  if not found then raise exception 'Esa franja no existe'; end if;

  v_antes := case when v_order.slot_id is null then 'sin cita'
                  else (select to_char(s.start_time,'HH24:MI') || ' del ' || to_char(s.slot_date,'DD/MM')
                        from ts_delivery_slots s where s.id = v_order.slot_id) end;

  perform ts_book_slot(p_order_id, p_slot_id, null, null);

  update ts_orders
  set voluntary_reschedules = case when v_order.status = 'no_show'
                                   then coalesce(voluntary_reschedules,0)
                                   else coalesce(voluntary_reschedules,0) + 1 end,
      reschedule_reason = v_motivo,
      updated_at = now()
  where id = p_order_id;

  if v_order.status = 'no_show' then
    update ts_messages
    set action_result = 'reagenda', action_at = now(), read_at = coalesce(read_at, now())
    where order_id = p_order_id and action = 'reagenda_obligatoria' and action_result is null;
  end if;

  insert into ts_order_events (order_id, from_status, to_status, note, user_id)
  values (p_order_id, v_order.status, v_order.status,
          'Reagendado por el cliente: ' || v_antes || ' → ' ||
          to_char(v_slot.start_time,'HH24:MI') || ' del ' || to_char(v_slot.slot_date,'DD/MM') ||
          ' · Motivo: ' || v_motivo, v_uid);

  return jsonb_build_object(
    'ok', true, 'code', v_order.code,
    'nueva_fecha', v_slot.slot_date,
    'nueva_hora', to_char(v_slot.start_time,'HH24:MI'),
    'punto', (select name from ts_pickup_points where id = v_slot.point_id),
    'reagendas_usadas', (select voluntary_reschedules from ts_orders where id = p_order_id)
  );
end $function$
;
CREATE OR REPLACE FUNCTION public.ts_new_qr_code()
 RETURNS text
 LANGUAGE plpgsql
AS $function$
declare
  v_abc text := 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
  v_out text := '';
  i int;
begin
  for i in 1..6 loop
    v_out := v_out || substr(v_abc, 1 + floor(random()*length(v_abc))::int, 1);
  end loop;
  return 'PKG-' || v_out;
end $function$
;
CREATE OR REPLACE FUNCTION public.ts_next_delivery_day(p_date date)
 RETURNS date
 LANGUAGE sql
 IMMUTABLE
AS $function$
  select d::date
  from generate_series(p_date + 1, p_date + 21, interval '1 day') d
  where extract(dow from d) in (3, 6)   -- miercoles y sabado son los dias de reparto
  order by d
  limit 1;
$function$
;
CREATE OR REPLACE FUNCTION public.ts_next_delivery_days(p_n integer DEFAULT 2, p_from date DEFAULT NULL::date)
 RETURNS SETOF date
 LANGUAGE sql
 STABLE
AS $function$
  select d from (
    select g::date as d, row_number() over (order by g) as rn
    from generate_series(
      coalesce(p_from, (now() at time zone 'America/El_Salvador')::date) + 1,
      coalesce(p_from, (now() at time zone 'America/El_Salvador')::date) + 90,
      interval '1 day') g
    where extract(dow from g) in (3, 6)   -- miercoles y sabado
  ) t
  where rn <= greatest(coalesce(p_n, 2), 1)
  order by d;
$function$
;
CREATE OR REPLACE FUNCTION public.ts_no_show_fee(p_total numeric)
 RETURNS numeric
 LANGUAGE sql
 IMMUTABLE
AS $function$
  -- gasto de honrar la entrega: 20% en pedidos chicos, tarifa plana de $10 de $50 en adelante
  select least(
    coalesce(p_total, 0),
    case when coalesce(p_total, 0) < 50 then round(coalesce(p_total, 0) * 0.20, 2)
         else 10.00 end
  );
$function$
;
CREATE OR REPLACE FUNCTION public.ts_notify(p_user_id uuid, p_order_id uuid, p_kind text, p_title text, p_body text, p_action text DEFAULT NULL::text, p_dedupe text DEFAULT NULL::text)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
declare v_id uuid;
begin
  insert into ts_messages (user_id, order_id, kind, title, body, action, dedupe_key)
  values (p_user_id, p_order_id, p_kind, p_title, p_body, p_action, p_dedupe)
  on conflict (dedupe_key) do nothing
  returning id into v_id;
  return v_id;
end $function$
;
CREATE OR REPLACE FUNCTION public.ts_order_by_token(p_token uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
declare
  v_order ts_orders;
begin
  select * into v_order from ts_orders where pickup_token = p_token;
  if not found then raise exception 'Enlace inválido o vencido'; end if;
  return jsonb_build_object(
    'id', v_order.id, 'code', v_order.code, 'status', v_order.status,
    'customer_name', v_order.customer_name, 'total', v_order.total,
    'confirmed', v_order.pickup_confirmed_at is not null,
    'no_show_count', v_order.no_show_count, 'reschedules', v_order.reschedule_count,
    'slot_id', v_order.slot_id,
    'point_name', (select name from ts_pickup_points where id = v_order.pickup_point_id),
    'date', (select slot_date from ts_delivery_slots where id = v_order.slot_id),
    'start', (select to_char(start_time, 'HH24:MI') from ts_delivery_slots where id = v_order.slot_id),
    'token', v_order.pickup_token
  );
end $function$
;
CREATE OR REPLACE FUNCTION public.ts_order_confirm_pickup(p_order_id uuid, p_token uuid, p_yes boolean DEFAULT true)
 RETURNS ts_orders
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
declare
  v_order ts_orders;
begin
  select * into v_order from ts_orders where id = p_order_id for update;
  if not found then raise exception 'Pedido no encontrado'; end if;
  if p_token is null or p_token <> v_order.pickup_token then
    raise exception 'Enlace inválido' using errcode = '42501';
  end if;

  update ts_orders set pickup_confirmed_at = case when p_yes then now() else null end,
                       updated_at = now()
   where id = p_order_id returning * into v_order;

  insert into ts_order_events (order_id, from_status, to_status, note, user_id)
  values (p_order_id, v_order.status, v_order.status,
          case when p_yes then 'Cliente confirmó que llegará' else 'Cliente avisó que no llegará' end, null);

  return v_order;
end $function$
;
CREATE OR REPLACE FUNCTION public.ts_order_document(p_order_id uuid, p_kind text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
declare
  v_o ts_orders; v_p ts_profiles; v_f ts_fiscal_config; v_d ts_documents;
  v_items jsonb; v_uid uuid := auth.uid(); v_folio text; v_puede boolean;
begin
  if v_uid is null then raise exception 'Inicia sesión primero' using errcode='28000'; end if;
  if p_kind not in ('ticket','ccf') then raise exception 'Tipo de documento inválido'; end if;

  select * into v_o from ts_orders where id = p_order_id;
  if not found then raise exception 'Pedido no encontrado'; end if;

  v_puede := ts_is_staff() or v_o.user_id = v_uid or v_o.courier_id = v_uid;
  if not v_puede then
    raise exception 'Ese pedido no es tuyo' using errcode='42501';
  end if;

  if v_o.status not in ('entregado') then
    raise exception 'El documento se emite cuando el pedido se entrega';
  end if;

  select * into v_d from ts_documents where order_id = p_order_id and kind = p_kind;
  if not found then
    v_folio := case p_kind
      when 'ccf' then 'CCF-' || lpad(nextval('ts_ccf_seq')::text, 8, '0')
      else 'TKT-' || lpad(nextval('ts_ticket_seq')::text, 8, '0') end;
    insert into ts_documents (order_id, kind, folio, total, is_demo)
    values (p_order_id, p_kind, v_folio, v_o.total, true) returning * into v_d;
  end if;

  select * into v_f from ts_fiscal_config where id = 1;
  select * into v_p from ts_profiles where id = v_o.user_id;

  select coalesce(jsonb_agg(jsonb_build_object(
           'name', i.name, 'sku', i.sku, 'qty', i.qty,
           'unit_price', i.unit_price, 'line_total', i.line_total) order by i.name), '[]'::jsonb)
    into v_items from ts_order_items i where i.order_id = p_order_id;

  return jsonb_build_object(
    'kind', p_kind, 'folio', v_d.folio, 'issued_at', v_d.issued_at, 'is_demo', v_d.is_demo,
    'order_code', v_o.code, 'order_id', v_o.id, 'paid_at', v_o.paid_at, 'delivered_at', v_o.delivered_at,
    'fulfillment', v_o.fulfillment::text,
    'subtotal', v_o.subtotal, 'shipping_cost', v_o.shipping_cost,
    'discount', v_o.discount, 'total', v_o.total,
    'customer_name', coalesce(v_p.full_name, v_o.customer_name),
    'customer_email', v_p.email, 'customer_phone', v_p.phone, 'customer_dui', v_p.dui,
    'customer_address', coalesce(nullif(v_o.ship_line1,''), v_p.address),
    'customer_city', v_o.ship_city, 'items', v_items,
    'issuer', jsonb_build_object(
      'legal_name', v_f.legal_name, 'trade_name', v_f.trade_name,
      'nit', v_f.nit, 'nrc', v_f.nrc,
      'address', v_f.address_line, 'department', v_f.address_department,
      'municipality', v_f.address_municipality,
      'phone', v_f.phone, 'email', v_f.email,
      'activity', v_f.economic_activity, 'env', v_f.dte_environment));
end $function$
;
CREATE OR REPLACE FUNCTION public.ts_order_label(p_order_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
declare v_o ts_orders; v_pf ts_profiles; v_items jsonb; v_pkgs jsonb;
begin
  if auth.uid() is null then raise exception 'Inicia sesión' using errcode='28000'; end if;
  select * into v_o from ts_orders where id = p_order_id;
  if not found then raise exception 'Pedido no encontrado'; end if;
  if not ts_is_staff() and v_o.user_id is distinct from auth.uid() and v_o.courier_id is distinct from auth.uid() then
    raise exception 'Ese pedido no es tuyo' using errcode='42501';
  end if;

  perform ts_ensure_package(p_order_id);
  select * into v_pf from ts_profiles where id = v_o.user_id;

  select coalesce(jsonb_agg(jsonb_build_object('id',i.id,'name',i.name,'qty',i.qty,'sku',i.sku) order by i.name), '[]'::jsonb)
    into v_items from ts_order_items i where i.order_id = p_order_id;

  select coalesce(jsonb_agg(jsonb_build_object(
           'id', pk.id, 'seq', pk.seq, 'qr_code', pk.qr_code,
           'base_code', coalesce(pk.base_code, pk.qr_code),
           'label', coalesce(pk.label, 'Bulto '||pk.seq),
           'total', coalesce(pk.total, 1),
           'item_ids', (select coalesce(jsonb_agg(pi.order_item_id), '[]'::jsonb)
                          from ts_package_items pi where pi.package_id = pk.id),
           'items', (select coalesce(jsonb_agg(jsonb_build_object('name', i.name, 'qty', i.qty, 'sku', i.sku) order by i.name), '[]'::jsonb)
                       from ts_package_items pi join ts_order_items i on i.id = pi.order_item_id
                      where pi.package_id = pk.id))
           order by pk.seq), '[]'::jsonb)
    into v_pkgs from ts_packages pk where pk.order_id = p_order_id;

  return jsonb_build_object(
    'order_id', v_o.id, 'order_code', v_o.code,
    'qr_code', (v_pkgs->0->>'qr_code'),
    'status', v_o.status::text, 'fulfillment', v_o.fulfillment::text,
    'channel', v_o.channel::text, 'created_at', v_o.created_at,
    'customer_name', coalesce(v_pf.full_name, v_o.customer_name),
    'customer_phone', coalesce(v_pf.phone, v_o.customer_phone),
    'customer_dui', v_pf.dui,
    'address', coalesce(nullif(v_o.ship_line1,''), v_pf.address),
    'city', v_o.ship_city, 'notes', v_o.ship_notes,
    'total', v_o.total, 'items', v_items, 'packages', v_pkgs);
end $function$
;
CREATE OR REPLACE FUNCTION public.ts_order_scan_state(p_order uuid, p_phase text DEFAULT 'carga'::text)
 RETURNS jsonb
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
  select jsonb_build_object(
    'required', (select count(*) from ts_packages where order_id = p_order),
    'scanned', (select count(distinct package_id) from ts_delivery_scans
                 where order_id = p_order and package_id is not null and phase = p_phase),
    'order_tag', 0
  );
$function$
;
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
    end if;
  end if;
  return new;
end $function$
;
CREATE OR REPLACE FUNCTION public.ts_phone_verified(p_uid uuid)
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
  select exists (select 1 from ts_profiles where id = p_uid and phone_verified and phone is not null);
$function$
;
CREATE OR REPLACE FUNCTION public.ts_pickup_agenda(p_date date DEFAULT NULL::date)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
declare
  v_day date := coalesce(p_date, (now() at time zone 'America/El_Salvador')::date);
begin
  if not ts_is_staff() then
    raise exception 'Solo el personal ve la agenda' using errcode = '42501';
  end if;
  return coalesce((
    select jsonb_agg(jsonb_build_object(
      'order_id', o.id, 'code', o.code, 'status', o.status,
      'customer_name', o.customer_name, 'customer_phone', o.customer_phone,
      'total', o.total, 'confirmed', o.pickup_confirmed_at is not null,
      'no_show_count', o.no_show_count,
      'point', p.name, 'start', to_char(s.start_time, 'HH24:MI'),
      'date', s.slot_date, 'slot_id', s.id)
      order by s.start_time)
    from ts_orders o
    join ts_delivery_slots s on s.id = o.slot_id
    join ts_pickup_points p on p.id = o.pickup_point_id
    where s.slot_date = v_day
      and o.status not in ('cancelado','pendiente_pago')
  ), '[]'::jsonb);
end $function$
;
CREATE OR REPLACE FUNCTION public.ts_place_order(p_items jsonb, p_fulfillment ts_fulfillment, p_customer jsonb, p_shipping jsonb DEFAULT '{}'::jsonb, p_channel ts_channel DEFAULT 'online'::ts_channel, p_promo text DEFAULT NULL::text, p_slot uuid DEFAULT NULL::uuid, p_point uuid DEFAULT NULL::uuid)
 RETURNS ts_orders
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
declare
  v_uid uuid := auth.uid();
  v_order ts_orders;
  v_subtotal numeric(10,2) := 0;
  v_ship numeric(10,2) := 0;
  v_zone uuid := null;
  v_item record;
  v_prod ts_products;
  v_code text;
  v_total numeric(10,2);
  v_lines jsonb := '[]'::jsonb;
  v_promo jsonb;
  v_discount numeric(10,2) := 0;
  v_slot ts_delivery_slots;
begin
  if p_channel = 'online' and v_uid is null then
    raise exception 'Debes iniciar sesion para comprar' using errcode = '28000';
  end if;
  if p_channel = 'pos' and not ts_is_staff() then
    raise exception 'Solo el personal puede vender en el punto de venta' using errcode = '42501';
  end if;
  if p_channel = 'online' and not ts_phone_verified(v_uid) then
    raise exception 'Valida tu numero de WhatsApp antes de comprar' using errcode = '28000';
  end if;
  if p_channel = 'online' and not coalesce((p_customer->>'terms')::boolean, false) then
    raise exception 'Debes aceptar los terminos y la politica de privacidad';
  end if;
  if jsonb_typeof(p_items) <> 'array' or jsonb_array_length(p_items) = 0 then
    raise exception 'El carrito esta vacio';
  end if;

  for v_item in select * from jsonb_to_recordset(p_items) as x(product_id uuid, qty int) loop
    if v_item.qty is null or v_item.qty < 1 then raise exception 'Cantidad invalida'; end if;
    select * into v_prod from ts_products where id = v_item.product_id and active for share;
    if not found then raise exception 'Hay un producto que ya no esta disponible'; end if;
    if v_prod.stock < v_item.qty then
      raise exception 'Stock insuficiente de % (quedan %)', v_prod.name, v_prod.stock;
    end if;
    v_subtotal := v_subtotal + (v_prod.price * v_item.qty);
    v_lines := v_lines || jsonb_build_object('product_id', v_prod.id, 'qty', v_item.qty, 'total', v_prod.price * v_item.qty);
  end loop;

  if p_slot is not null then
    perform ts_assert_slot_free(p_slot);
    select * into v_slot from ts_delivery_slots where id = p_slot for update;
    if v_slot.booked >= v_slot.capacity then
      raise exception 'Esa franja ya se ocupó, elige otra';
    end if;
    update ts_delivery_slots set booked = booked + 1 where id = p_slot;
    v_ship := 0;
  elsif p_fulfillment = 'envio' then
    if coalesce(p_shipping->>'city', '') = '' then raise exception 'Falta la ciudad de entrega'; end if;
    if coalesce(p_shipping->>'zone_id', '') <> '' then
      v_zone := (p_shipping->>'zone_id')::uuid;
      select cost into v_ship from ts_shipping_zones where id = v_zone and active;
      if not found then raise exception 'Zona de envio invalida'; end if;
      if exists (select 1 from ts_shipping_zones
                  where id = v_zone and free_over is not null and v_subtotal >= free_over) then
        v_ship := 0;
      end if;
    else
      raise exception 'Falta la zona de envio';
    end if;
  else
    v_ship := 0;
  end if;

  if p_promo is not null and trim(p_promo) <> '' then
    v_promo := ts_promo_eval(p_promo, v_lines, v_uid);
    if not coalesce((v_promo->>'ok')::boolean, false) then
      raise exception '%', coalesce(v_promo->>'message', 'Cupon invalido');
    end if;
    v_discount := (v_promo->>'discount')::numeric;
  end if;

  v_total := greatest(v_subtotal - v_discount, 0) + v_ship;
  v_code := 'TEC-' || lpad(nextval('ts_order_seq')::text, 6, '0');

  insert into ts_orders (
    code, user_id, channel, status, fulfillment,
    subtotal, shipping_cost, total, discount, promo_id, promo_code,
    customer_name, customer_email, customer_phone,
    ship_line1, ship_line2, ship_city, ship_department, ship_notes, zone_id, created_by,
    terms_accepted_at, slot_id, pickup_point_id
  ) values (
    v_code, case when p_channel = 'pos' then null else v_uid end, p_channel, 'pendiente_pago',
    case when p_slot is not null then 'retiro'::ts_fulfillment else p_fulfillment end,
    v_subtotal, v_ship, v_total, v_discount,
    case when v_discount > 0 then (v_promo->>'promo_id')::uuid end,
    case when v_discount > 0 then v_promo->>'code' end,
    coalesce(p_customer->>'name', 'Cliente'), p_customer->>'email', p_customer->>'phone',
    p_shipping->>'line1', p_shipping->>'line2', p_shipping->>'city',
    p_shipping->>'department', p_shipping->>'notes', v_zone, v_uid,
    case when coalesce((p_customer->>'terms')::boolean, false) then now() end,
    p_slot,
    coalesce(p_point, case when p_slot is not null then v_slot.point_id end)
  ) returning * into v_order;

  insert into ts_order_items (order_id, product_id, sku, name, unit_price, qty, line_total)
  select v_order.id, p.id, p.sku, p.name, p.price, i.qty, p.price * i.qty
  from jsonb_to_recordset(p_items) as i(product_id uuid, qty int)
  join ts_products p on p.id = i.product_id;

  perform ts_apply_self_courier(v_order.id);

  insert into ts_order_events (order_id, from_status, to_status, note, user_id)
  values (v_order.id, null, 'pendiente_pago',
          'Pedido creado'
          || case when v_discount > 0 then ' con cupón ' || (v_promo->>'code') else '' end
          || case when p_slot is not null then ' · entrega ' || ts_fecha_hablada(v_slot.slot_date) || ', ' || ts_hora_hablada(v_slot.start_time) else '' end,
          v_uid);

  return v_order;
end $function$
;
CREATE OR REPLACE FUNCTION public.ts_pos_customer_find(p_q text)
 RETURNS jsonb
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
  select coalesce(jsonb_agg(x), '[]'::jsonb) from (
    select jsonb_build_object(
      'id', v.id, 'name', v.name, 'phone', v.phone, 'email', v.email,
      'nit', v.nit, 'nrc', v.nrc, 'dui', v.dui, 'address', v.address,
      'origen', case when v.origen_tabla = 'pos' then 'mostrador' else v.source end
    ) as x
    from ts_customers_all v
    where ts_is_staff() and (p_q is null or trim(p_q) = '' or
      v.name ilike '%'||p_q||'%' or v.phone ilike '%'||p_q||'%' or
      v.email ilike '%'||p_q||'%' or v.nit ilike '%'||p_q||'%' or v.dui ilike '%'||p_q||'%')
    order by v.name limit 8
  ) s;
$function$
;
CREATE OR REPLACE FUNCTION public.ts_pos_customer_save(p jsonb)
 RETURNS ts_pos_customers
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
declare v_c ts_pos_customers; v_id uuid;
begin
  if not ts_is_staff() then raise exception 'Solo el personal' using errcode='42501'; end if;
  if coalesce(trim(p->>'name'),'') = '' then raise exception 'El cliente necesita nombre'; end if;
  v_id := nullif(p->>'id','')::uuid;

  if v_id is not null then
    update ts_pos_customers set name=p->>'name', phone=nullif(p->>'phone',''), email=nullif(p->>'email',''),
           nit=nullif(p->>'nit',''), nrc=nullif(p->>'nrc',''), address=nullif(p->>'address',''),
           default_doc=coalesce(nullif(p->>'default_doc','')::ts_doc_type, default_doc), updated_at=now()
     where id=v_id returning * into v_c;
  else
    insert into ts_pos_customers (name, phone, email, nit, nrc, address, default_doc, created_by)
    values (p->>'name', nullif(p->>'phone',''), nullif(p->>'email',''), nullif(p->>'nit',''),
            nullif(p->>'nrc',''), nullif(p->>'address',''),
            coalesce(nullif(p->>'default_doc','')::ts_doc_type,'factura'), auth.uid())
    returning * into v_c;
  end if;
  return v_c;
end $function$
;
CREATE OR REPLACE FUNCTION public.ts_pos_doc_get(p_order_id uuid)
 RETURNS jsonb
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
  select coalesce(jsonb_agg(to_jsonb(d) order by d.issued_at desc), '[]'::jsonb)
    from ts_pos_docs d where d.order_id = p_order_id and ts_is_staff();
$function$
;
CREATE OR REPLACE FUNCTION public.ts_pos_issue_doc(p_order_id uuid, p_doc_type text, p_receiver jsonb, p_payment jsonb DEFAULT '{}'::jsonb, p_total_letters text DEFAULT NULL::text)
 RETURNS ts_pos_docs
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
declare
  v_o ts_orders; v_items jsonb; v_serie ts_doc_series; v_num bigint; v_doc ts_pos_docs;
  v_biz jsonb; v_tax jsonb; v_iva_pct numeric; v_grav numeric; v_iva numeric; v_tipo ts_doc_type;
  v_ctrl text; v_exist ts_pos_docs;
begin
  if not ts_is_staff() then raise exception 'Solo el personal emite documentos' using errcode='42501'; end if;
  v_tipo := p_doc_type::ts_doc_type;
  select * into v_o from ts_orders where id = p_order_id;
  if not found then raise exception 'Pedido no encontrado'; end if;
  if v_o.paid_at is null then raise exception 'El pedido aun no esta pagado'; end if;

  select * into v_exist from ts_pos_docs where order_id = p_order_id and doc_type = v_tipo and status='emitido' limit 1;
  if found then return v_exist; end if;

  select coalesce(jsonb_agg(jsonb_build_object('sku', sku, 'name', name, 'qty', qty,
           'unit_price', unit_price, 'line_total', line_total)), '[]'::jsonb)
    into v_items from ts_order_items where order_id = p_order_id;

  v_biz := coalesce((select value from ts_settings where key='business'), '{}'::jsonb);
  v_tax := coalesce((select value from ts_settings where key='taxes'), '{"iva":13}'::jsonb);
  v_iva_pct := coalesce((v_tax->>'iva')::numeric, 13);
  v_grav := round(v_o.total / (1 + v_iva_pct/100.0), 2);
  v_iva := round(v_o.total - v_grav, 2);

  insert into ts_doc_series (doc_type, prefix, yr) values
    (v_tipo, case when v_tipo='ccf' then 'CCF' when v_tipo='factura' then 'FAC' else 'NC' end,
     extract(year from now())::int)
  on conflict (doc_type, yr) do nothing;

  select * into v_serie from ts_doc_series
   where doc_type = v_tipo and yr = extract(year from now())::int and active
   for update;

  update ts_doc_series set next_number = next_number + 1 where id = v_serie.id
   returning next_number - 1 into v_num;

  v_ctrl := 'DTE-' || case when v_tipo='ccf' then '03' when v_tipo='factura' then '01' else '05' end
            || '-' || v_serie.prefix || '1-' || lpad(v_num::text, 15, '0');

  insert into ts_pos_docs (doc_type, series, number, control_code, order_id,
      issuer, receiver, items, subtotal, discount, promo_code, gravada, iva, total, total_letters,
      payment_method, card_last4, card_auth, fiscal_valid, created_by)
  values (v_tipo, v_serie.prefix || '-' || v_serie.yr, v_num, v_ctrl, p_order_id,
      jsonb_build_object('name', coalesce(v_biz->>'name','TechStore SV'),
                         'legal_name', coalesce(v_biz->>'legal_name',''),
                         'nit', coalesce(v_biz->>'nit',''),
                         'nrc', coalesce(v_biz->>'nrc',''),
                         'address', coalesce(v_biz->>'address',''),
                         'phone', coalesce(v_biz->>'phone',''),
                         'iva_pct', v_iva_pct),
      coalesce(p_receiver, '{}'::jsonb), v_items,
      v_o.subtotal, v_o.discount, v_o.promo_code,
      v_grav, v_iva, v_o.total, p_total_letters,
      p_payment->>'method', p_payment->>'last4', p_payment->>'auth',
      false, auth.uid())
  returning * into v_doc;

  return v_doc;
end $function$
;
CREATE OR REPLACE FUNCTION public.ts_promo_auto_for(p_product_id uuid, p_total numeric)
 RETURNS jsonb
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
  select jsonb_build_object('code', c.code, 'name', c.name, 'discount', c.disc)
    from (select p.code, p.name,
                 case when p.discount_type = 'percent'
                      then round(p_total * p.discount_value / 100.0, 2)
                      else least(p.discount_value, p_total) end as disc
            from ts_promos p
           where p.active and p.kind = 'auto'
             and p.starts_at <= now()
             and (p.ends_at is null or p.ends_at >= now())
             and (p.max_uses is null or p.used_count < p.max_uses)
             and ts_promo_covers(p.id, p.scope, p_product_id)) c
   where c.disc > 0
   order by c.disc desc
   limit 1;
$function$
;
CREATE OR REPLACE FUNCTION public.ts_promo_check(p_code text, p_items jsonb)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
begin
  return ts_promo_eval(p_code, coalesce(p_items,'[]'::jsonb), auth.uid());
end $function$
;
CREATE OR REPLACE FUNCTION public.ts_promo_covers(p_promo_id uuid, p_scope text, p_product_id uuid)
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
  select case p_scope
    when 'all' then true
    when 'products' then exists (select 1 from ts_promo_products pp
                                  where pp.promo_id = p_promo_id and pp.product_id = p_product_id)
    when 'categories' then exists (select 1 from ts_promo_categories pc
                                     join ts_products pr on pr.category_id = pc.category_id
                                    where pc.promo_id = p_promo_id and pr.id = p_product_id)
    else false end;
$function$
;
CREATE OR REPLACE FUNCTION public.ts_promo_eval(p_code text, p_items jsonb, p_uid uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
declare
  v_p ts_promos; v_sub numeric(10,2) := 0; v_base numeric(10,2) := 0; v_disc numeric(10,2) := 0;
  v_lines jsonb := '[]'::jsonb; v_blocked jsonb := '[]'::jsonb;
  v_l record; v_auto jsonb; v_d numeric(10,2);
begin
  if p_code is null or trim(p_code) = '' then
    return jsonb_build_object('ok', false, 'message', 'Escribe un codigo');
  end if;

  select * into v_p from ts_promos where upper(code) = upper(trim(p_code));
  if not found then return jsonb_build_object('ok', false, 'message', 'Ese cupon no existe'); end if;
  if not v_p.active then return jsonb_build_object('ok', false, 'message', 'Ese cupon esta desactivado'); end if;
  if v_p.starts_at > now() then return jsonb_build_object('ok', false, 'message', 'Ese cupon todavia no empieza'); end if;
  if v_p.ends_at is not null and v_p.ends_at < now() then
    return jsonb_build_object('ok', false, 'message', 'Ese cupon vencio');
  end if;
  if v_p.max_uses is not null and v_p.used_count >= v_p.max_uses then
    return jsonb_build_object('ok', false, 'message', 'Ese cupon ya se agoto');
  end if;
  if v_p.owner_id is not null and p_uid is distinct from v_p.owner_id then
    return jsonb_build_object('ok', false, 'message', 'Ese cupon es de otra cuenta');
  end if;

  -- el subtotal se calcula con los precios del servidor, nunca con lo que mande el navegador
  select coalesce(sum(p.price * greatest(coalesce((x->>'qty')::int, 1), 1)), 0) into v_sub
    from jsonb_array_elements(coalesce(p_items, '[]'::jsonb)) x
    join ts_products p on p.id = (x->>'product_id')::uuid;

  if v_p.new_customers_only then
    if p_uid is null then
      return jsonb_build_object('ok', false, 'message', 'Ese cupon es solo para clientes con cuenta: pideles que se registren');
    end if;
    if exists (select 1 from ts_orders o where o.user_id = p_uid and o.status not in ('cancelado','reembolsado')) then
      return jsonb_build_object('ok', false, 'message', 'El cupon de bienvenida es solo para la primera compra');
    end if;
  end if;

  if p_uid is not null and v_p.max_uses_per_user > 0 then
    if (select count(*) from ts_promo_redemptions r where r.promo_id = v_p.id and r.user_id = p_uid) >= v_p.max_uses_per_user then
      return jsonb_build_object('ok', false, 'message', 'Ese cupon ya se uso el maximo de veces en esta cuenta');
    end if;
  end if;

  if v_sub < v_p.min_subtotal then
    return jsonb_build_object('ok', false, 'message', 'Ese cupon pide una compra minima de $' || v_p.min_subtotal);
  end if;

  if v_sub <= 0 then
    return jsonb_build_object('ok', false, 'message', 'El carrito esta vacio o los productos no existen');
  end if;

  for v_l in
    select p.id as pid, p.price * greatest(coalesce((x->>'qty')::int, 1), 1) as tot
      from jsonb_array_elements(coalesce(p_items, '[]'::jsonb)) x
      join ts_products p on p.id = (x->>'product_id')::uuid
  loop
    if v_l.pid is null then continue; end if;

    if v_p.kind <> 'auto' then
      v_auto := ts_promo_auto_for(v_l.pid, v_l.tot);
      if v_auto is not null and (v_auto->>'code') <> v_p.code then
        v_blocked := v_blocked || jsonb_build_object('product_id', v_l.pid, 'code', v_auto->>'code');
        continue;
      end if;
    end if;

    if not ts_promo_covers(v_p.id, v_p.scope, v_l.pid) then continue; end if;

    v_d := case when v_p.discount_type = 'percent'
                then round(v_l.tot * v_p.discount_value / 100.0, 2)
                else least(v_p.discount_value, v_l.tot) end;
    v_disc  := v_disc + v_d;
    v_base  := v_base + v_l.tot;
    v_lines := v_lines || jsonb_build_object('product_id', v_l.pid, 'total', v_l.tot, 'discount', v_d);
  end loop;

  if v_disc <= 0 then
    return jsonb_build_object('ok', false, 'blocked', v_blocked,
      'message', case when jsonb_array_length(v_blocked) = 0
                      then 'Ese cupon no cubre los productos de este carrito'
                      else 'Los productos de este carrito ya tienen una promocion propia, no se pueden sumar' end);
  end if;

  return jsonb_build_object('ok', true, 'promo_id', v_p.id, 'code', v_p.code, 'name', v_p.name,
    'discount', v_disc, 'base', v_base, 'subtotal', v_sub, 'auto', (v_p.kind = 'auto'),
    'lines', v_lines, 'blocked', v_blocked,
    'message', case when v_p.discount_type = 'percent'
                    then v_p.discount_value::text || '% de descuento'
                    else 'Descuento de $' || v_p.discount_value::text end);
end $function$
;
CREATE OR REPLACE FUNCTION public.ts_promo_options(p_items jsonb, p_uid uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
declare v_r record; v_out jsonb := '[]'::jsonb; v_e jsonb; v_usos int;
begin
  for v_r in
    select p.id, p.code, p.kind
      from ts_promos p
     where p.active
       and p.starts_at <= now() and (p.ends_at is null or p.ends_at >= now())
       and (p.max_uses is null or p.used_count < p.max_uses)
       and (p.owner_id is null or p.owner_id = p_uid)
     order by (p.kind in ('auto','bienvenida')) desc, p.discount_value desc, p.code
  loop
    -- cuantas veces lo uso ESTE cliente
    select count(*) into v_usos
      from ts_promo_redemptions r
     where r.promo_id = v_r.id and r.user_id = p_uid;

    -- si ya lo uso, no se le vuelve a ofrecer
    if v_usos > 0 then
      if (select p2.max_uses_per_user from ts_promos p2 where p2.id = v_r.id) is null
         or v_usos >= (select p3.max_uses_per_user from ts_promos p3 where p3.id = v_r.id) then
        continue;
      end if;
    end if;

    v_e := ts_promo_eval(v_r.code, p_items, p_uid);
    if (v_e->>'ok')::boolean then
      v_out := v_out || jsonb_build_object('code', v_r.code, 'name', v_e->>'name',
        'discount', (v_e->>'discount')::numeric, 'base', (v_e->>'base')::numeric,
        'auto', (v_r.kind in ('auto','bienvenida')), 'message', v_e->>'message');
    end if;
  end loop;
  return v_out;
end $function$
;
CREATE OR REPLACE FUNCTION public.ts_promo_recount()
 RETURNS integer
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
declare v_n int;
begin
  if not ts_is_admin() then raise exception 'Solo el administrador' using errcode='42501'; end if;
  update ts_promos p set used_count = coalesce((select count(*) from ts_promo_redemptions r where r.promo_id = p.id), 0);
  get diagnostics v_n = row_count;
  return v_n;
end $function$
;
CREATE OR REPLACE FUNCTION public.ts_promo_welcome_30d()
 RETURNS trigger
 LANGUAGE plpgsql
AS $function$
begin
  if new.kind = 'bienvenida' and new.ends_at is not null then
    if new.ends_at > new.starts_at + interval '30 days' then
      new.ends_at := new.starts_at + interval '30 days';
    end if;
  end if;
  return new;
end $function$
;
CREATE OR REPLACE FUNCTION public.ts_puede_subir_entrega(p_ruta text)
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
  select ts_is_staff()
      or exists (
           select 1 from ts_orders o
            where o.id::text = split_part(p_ruta, '/', 1)
              and o.courier_id = auth.uid());
$function$
;
CREATE OR REPLACE FUNCTION public.ts_puede_ver_entrega(p_ruta text)
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
  select ts_is_staff()
      or exists (
           select 1 from ts_orders o
            where o.id::text = split_part(p_ruta, '/', 1)
              and (o.user_id = auth.uid() or o.courier_id = auth.uid()));
$function$
;
CREATE OR REPLACE FUNCTION public.ts_purchase_cancel(p_purchase_id uuid)
 RETURNS ts_purchases
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
declare
  v_p ts_purchases;
begin
  if not ts_is_admin() then
    raise exception 'Solo el administrador puede cancelar compras' using errcode = '42501';
  end if;
  update ts_purchases set status = 'cancelada'
   where id = p_purchase_id and status = 'pendiente'
   returning * into v_p;
  if not found then raise exception 'Solo se puede cancelar una compra pendiente'; end if;
  return v_p;
end $function$
;
CREATE OR REPLACE FUNCTION public.ts_purchase_create(p_supplier_id uuid, p_items jsonb, p_notes text DEFAULT NULL::text)
 RETURNS ts_purchases
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
declare
  v_p ts_purchases;
  v_total numeric(12,2) := 0;
  v_item record;
begin
  if not ts_is_admin() then
    raise exception 'Solo el administrador puede registrar compras' using errcode = '42501';
  end if;
  if jsonb_array_length(coalesce(p_items,'[]'::jsonb)) = 0 then
    raise exception 'La compra necesita al menos un producto';
  end if;

  for v_item in select * from jsonb_to_recordset(p_items) as x(product_id uuid, qty int, unit_cost numeric) loop
    if v_item.qty is null or v_item.qty < 1 then raise exception 'Cantidad inválida'; end if;
    if v_item.unit_cost is null or v_item.unit_cost < 0 then raise exception 'Costo inválido'; end if;
    v_total := v_total + (v_item.qty * v_item.unit_cost);
  end loop;

  insert into ts_purchases (code, supplier_id, status, total, notes, created_by)
  values ('COM-' || lpad(nextval('ts_purchase_seq')::text, 5, '0'), p_supplier_id, 'pendiente', round(v_total,2), p_notes, auth.uid())
  returning * into v_p;

  insert into ts_purchase_items (purchase_id, product_id, sku, name, qty, unit_cost, line_total)
  select v_p.id, pr.id, pr.sku, pr.name, i.qty, i.unit_cost, round(i.qty * i.unit_cost, 2)
  from jsonb_to_recordset(p_items) as i(product_id uuid, qty int, unit_cost numeric)
  join ts_products pr on pr.id = i.product_id;

  return v_p;
end $function$
;
CREATE OR REPLACE FUNCTION public.ts_purchase_receive(p_purchase_id uuid)
 RETURNS ts_purchases
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
declare
  v_p ts_purchases;
  v_it record;
begin
  if not ts_is_admin() then
    raise exception 'Solo el administrador puede recibir compras' using errcode = '42501';
  end if;

  select * into v_p from ts_purchases where id = p_purchase_id for update;
  if not found then raise exception 'Compra no encontrada'; end if;
  if v_p.status <> 'pendiente' then raise exception 'Solo se pueden recibir compras pendientes'; end if;

  for v_it in select * from ts_purchase_items where purchase_id = p_purchase_id loop
    update ts_products set stock = stock + v_it.qty where id = v_it.product_id;

    insert into ts_product_costs (product_id, cost, updated_at)
    values (v_it.product_id, v_it.unit_cost, now())
    on conflict (product_id) do update set cost = excluded.cost, updated_at = now();

    insert into ts_inventory_movements (product_id, delta, reason, note, user_id)
    values (v_it.product_id, v_it.qty, 'entrada',
            'Compra ' || v_p.code || ' · costo ' || v_it.unit_cost, auth.uid());
  end loop;

  update ts_purchases set status = 'recibida', received_at = now()
   where id = p_purchase_id returning * into v_p;

  return v_p;
end $function$
;
CREATE OR REPLACE FUNCTION public.ts_push_borrar(p_endpoint text)
 RETURNS void
 LANGUAGE sql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
  delete from ts_push_subs where endpoint = p_endpoint and user_id = auth.uid();
$function$
;
CREATE OR REPLACE FUNCTION public.ts_push_notify()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
declare v_url text; v_secret text;
begin
  select value into v_url from ts_secrets where key = 'push_fn_url';
  select value into v_secret from ts_secrets where key = 'push_secret';
  if v_url is null or v_secret is null then return new; end if;
  begin
    perform net.http_post(
      url := v_url,
      headers := jsonb_build_object('Content-Type','application/json','x-push-secret', v_secret),
      body := jsonb_build_object('message_id', new.id, 'conversation_id', new.conversation_id),
      timeout_milliseconds := 4000);
  exception when others then null;  -- el aviso nunca frena el mensaje
  end;
  return new;
end $function$
;
CREATE OR REPLACE FUNCTION public.ts_push_save(p_endpoint text, p_p256dh text, p_auth text, p_ua text DEFAULT NULL::text)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
begin
  if auth.uid() is null then raise exception 'Hay que iniciar sesión' using errcode='42501'; end if;
  insert into ts_push_subs (user_id, endpoint, p256dh, auth, ua)
  values (auth.uid(), p_endpoint, p_p256dh, p_auth, p_ua)
  on conflict (endpoint) do update
     set p256dh = excluded.p256dh, auth = excluded.auth, ua = excluded.ua, user_id = excluded.user_id
   where ts_push_subs.user_id = auth.uid();
end $function$
;
CREATE OR REPLACE FUNCTION public.ts_quote_convert(p_quote_id uuid)
 RETURNS ts_orders
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
declare
  v_q ts_quotes;
  v_o ts_orders;
begin
  if not ts_is_staff() then
    raise exception 'Solo el personal puede convertir cotizaciones' using errcode = '42501';
  end if;
  select * into v_q from ts_quotes where id = p_quote_id for update;
  if not found then raise exception 'Cotización no encontrada'; end if;
  if v_q.status = 'convertida' then raise exception 'Esa cotización ya se convirtió en pedido'; end if;

  -- Un pedido nacido de cotización no es una venta de mostrador: va por el canal en línea.
  insert into ts_orders (code, user_id, channel, status, fulfillment,
    subtotal, shipping_cost, total, customer_name, customer_email, customer_phone, created_by)
  values ('TEC-' || lpad(nextval('ts_order_seq')::text, 6, '0'), null, 'online', 'pendiente_pago', 'retiro',
    v_q.subtotal, 0, v_q.total, v_q.customer_name, v_q.customer_email, v_q.customer_phone, auth.uid())
  returning * into v_o;

  insert into ts_order_items (order_id, product_id, sku, name, unit_price, qty, line_total)
  select v_o.id, qi.product_id, qi.sku, qi.name, qi.unit_price, qi.qty, qi.line_total
  from ts_quote_items qi where qi.quote_id = v_q.id;

  insert into ts_order_events (order_id, from_status, to_status, note, user_id)
  values (v_o.id, null, 'pendiente_pago', 'Creado desde cotización ' || v_q.code, auth.uid());

  update ts_quotes set status = 'convertida', converted_order_id = v_o.id, updated_at = now()
   where id = v_q.id;

  return v_o;
end $function$
;
CREATE OR REPLACE FUNCTION public.ts_quote_save(p_quote_id uuid, p_customer jsonb, p_items jsonb, p_valid_days integer DEFAULT 15, p_notes text DEFAULT NULL::text, p_discount numeric DEFAULT 0, p_status ts_quote_status DEFAULT 'borrador'::ts_quote_status)
 RETURNS ts_quotes
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
declare
  v_q ts_quotes;
  v_subtotal numeric(10,2) := 0;
  v_rate numeric(6,2) := 0;
  v_included boolean := true;
  v_base numeric(10,2);
  v_tax numeric(10,2) := 0;
  v_total numeric(10,2);
  v_item record;
  v_lines int := 0;
begin
  if not ts_is_staff() then
    raise exception 'Solo el personal puede crear cotizaciones' using errcode = '42501';
  end if;
  if jsonb_array_length(coalesce(p_items,'[]'::jsonb)) = 0 then
    raise exception 'La cotización necesita al menos un producto';
  end if;

  select coalesce((value->>'tax_rate')::numeric,0), coalesce((value->>'tax_included')::boolean,true)
    into v_rate, v_included from ts_settings where key = 'sales';

  for v_item in select * from jsonb_to_recordset(p_items) as x(product_id uuid, qty int) loop
    if v_item.qty is null or v_item.qty < 1 then raise exception 'Cantidad inválida'; end if;
    v_lines := v_lines + 1;
  end loop;

  select coalesce(sum(pr.price * i.qty),0) into v_subtotal
  from jsonb_to_recordset(p_items) as i(product_id uuid, qty int)
  join ts_products pr on pr.id = i.product_id;

  v_base := v_subtotal * (1 - coalesce(p_discount,0)/100);
  if v_included and v_rate > 0 then
    v_tax := v_base - (v_base / (1 + v_rate/100));
    v_total := v_base;
  elsif v_rate > 0 then
    v_tax := v_base * v_rate / 100;
    v_total := v_base + v_tax;
  else
    v_tax := 0;
    v_total := v_base;
  end if;
  v_total := round(v_total, 2);
  v_tax := round(v_tax, 2);
  v_base := round(v_base, 2);

  if p_quote_id is null then
    insert into ts_quotes (code, status, customer_name, customer_email, customer_phone, customer_address,
                           valid_until, notes, discount, tax_rate, subtotal, tax, total, created_by)
    values ('COT-' || lpad(nextval('ts_quote_seq')::text, 6, '0'), p_status,
            coalesce(p_customer->>'name','Cliente'), p_customer->>'email', p_customer->>'phone', p_customer->>'address',
            current_date + greatest(1, coalesce(p_valid_days,15)), p_notes,
            coalesce(p_discount,0), v_rate, v_base, v_tax, v_total, auth.uid())
    returning * into v_q;
  else
    update ts_quotes set
      status = p_status,
      customer_name = coalesce(p_customer->>'name','Cliente'),
      customer_email = p_customer->>'email',
      customer_phone = p_customer->>'phone',
      customer_address = p_customer->>'address',
      valid_until = current_date + greatest(1, coalesce(p_valid_days,15)),
      notes = p_notes, discount = coalesce(p_discount,0),
      tax_rate = v_rate, subtotal = v_base, tax = v_tax, total = v_total,
      updated_at = now()
    where id = p_quote_id and status <> 'convertida'
    returning * into v_q;
    if not found then raise exception 'Cotización no encontrada o ya convertida'; end if;
    delete from ts_quote_items where quote_id = p_quote_id;
  end if;

  insert into ts_quote_items (quote_id, product_id, sku, name, unit_price, qty, line_total)
  select v_q.id, p.id, p.sku, p.name, p.price, i.qty, p.price * i.qty
  from jsonb_to_recordset(p_items) as i(product_id uuid, qty int)
  join ts_products p on p.id = i.product_id;

  return v_q;
end $function$
;
CREATE OR REPLACE FUNCTION public.ts_recalc_slots()
 RETURNS integer
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
declare v_filas int;
begin
  update ts_delivery_slots s
  set booked = coalesce((
    select count(*) from ts_orders o
    where o.slot_id = s.id and o.status not in ('cancelado','reembolsado')
  ), 0)
  where s.booked is distinct from coalesce((
    select count(*) from ts_orders o
    where o.slot_id = s.id and o.status not in ('cancelado','reembolsado')
  ), 0);
  get diagnostics v_filas = row_count;
  return v_filas;
end $function$
;
CREATE OR REPLACE FUNCTION public.ts_redeem_referral(p_code text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
declare
  v_uid uuid := auth.uid();
  v_code text := upper(trim(coalesce(p_code,'')));
  v_ref uuid;
  v_exitosos int;
  v_nuevo boolean;
begin
  if v_uid is null then raise exception 'Inicia sesión primero' using errcode='28000'; end if;
  if v_code = '' then raise exception 'Escribí el código de quien te invitó'; end if;

  select id into v_ref from ts_profiles where upper(referral_code) = v_code and active;
  if v_ref is null then raise exception 'Ese código no existe'; end if;
  if v_ref = v_uid then raise exception 'No podés usar tu propio código'; end if;

  -- solo cuentas nuevas (sin compras entregadas)
  select not exists (select 1 from ts_orders o where o.user_id = v_uid and o.status in ('entregado','pagado','en_preparacion','listo','en_ruta')) into v_nuevo;
  if not v_nuevo then raise exception 'El código solo aplica a cuentas nuevas'; end if;

  if exists (select 1 from ts_referrals where referred_id = v_uid) then
    raise exception 'Ya tenés una invitación registrada';
  end if;

  select count(*) into v_exitosos from ts_referrals
   where referrer_id = v_ref and status='completado' and completed_at > now() - interval '1 year';
  if v_exitosos >= 10 then raise exception 'Quien te invitó ya llegó al límite de referidos'; end if;

  insert into ts_referrals (code_used, referrer_id, referred_id, status)
  values (v_code, v_ref, v_uid, 'pendiente');

  return jsonb_build_object('ok', true, 'code', v_code);
end $function$
;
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
  end if;
  return new;
end $function$
;
CREATE OR REPLACE FUNCTION public.ts_repl_deliver(p_id uuid, p_received_by text, p_doc text DEFAULT NULL::text, p_signature text DEFAULT NULL::text, p_photo text DEFAULT NULL::text, p_notes text DEFAULT NULL::text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
declare r ts_replacements; v_o ts_orders; v_doc text;
begin
  if not ts_is_courier() and not ts_is_staff() then
    raise exception 'Solo el personal cierra entregas' using errcode='42501';
  end if;
  select * into r from ts_replacements where id = p_id for update;
  if not found then raise exception 'Reemplazo no encontrado'; end if;
  if r.status = 'entregado' then
    return jsonb_build_object('ok', true, 'mensaje', 'Ese reemplazo ya estaba entregado');
  end if;

  select * into v_o from ts_orders where id = r.order_id;

  insert into ts_delivery_proofs (order_id, courier_id, received_by, doc_number, conformidad, notes, photo_path, signature_path)
  values (v_o.code, auth.uid(),
          coalesce(nullif(trim(coalesce(p_received_by,'')),''), v_o.customer_name),
          p_doc, true,
          coalesce(nullif(trim(coalesce(p_notes,'')),''), 'Acta de reemplazo · ' || coalesce(r.product_name,'producto')),
          p_photo, p_signature)
  returning order_id into v_doc;

  update ts_replacements
     set status = 'entregado', delivered_at = now(), signed_at = now(), updated_at = now()
   where id = r.id;

  insert into ts_order_events (order_id, note, user_id)
  values (r.order_id, 'Reemplazo entregado y firmado · ' || coalesce(r.product_name,'producto'), auth.uid());

  return jsonb_build_object('ok', true, 'mensaje', 'Reemplazo entregado');
end $function$
;
CREATE OR REPLACE FUNCTION public.ts_replacement_label(p_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
declare v jsonb;
begin
  if not ts_is_staff() and not ts_is_courier() then
    raise exception 'Solo el personal consulta etiquetas' using errcode='42501';
  end if;
  select jsonb_build_object(
    'id', r.id, 'order_code', o.code, 'product_name', r.product_name, 'qty', r.qty,
    'qr_code', r.qr_code, 'status', r.status,
    'customer_name', o.customer_name, 'customer_phone', o.customer_phone,
    'point_name', p.name, 'slot_date', s.slot_date,
    'slot_start', s.start_time, 'slot_end', s.end_time, 'created_at', r.created_at
  ) into v
  from ts_replacements r
  join ts_orders o on o.id = r.order_id
  left join ts_pickup_points p on p.id = r.point_id
  left join ts_delivery_slots s on s.id = r.slot_id
  where r.id = p_id;
  if v is null then raise exception 'Reemplazo no encontrado'; end if;
  return v;
end $function$
;
CREATE OR REPLACE FUNCTION public.ts_req_anular(p_id uuid, p_reason text)
 RETURNS ts_requisitions
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
declare v_r ts_requisitions;
begin
  if not ts_is_admin() then raise exception 'Solo el CEO anula requisiciones' using errcode = '42501'; end if;
  if coalesce(trim(p_reason),'') = '' then raise exception 'Escribe el motivo de la anulación'; end if;
  select * into v_r from ts_requisitions where id = p_id for update;
  if v_r.status in ('pagada','cerrada') then raise exception 'Una requisición pagada no se anula: registra una devolución'; end if;
  update ts_requisitions set status = 'anulada', rejected_reason = p_reason, updated_at = now()
   where id = p_id returning * into v_r;
  insert into ts_requisition_events (requisition_id, from_status, to_status, note, user_id)
  values (p_id, v_r.status, 'anulada', p_reason, auth.uid());
  return v_r;
end $function$
;
CREATE OR REPLACE FUNCTION public.ts_req_approve(p_id uuid, p_note text DEFAULT NULL::text)
 RETURNS ts_requisitions
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
declare v_r ts_requisitions; v_hash text;
begin
  if not ts_is_admin() then raise exception 'Solo el CEO puede aprobar requisiciones' using errcode = '42501'; end if;
  select * into v_r from ts_requisitions where id = p_id for update;
  if not found then raise exception 'Requisición no encontrada'; end if;
  if v_r.status not in ('borrador','solicitada') then raise exception 'Solo se aprueba una requisición pendiente'; end if;
  if not exists (select 1 from ts_requisition_items where requisition_id = p_id) then
    raise exception 'La requisición no tiene partidas';
  end if;

  v_hash := md5(v_r.code || ':' || v_r.total::text || ':' || coalesce(v_r.requested_by::text,'') || ':' || now()::text);

  update ts_requisitions set status = 'aprobada', approved_by = auth.uid(), approved_at = now(),
         approval_hash = v_hash, updated_at = now()
   where id = p_id returning * into v_r;

  insert into ts_requisition_events (requisition_id, from_status, to_status, note, user_id)
  values (p_id, 'solicitada', 'aprobada', coalesce(p_note, 'Aprobada') || ' · sello ' || substr(v_hash,1,10), auth.uid());

  return v_r;
end $function$
;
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
$function$
;
CREATE OR REPLACE FUNCTION public.ts_req_close(p_id uuid)
 RETURNS ts_requisitions
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
declare v_r ts_requisitions;
begin
  if not ts_is_admin() then raise exception 'Solo el CEO cierra requisiciones' using errcode = '42501'; end if;
  select * into v_r from ts_requisitions where id = p_id for update;
  if v_r.status <> 'pagada' then raise exception 'Solo se cierra una requisición pagada'; end if;
  update ts_requisitions set status = 'cerrada', updated_at = now() where id = p_id returning * into v_r;
  insert into ts_requisition_events (requisition_id, from_status, to_status, note, user_id)
  values (p_id, 'pagada', 'cerrada', 'Requisición cerrada y conciliada', auth.uid());
  return v_r;
end $function$
;
CREATE OR REPLACE FUNCTION public.ts_req_invoice(p_id uuid, p_invoice text, p_subtotal numeric, p_tax numeric, p_retention numeric)
 RETURNS ts_requisitions
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
declare v_r ts_requisitions;
begin
  if not ts_is_admin() then raise exception 'Solo el CEO registra facturas' using errcode = '42501'; end if;
  select * into v_r from ts_requisitions where id = p_id for update;
  if v_r.status not in ('recibida','facturada') then raise exception 'Primero se recibe la compra'; end if;
  if coalesce(trim(p_invoice),'') = '' then raise exception 'Escribe el número de factura'; end if;

  update ts_requisitions set status = 'facturada', invoice_number = p_invoice, invoiced_at = now(),
         subtotal = coalesce(p_subtotal, subtotal), tax = coalesce(p_tax, tax),
         retention = coalesce(p_retention, retention),
         total = round(coalesce(p_subtotal, subtotal) + coalesce(p_tax, tax) - coalesce(p_retention, retention), 2),
         updated_at = now()
   where id = p_id returning * into v_r;

  insert into ts_requisition_events (requisition_id, from_status, to_status, note, user_id)
  values (p_id, 'recibida', 'facturada', 'Factura ' || p_invoice, auth.uid());
  return v_r;
end $function$
;
CREATE OR REPLACE FUNCTION public.ts_req_issue_oc(p_id uuid)
 RETURNS ts_requisitions
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
declare v_r ts_requisitions;
begin
  if not ts_is_admin() then raise exception 'Solo el CEO emite órdenes de compra' using errcode = '42501'; end if;
  select * into v_r from ts_requisitions where id = p_id for update;
  if v_r.status <> 'aprobada' then raise exception 'La requisición debe estar aprobada'; end if;
  update ts_requisitions set status = 'orden_emitida',
         oc_code = coalesce(oc_code, 'OC-' || lpad(nextval('ts_oc_seq')::text, 5, '0')),
         oc_issued_at = now(), updated_at = now()
   where id = p_id returning * into v_r;
  insert into ts_requisition_events (requisition_id, from_status, to_status, note, user_id)
  values (p_id, 'aprobada', 'orden_emitida', 'Orden de compra ' || v_r.oc_code, auth.uid());
  return v_r;
end $function$
;
CREATE OR REPLACE FUNCTION public.ts_req_pay(p_id uuid, p_method text, p_ref text DEFAULT NULL::text, p_from_cash boolean DEFAULT false)
 RETURNS ts_requisitions
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
declare v_r ts_requisitions; v_sess ts_cash_sessions; v_mov uuid;
begin
  if not ts_is_admin() then raise exception 'Solo el CEO registra pagos' using errcode = '42501'; end if;
  select * into v_r from ts_requisitions where id = p_id for update;
  if v_r.status <> 'facturada' then raise exception 'Primero debe estar facturada'; end if;

  if p_from_cash then
    select * into v_sess from ts_cash_sessions where status = 'abierta' order by opened_at desc limit 1;
    if not found then raise exception 'No hay caja abierta: abre la caja o registra el pago fuera de caja'; end if;
    insert into ts_cash_movements (session_id, kind, amount, reason, user_id)
    values (v_sess.id, 'egreso', v_r.total, 'Requisición ' || v_r.code || ' · ' || coalesce(v_r.invoice_number,'factura'), auth.uid())
    returning id into v_mov;
  end if;

  update ts_requisitions set status = 'pagada', paid_at = now(), payment_method = p_method,
         payment_ref = p_ref, cash_movement_id = v_mov, updated_at = now()
   where id = p_id returning * into v_r;

  insert into ts_requisition_events (requisition_id, from_status, to_status, note, user_id)
  values (p_id, 'facturada', 'pagada', 'Pago ' || p_method || case when p_from_cash then ' (desde caja)' else '' end, auth.uid());
  return v_r;
end $function$
;
CREATE OR REPLACE FUNCTION public.ts_req_receive(p_id uuid, p_note text DEFAULT NULL::text)
 RETURNS ts_requisitions
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
declare
  v_r ts_requisitions; v_it record; v_purchase ts_purchases; v_total numeric := 0;
  v_con_productos boolean;
begin
  if not ts_is_staff() then raise exception 'Solo el personal puede registrar la recepción' using errcode = '42501'; end if;
  select * into v_r from ts_requisitions where id = p_id for update;
  if not found then raise exception 'Requisición no encontrada'; end if;
  if v_r.status not in ('orden_emitida','aprobada') then raise exception 'Primero debe estar aprobada la compra'; end if;

  select exists (select 1 from ts_requisition_items where requisition_id = p_id and product_id is not null)
    into v_con_productos;

  -- Solo se crea compra e inventario si hay partidas ligadas al catálogo
  if v_r.kind = 'producto' and v_r.purchase_id is null and v_con_productos then
    select coalesce(sum(line_total), 0) into v_total from ts_requisition_items where requisition_id = p_id;
    insert into ts_purchases (code, supplier_id, status, total, notes, created_by)
    values ('COM-' || lpad(nextval('ts_purchase_seq')::text, 5, '0'), v_r.supplier_id, 'pendiente',
            v_total, 'Desde requisición ' || v_r.code, auth.uid())
    returning * into v_purchase;

    insert into ts_purchase_items (purchase_id, product_id, sku, name, qty, unit_cost, line_total)
    select v_purchase.id, i.product_id, coalesce(pr.sku, 'SERV'), i.description, i.qty::int, i.unit_price, i.line_total
      from ts_requisition_items i left join ts_products pr on pr.id = i.product_id
     where i.requisition_id = p_id and i.product_id is not null;

    for v_it in select * from ts_requisition_items where requisition_id = p_id and product_id is not null loop
      update ts_products set stock = stock + v_it.qty::int where id = v_it.product_id;
      insert into ts_product_costs (product_id, cost, updated_at)
      values (v_it.product_id, v_it.unit_price, now())
      on conflict (product_id) do update set cost = excluded.cost, updated_at = now();
      insert into ts_inventory_movements (product_id, delta, reason, note, user_id)
      values (v_it.product_id, v_it.qty::int, 'entrada', 'Requisición ' || v_r.code, auth.uid());
    end loop;

    update ts_purchases set status = 'recibida', received_at = now() where id = v_purchase.id;
    update ts_requisitions set purchase_id = v_purchase.id where id = p_id;
  end if;

  update ts_requisitions set status = 'recibida', received_at = now(), received_by = auth.uid(),
         updated_at = now()
   where id = p_id returning * into v_r;

  insert into ts_requisition_events (requisition_id, from_status, to_status, note, user_id)
  values (p_id, 'orden_emitida', 'recibida', coalesce(p_note, 'Recepción registrada'), auth.uid());
  return v_r;
end $function$
;
CREATE OR REPLACE FUNCTION public.ts_req_save(p_id uuid, p_kind text, p_title text, p_department uuid, p_supplier uuid, p_items jsonb, p_justification text DEFAULT NULL::text, p_notes text DEFAULT NULL::text, p_submit boolean DEFAULT false)
 RETURNS ts_requisitions
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
declare
  v_r ts_requisitions;
  v_cfg jsonb := ts_tax_cfg();
  v_sub numeric(12,2) := 0;
  v_tax numeric(12,2) := 0;
  v_ret numeric(12,2) := 0;
  v_iva numeric := coalesce((v_cfg->>'iva')::numeric, 0);
  v_retpct numeric := coalesce((v_cfg->>'retention_services')::numeric, 0);
  v_aplica_ret boolean := coalesce((v_cfg->>'apply_retention')::boolean, false);
begin
  if not ts_is_staff() then
    raise exception 'Solo el personal puede crear requisiciones' using errcode = '42501';
  end if;
  if coalesce(trim(p_title), '') = '' then raise exception 'Ponle un título a la requisición'; end if;
  if jsonb_typeof(p_items) <> 'array' or jsonb_array_length(p_items) = 0 then
    raise exception 'La requisición necesita al menos una partida';
  end if;

  select coalesce(sum(round((i.qty * i.unit_price)::numeric, 2)), 0) into v_sub
    from jsonb_to_recordset(p_items) as i(description text, product_id uuid, qty numeric, unit_price numeric);

  v_tax := round(v_sub * v_iva / 100.0, 2);
  if p_kind = 'servicio' and v_aplica_ret then
    v_ret := round(v_sub * v_retpct / 100.0, 2);
  end if;

  if p_id is null then
    insert into ts_requisitions (kind, title, department_id, supplier_id, requested_by,
      justification, notes, status, subtotal, tax, retention, total)
    values (p_kind, p_title, p_department, p_supplier, auth.uid(),
      p_justification, p_notes, case when p_submit then 'solicitada'::ts_req_status else 'borrador'::ts_req_status end,
      v_sub, v_tax, v_ret, round(v_sub + v_tax - v_ret, 2))
    returning * into v_r;
  else
    select * into v_r from ts_requisitions where id = p_id for update;
    if not found then raise exception 'Requisición no encontrada'; end if;
    if not ts_is_admin() and (v_r.requested_by <> auth.uid() or v_r.status not in ('borrador','solicitada')) then
      raise exception 'Esta requisición ya no se puede editar' using errcode = '42501';
    end if;

    update ts_requisitions set
      kind = p_kind, title = p_title, department_id = p_department, supplier_id = p_supplier,
      justification = p_justification, notes = p_notes,
      status = case when p_submit and status = 'borrador' then 'solicitada'::ts_req_status else status end,
      subtotal = v_sub, tax = v_tax, retention = v_ret, total = round(v_sub + v_tax - v_ret, 2),
      updated_at = now()
    where id = p_id returning * into v_r;

    delete from ts_requisition_items where requisition_id = p_id;
  end if;

  insert into ts_requisition_items (requisition_id, product_id, description, qty, unit_price, line_total)
  select v_r.id, i.product_id, i.description, i.qty, i.unit_price, round(i.qty * i.unit_price, 2)
  from jsonb_to_recordset(p_items) as i(description text, product_id uuid, qty numeric, unit_price numeric);

  insert into ts_requisition_events (requisition_id, to_status, note, user_id)
  values (v_r.id, v_r.status, case when p_id is null then 'Requisición creada' else 'Requisición actualizada' end, auth.uid());

  return v_r;
end $function$
;
CREATE OR REPLACE FUNCTION public.ts_req_set_status(p_id uuid, p_status ts_req_status, p_note text DEFAULT NULL::text)
 RETURNS ts_requisitions
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
declare v_r ts_requisitions; v_prev ts_req_status;
begin
  if not ts_is_admin() then raise exception 'Solo el CEO aprueba y autoriza' using errcode = '42501'; end if;
  select * into v_r from ts_requisitions where id = p_id for update;
  if not found then raise exception 'Requisición no encontrada'; end if;
  v_prev := v_r.status;
  update ts_requisitions set status = p_status, updated_at = now() where id = p_id returning * into v_r;
  insert into ts_requisition_events (requisition_id, from_status, to_status, note, user_id)
  values (p_id, v_prev, p_status, p_note, auth.uid());
  return v_r;
end $function$
;
CREATE OR REPLACE FUNCTION public.ts_request_phone_code(p_phone text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
declare
  v_uid uuid := auth.uid();
  v_digits text := regexp_replace(coalesce(p_phone,''), '[^0-9]', '', 'g');
  v_code text;
  v_mode text := coalesce(ts_setting('security')->>'phone_mode', 'demo');
  v_ttl int := coalesce((ts_setting('security')->>'code_ttl_minutes')::int, 10);
begin
  if v_uid is null then raise exception 'Inicia sesión primero' using errcode = '28000'; end if;
  if length(v_digits) = 11 and left(v_digits,3) = '503' then v_digits := substr(v_digits, 4); end if;
  if length(v_digits) <> 8 then
    raise exception 'Escribe un número de El Salvador de 8 dígitos (ej. 7123 4567)';
  end if;

  if (select count(*) from ts_phone_verifications
       where user_id = v_uid and created_at > now() - interval '15 minutes') >= 5 then
    raise exception 'Demasiados intentos. Espera 15 minutos.';
  end if;

  v_code := lpad((floor(random() * 900000) + 100000)::int::text, 6, '0');

  insert into ts_phone_verifications (user_id, phone, code, expires_at)
  values (v_uid, v_digits, v_code, now() + (v_ttl || ' minutes')::interval);

  return jsonb_build_object(
    'sent', true,
    'phone', v_digits,
    'mode', v_mode,
    'message', case when v_mode = 'demo'
                    then 'Modo prueba: el código se muestra en pantalla (en producción se envía por WhatsApp).'
                    else 'Te enviamos un código por WhatsApp al ' || v_digits end,
    'demo_code', case when v_mode = 'demo' then v_code else null end
  );
end $function$
;
CREATE OR REPLACE FUNCTION public.ts_reschedule_replacement(p_id uuid, p_slot_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
declare r ts_replacements; s ts_delivery_slots; v_o ts_orders;
        v_prev uuid; v_cap int; v_qr text; v_cambio int;
begin
  select * into r from ts_replacements where id = p_id for update;
  if not found then raise exception 'No encontramos ese reemplazo'; end if;
  if r.user_id <> auth.uid() and not ts_is_staff() then
    raise exception 'Ese reemplazo no es tuyo' using errcode = '42501';
  end if;
  if r.status not in ('pendiente','agendado') then
    raise exception 'Este reemplazo ya no se puede reprogramar';
  end if;

  select * into v_o from ts_orders where id = r.order_id;

  select * into s from ts_delivery_slots where id = p_slot_id for update;
  if not found then raise exception 'Esa franja no existe'; end if;
  if s.slot_date < current_date then raise exception 'Esa fecha ya pasó'; end if;
  v_cap := coalesce(s.capacity, 0);
  if coalesce(s.booked,0) >= v_cap and s.id is distinct from r.slot_id then
    raise exception 'Esa franja ya está ocupada';
  end if;

  v_cambio := case when r.slot_id is not null and r.slot_id <> s.id then 1 else 0 end;

  if v_cambio = 1 and coalesce(v_o.payment_method,'') = 'tarjeta'
     and coalesce(r.reschedules,0) >= 1 then
    raise exception 'Este pedido ya usó su única reagenda (pago con tarjeta). Si no llega, se cancela y se devuelve el stock.';
  end if;

  v_prev := r.slot_id;
  if v_prev is not null and v_prev <> s.id then
    update ts_delivery_slots set booked = greatest(coalesce(booked,0) - 1, 0) where id = v_prev;
  end if;
  if v_prev is distinct from s.id then
    update ts_delivery_slots set booked = coalesce(booked,0) + 1 where id = s.id;
  end if;

  v_qr := coalesce(r.qr_code, 'REP-' || upper(substr(md5(gen_random_uuid()::text), 1, 6)));

  update ts_replacements
     set slot_id = s.id, point_id = s.point_id,
         scheduled_for = ((s.slot_date + s.start_time) at time zone 'America/El_Salvador'),
         qr_code = v_qr,
         issued_at = coalesce(r.issued_at, now()),
         reschedules = coalesce(r.reschedules,0) + v_cambio,
         status = 'agendado', updated_at = now()
   where id = r.id;

  insert into ts_order_events (order_id, note, user_id)
  values (r.order_id,
    case when v_cambio = 1 then 'Reemplazo reagendado' else 'Reemplazo agendado' end ||
    ' · ' || coalesce(r.product_name,'producto') || ' · ' ||
    to_char(s.slot_date,'DD/MM') || ' de ' || to_char(s.start_time,'HH24:MI') ||
    ' a ' || to_char(s.end_time,'HH24:MI') || ' en ' ||
    coalesce((select name from ts_pickup_points where id = s.point_id),'el punto de entrega'),
    auth.uid());

  insert into ts_admin_alerts (kind, order_id, incident_id, title, body, payload)
  values ('reemplazo', r.order_id, r.incident_id,
          (case when v_cambio = 1 then 'Reagenda' else 'Reemplazo agendado' end) ||
          ' · ' || coalesce(r.product_name,'producto'),
          'Cliente ' || coalesce(v_o.customer_name,'') || ' eligió ' ||
          to_char(s.slot_date,'DD/MM') || ' de ' || to_char(s.start_time,'HH24:MI') ||
          ' a ' || to_char(s.end_time,'HH24:MI'),
          jsonb_build_object('replacement', r.id, 'slot', s.id, 'motivo', r.reason));

  return jsonb_build_object('ok', true, 'fecha', s.slot_date,
    'desde', s.start_time, 'hasta', s.end_time, 'qr', v_qr,
    'reagendas', coalesce(r.reschedules,0) + v_cambio,
    'punto', (select name from ts_pickup_points where id = s.point_id),
    'mensaje', 'Listo: te esperamos el ' || to_char(s.slot_date,'DD/MM') || ' de ' ||
               to_char(s.start_time,'HH24:MI') || ' a ' || to_char(s.end_time,'HH24:MI'));
end $function$
;
CREATE OR REPLACE FUNCTION public.ts_rfq_create(p_req uuid, p_supplier uuid DEFAULT NULL::uuid, p_to text DEFAULT NULL::text, p_cc text DEFAULT NULL::text, p_note text DEFAULT NULL::text, p_days integer DEFAULT 5)
 RETURNS ts_quote_requests
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
declare
  v_r       ts_requisitions;
  v_s       ts_suppliers;
  v_biz     jsonb;
  v_to      text;
  v_cc      text;
  v_code    text;
  v_subject text;
  v_body    text;
  v_rows    text;
  v_count   integer;
  v_row     ts_quote_requests;
  v_dead    date;
begin
  if not ts_is_staff() then
    raise exception 'Solo el personal puede solicitar cotizaciones' using errcode = '42501';
  end if;
  if not ts_req_can_see(p_req) then
    raise exception 'No tienes acceso a esta requisición' using errcode = '42501';
  end if;

  select * into v_r from ts_requisitions where id = p_req for update;
  if not found then raise exception 'Requisición no encontrada'; end if;
  if v_r.status not in ('borrador','solicitada','aprobada') then
    raise exception 'No se pueden pedir cotizaciones en estado "%"', v_r.status;
  end if;

  select * into v_s from ts_suppliers where id = coalesce(p_supplier, v_r.supplier_id);
  if not found then raise exception 'Selecciona el proveedor al que se enviará la solicitud'; end if;
  if v_s.active is false then raise exception 'El proveedor "%" está pausado', v_s.name; end if;

  v_to := coalesce(nullif(trim(p_to), ''), nullif(trim(v_s.email), ''));
  if v_to is null then
    raise exception 'El proveedor "%" no tiene correo registrado. Agrégalo antes de enviar.', v_s.name;
  end if;

  v_biz := coalesce((select value from ts_settings where key = 'business'), '{}'::jsonb);
  v_cc  := coalesce(nullif(trim(p_cc), ''), nullif(trim(coalesce(v_biz->>'email','')), ''));

  select count(*), coalesce(string_agg(
      '<tr>'
      || '<td style="padding:7px 8px;border-bottom:1px solid #e6e6e6;color:#888;font:12px monospace">' || (select count(*) from ts_requisition_items j where j.requisition_id = i.requisition_id and j.id <= i.id) || '</td>'
      || '<td style="padding:7px 8px;border-bottom:1px solid #e6e6e6">' || ts_rfq_esc(i.description) || '</td>'
      || '<td style="padding:7px 8px;border-bottom:1px solid #e6e6e6;text-align:right;white-space:nowrap">'
      || trim(to_char(i.qty, 'FM999999990.99')) || '</td>'
      || '<td style="padding:7px 8px;border-bottom:1px solid #e6e6e6;border-left:1px dashed #ccc">&nbsp;</td>'
      || '</tr>', '' order by i.id), '')
    into v_count, v_rows
    from ts_requisition_items i where i.requisition_id = p_req;

  if v_count = 0 then raise exception 'La requisición no tiene partidas'; end if;

  v_dead  := current_date + greatest(coalesce(p_days, 5), 1);
  v_code  := 'SC-' || to_char(now(), 'YYYY') || '-' || lpad(nextval('ts_rfq_seq')::text, 5, '0');
  v_subject := '[' || v_code || '] Solicitud de cotización · ' || v_r.code || ' · '
               || coalesce(nullif(v_biz->>'name',''), 'TechStore');

  v_body :=
    '<div style="font-family:-apple-system,Segoe UI,Roboto,Helvetica,Arial,sans-serif;max-width:640px;color:#1a1a1a;line-height:1.5">'
    || '<p style="margin:0 0 4px;font:12px monospace;letter-spacing:.08em;color:#ff3300">'
    || ts_rfq_esc(v_code) || ' · ' || ts_rfq_esc(v_r.code) || '</p>'
    || '<h2 style="margin:0 0 14px;font-size:20px">Solicitud de cotización</h2>'
    || '<p style="margin:0 0 12px">Estimados <b>' || ts_rfq_esc(v_s.name) || '</b>,</p>'
    || '<p style="margin:0 0 14px">Solicitamos su cotización para el siguiente requerimiento. '
    || 'Por favor indique <b>precio unitario, total, tiempo de entrega y validez de la oferta</b>.</p>'
    || '<table style="border-collapse:collapse;width:100%;font-size:14px;margin:0 0 14px">'
    || '<thead><tr style="background:#f5f5f5">'
    || '<th style="text-align:left;padding:7px 8px;border-bottom:2px solid #ddd;font:11px monospace;color:#666">#</th>'
    || '<th style="text-align:left;padding:7px 8px;border-bottom:2px solid #ddd;font:11px monospace;color:#666">DESCRIPCIÓN</th>'
    || '<th style="text-align:right;padding:7px 8px;border-bottom:2px solid #ddd;font:11px monospace;color:#666">CANT.</th>'
    || '<th style="text-align:left;padding:7px 8px;border-bottom:2px solid #ddd;border-left:1px dashed #ccc;font:11px monospace;color:#666">PRECIO UNIT. / TOTAL</th>'
    || '</tr></thead><tbody>' || v_rows || '</tbody></table>'
    || '<table style="font-size:13px;color:#444;margin:0 0 14px">'
    || '<tr><td style="padding:2px 10px 2px 0;color:#888">Referencia</td><td><b>' || ts_rfq_esc(v_r.code) || '</b> · ' || ts_rfq_esc(v_code) || '</td></tr>'
    || '<tr><td style="padding:2px 10px 2px 0;color:#888">Tipo</td><td>' || case when v_r.kind = 'servicio' then 'Contratación de servicio' else 'Compra de productos' end || '</td></tr>'
    || '<tr><td style="padding:2px 10px 2px 0;color:#888">Concepto</td><td>' || ts_rfq_esc(v_r.title) || '</td></tr>'
    || '<tr><td style="padding:2px 10px 2px 0;color:#888">Respuesta antes de</td><td><b>' || to_char(v_dead, 'DD/MM/YYYY') || '</b></td></tr>'
    || '</table>'
    || case when coalesce(trim(p_note), '') <> '' then
         '<div style="background:#fafafa;border-left:3px solid #ff3300;padding:10px 12px;margin:0 0 14px;font-size:14px">'
         || ts_rfq_esc(p_note) || '</div>' else '' end
    || '<p style="margin:0 0 14px;font-size:14px">Para dar seguimiento, responda este correo <b>manteniendo el código '
    || ts_rfq_esc(v_code) || ' en el asunto</b>.</p>'
    || '<p style="margin:0 0 4px;font-size:14px">Saludos,</p>'
    || '<p style="margin:0;font-size:14px"><b>' || ts_rfq_esc(coalesce(nullif(v_biz->>'name',''), 'TechStore')) || '</b>'
    || case when coalesce(v_biz->>'legal_name','') <> '' then '<br><span style="color:#666">' || ts_rfq_esc(v_biz->>'legal_name') || '</span>' else '' end
    || case when coalesce(v_biz->>'phone','') <> '' then '<br><span style="color:#666">Tel. ' || ts_rfq_esc(v_biz->>'phone') || '</span>' else '' end
    || case when coalesce(v_biz->>'nit','') <> '' then '<br><span style="color:#666">NIT ' || ts_rfq_esc(v_biz->>'nit') || '</span>' else '' end
    || '</p>'
    || '<hr style="border:0;border-top:1px solid #eee;margin:18px 0 8px">'
    || '<p style="margin:0;font:11px monospace;color:#999">' || ts_rfq_esc(v_code) || ' · ' || ts_rfq_esc(v_r.code)
    || ' · generado ' || to_char(now() at time zone 'America/El_Salvador', 'YYYY-MM-DD HH24:MI') || ' (SV)'
    || ' · documento trazable, no modificar el folio</p>'
    || '</div>';

  insert into ts_quote_requests (code, requisition_id, supplier_id, supplier_name, to_email, cc_email,
                                 subject, body_html, status, created_by)
  values (v_code, p_req, v_s.id, v_s.name, v_to, v_cc, v_subject, v_body, 'programada', auth.uid())
  returning * into v_row;

  insert into ts_requisition_events (requisition_id, from_status, to_status, note, user_id)
  values (p_req, v_r.status, v_r.status,
          'Solicitud de cotización ' || v_code || ' preparada para ' || v_s.name || ' <' || v_to || '>',
          auth.uid());

  return v_row;
end $function$
;
CREATE OR REPLACE FUNCTION public.ts_rfq_esc(p text)
 RETURNS text
 LANGUAGE sql
 IMMUTABLE
AS $function$
  select replace(replace(replace(coalesce(p, ''), '&', '&amp;'), '<', '&lt;'), '>', '&gt;')
$function$
;
CREATE OR REPLACE FUNCTION public.ts_rfq_failed(p_id uuid, p_error text)
 RETURNS ts_quote_requests
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
declare v_row ts_quote_requests;
begin
  update ts_quote_requests
     set status = 'fallida', attempts = attempts + 1, last_error = left(p_error, 500)
   where id = p_id
  returning * into v_row;
  if not found then raise exception 'Solicitud de cotización no encontrada'; end if;
  return v_row;
end $function$
;
CREATE OR REPLACE FUNCTION public.ts_rfq_sent(p_id uuid, p_message_id text, p_transport text)
 RETURNS ts_quote_requests
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
declare v_row ts_quote_requests; v_status ts_req_status;
begin
  update ts_quote_requests
     set status = 'enviada', sent_at = now(), provider_message_id = p_message_id,
         transport = p_transport, attempts = attempts + 1, last_error = null
   where id = p_id
  returning * into v_row;
  if not found then raise exception 'Solicitud de cotización no encontrada'; end if;

  select status into v_status from ts_requisitions where id = v_row.requisition_id;
  insert into ts_requisition_events (requisition_id, from_status, to_status, note, user_id)
  values (v_row.requisition_id, v_status, v_status,
          'Solicitud de cotización ' || v_row.code || ' enviada a ' || coalesce(v_row.supplier_name, 'proveedor')
          || ' <' || v_row.to_email || '>'
          || case when v_row.cc_email is not null then ' · copia a ' || v_row.cc_email else '' end
          || ' · vía ' || coalesce(p_transport, 'correo'),
          v_row.created_by);
  return v_row;
end $function$
;
CREATE OR REPLACE FUNCTION public.ts_route_rank(p_point uuid)
 RETURNS integer
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
  select coalesce((select sort from ts_pickup_points where id = p_point), 99);
$function$
;
CREATE OR REPLACE FUNCTION public.ts_sales_summary(p_days integer DEFAULT 30)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
declare
  v_days int := greatest(1, least(coalesce(p_days, 30), 365));
  v_from date := current_date - (greatest(1, least(coalesce(p_days,30),365)) - 1);
  v_prev_from date := current_date - (v_days * 2 - 1);
  v_prev_to date := current_date - v_days;
  v_admin boolean := ts_is_admin();
begin
  if not ts_is_staff() then
    raise exception 'Solo el personal puede ver el reporte de ventas' using errcode = '42501';
  end if;

  return (
    with o as (
      select o.id, o.channel, o.total, o.shipping_cost,
             coalesce(o.paid_at, o.created_at) as paid
      from ts_orders o
      where o.status in ('pagado','en_preparacion','listo','entregado')
        and coalesce(o.paid_at, o.created_at)::date >= v_from
    ),
    it as (
      select i.order_id, i.sku, i.name, i.qty, i.line_total,
             case when v_admin then coalesce(pc.cost, 0) * i.qty else 0 end as cost
      from ts_order_items i
      join o on o.id = i.order_id
      left join ts_product_costs pc on pc.product_id = i.product_id
    ),
    prev as (
      select coalesce(sum(o.total), 0) as revenue, count(*) as orders
      from ts_orders o
      where o.status in ('pagado','en_preparacion','listo','entregado')
        and coalesce(o.paid_at, o.created_at)::date between v_prev_from and v_prev_to
    )
    select jsonb_build_object(
      'range_days', v_days,
      'from_date', v_from,
      'to_date', current_date,
      'is_admin', v_admin,
      'totals', jsonb_build_object(
        'revenue', coalesce((select sum(total) from o), 0),
        'products', coalesce((select sum(line_total) from it), 0),
        'shipping', coalesce((select sum(shipping_cost) from o), 0),
        'orders', coalesce((select count(*) from o), 0),
        'units', coalesce((select sum(qty) from it), 0),
        'avg_ticket', case when (select count(*) from o) > 0
                          then round((select sum(total) from o) / (select count(*) from o), 2) else 0 end,
        'cost', case when v_admin then coalesce((select sum(cost) from it), 0) else null end,
        'margin', case when v_admin
                       then coalesce((select sum(line_total) from it), 0) - coalesce((select sum(cost) from it), 0)
                       else null end
      ),
      'previous', jsonb_build_object(
        'revenue', (select revenue from prev),
        'orders', (select orders from prev)
      ),
      'daily', coalesce((
        select jsonb_agg(jsonb_build_object('day', d.day, 'revenue', d.revenue, 'orders', d.orders) order by d.day)
        from (select paid::date as day, sum(total) as revenue, count(*) as orders from o group by 1) d
      ), '[]'::jsonb),
      'by_channel', coalesce((
        select jsonb_agg(jsonb_build_object('channel', c.channel, 'revenue', c.revenue, 'orders', c.orders) order by c.revenue desc)
        from (select channel::text as channel, sum(total) as revenue, count(*) as orders from o group by 1) c
      ), '[]'::jsonb),
      'by_payment', coalesce((
        select jsonb_agg(jsonb_build_object('provider', p.provider, 'revenue', p.revenue, 'count', p.cnt) order by p.revenue desc)
        from (
          select coalesce(pay.provider, 'sin registro') as provider, sum(pay.amount) as revenue, count(*) as cnt
          from ts_payments pay join o on o.id = pay.order_id
          where pay.status = 'aprobado'
          group by 1
        ) p
      ), '[]'::jsonb),
      'top_products', coalesce((
        select jsonb_agg(jsonb_build_object('sku', t.sku, 'name', t.name, 'units', t.units, 'revenue', t.revenue) order by t.revenue desc)
        from (
          select it.sku, max(it.name) as name, sum(it.qty) as units, sum(it.line_total) as revenue
          from it group by it.sku order by sum(it.line_total) desc limit 8
        ) t
      ), '[]'::jsonb)
    )
  );
end $function$
;
CREATE OR REPLACE FUNCTION public.ts_save_secret(p_key text, p_value text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
begin
  if not ts_is_admin() then
    raise exception 'Solo el administrador guarda credenciales' using errcode = '42501';
  end if;
  if coalesce(trim(p_value), '') = '' then
    delete from ts_secrets where key = p_key;
    return jsonb_build_object('key', p_key, 'configured', false);
  end if;
  insert into ts_secrets (key, value, updated_at, updated_by)
  values (p_key, trim(p_value), now(), auth.uid())
  on conflict (key) do update set value = excluded.value, updated_at = now(), updated_by = auth.uid();
  return jsonb_build_object('key', p_key, 'configured', true);
end $function$
;
CREATE OR REPLACE FUNCTION public.ts_save_setting(p_key text, p_value jsonb)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
begin
  if not ts_is_admin() then
    raise exception 'Solo el administrador puede cambiar la configuración' using errcode = '42501';
  end if;
  insert into ts_settings (key, value, updated_at, updated_by)
  values (p_key, p_value, now(), auth.uid())
  on conflict (key) do update set value = excluded.value, updated_at = now(), updated_by = auth.uid();
  return p_value;
end $function$
;
CREATE OR REPLACE FUNCTION public.ts_secrets_status()
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
begin
  if not ts_is_admin() then
    raise exception 'Solo el administrador ve el estado de las credenciales' using errcode = '42501';
  end if;
  return coalesce((
    select jsonb_object_agg(key, jsonb_build_object('configured', true, 'updated_at', updated_at))
    from ts_secrets
  ), '{}'::jsonb);
end $function$
;
CREATE OR REPLACE FUNCTION public.ts_self_change_password(p_password text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
begin
  if auth.uid() is null then raise exception 'Sesion requerida' using errcode='28000'; end if;
  if length(coalesce(p_password,'')) < 8 then
    raise exception 'La contrasena debe tener al menos 8 caracteres';
  end if;
  update auth.users set encrypted_password = extensions.crypt(p_password, extensions.gen_salt('bf')), updated_at = now()
   where id = auth.uid();
  update ts_profiles set must_change_password = false, password_changed_at = now() where id = auth.uid();
  return jsonb_build_object('ok', true);
end $function$
;
CREATE OR REPLACE FUNCTION public.ts_send_day_confirmations(p_date date DEFAULT NULL::date, p_bloque text DEFAULT NULL::text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
declare
  v_local timestamp := now() at time zone 'America/El_Salvador';
  v_dia date := coalesce(p_date, v_local::date);
  v_hoy date := v_local::date;
  v_bloque text := nullif(lower(trim(coalesce(p_bloque,''))), '');
  v_minutos int := 30;
  v_codigos text[] := '{}';
  v_r record;
begin
  if auth.uid() is not null and not ts_is_staff() then
    raise exception 'Solo el personal puede disparar los avisos' using errcode = '42501';
  end if;
  if v_bloque is not null and v_bloque not in ('manana','tarde') then
    raise exception 'La franja debe ser manana o tarde';
  end if;
  if v_dia < v_hoy then raise exception 'Ese día ya pasó'; end if;

  for v_r in
    select o.id, o.code, o.user_id, s.start_time, s.slot_date, p.name as punto,
           ts_slot_block(s.start_time) as bloque
    from ts_orders o
    join ts_delivery_slots s on s.id = o.slot_id
    join ts_pickup_points p on p.id = o.pickup_point_id
    where s.slot_date = v_dia
      and o.status not in ('cancelado','reembolsado','entregado','pendiente_pago')
      and o.user_id is not null
      and (v_bloque is null or ts_slot_block(s.start_time) = v_bloque)
      and (v_dia > v_hoy or s.start_time > v_local::time)
  loop
    insert into ts_messages (user_id, order_id, kind, title, body, action, action_due_at,
                             channel, dedupe_key)
    values (
      v_r.user_id, v_r.id, 'confirmar_entrega',
      '¿Venís hoy por tu pedido?',
      'Tu pedido ' || v_r.code || ' te espera hoy a las ' || to_char(v_r.start_time,'HH24:MI') ||
        ' en ' || v_r.punto || '. Confirmá que vas a llegar. Si no respondés en ' || v_minutos ||
        ' minutos, el transportista te va a llamar.',
      'confirmar_entrega',
      now() + (v_minutos || ' minutes')::interval,
      'web',
      'conf-' || v_r.id || '-' || v_dia
    )
    on conflict (dedupe_key) do nothing;

    if found then v_codigos := array_append(v_codigos, v_r.code); end if;
  end loop;

  return jsonb_build_object('dia', v_dia, 'bloque', coalesce(v_bloque,'todas'),
                            'avisos_creados', coalesce(array_length(v_codigos,1),0),
                            'pedidos', to_jsonb(v_codigos));
end $function$
;
CREATE OR REPLACE FUNCTION public.ts_send_document_whatsapp(p_order_id uuid, p_kind text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
declare v_o ts_orders; v_p ts_profiles; v_d ts_documents; v_uid uuid := auth.uid(); v_tel text;
begin
  if v_uid is null then raise exception 'Inicia sesión primero' using errcode='28000'; end if;
  if p_kind not in ('ticket','ccf') then raise exception 'Tipo inválido'; end if;

  select * into v_o from ts_orders where id = p_order_id;
  if not found then raise exception 'Pedido no encontrado'; end if;
  if not ts_is_staff() and v_o.user_id is distinct from v_uid then
    raise exception 'Ese pedido no es tuyo' using errcode='42501';
  end if;

  select * into v_d from ts_documents where order_id = p_order_id and kind = p_kind;
  if not found then raise exception 'El documento todavía no se ha emitido'; end if;

  select * into v_p from ts_profiles where id = v_o.user_id;
  v_tel := coalesce(v_p.phone, v_o.customer_phone);

  insert into ts_notifications (order_id, user_id, channel, kind, to_phone, body, status)
  values (p_order_id, v_o.user_id, 'whatsapp', p_kind, v_tel,
    format('Documento %s del pedido %s por $%s', v_d.folio, v_o.code,
           to_char(v_o.total, 'FM999,999.00')),
    'simulado');

  return jsonb_build_object('ok', true, 'simulado', true, 'folio', v_d.folio,
    'telefono', v_tel, 'mensaje', 'Envío simulado: no se despachó ningún mensaje real');
end $function$
;
CREATE OR REPLACE FUNCTION public.ts_set_order_status(p_order_id uuid, p_status ts_order_status, p_note text DEFAULT NULL::text)
 RETURNS ts_orders
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
declare
  v_order ts_orders;
  v_allowed ts_order_status[];
  v_item record;
  v_uid uuid := auth.uid();
  v_from ts_order_status;
begin
  if not ts_is_staff() then
    raise exception 'Solo el personal puede cambiar el estado' using errcode = '42501';
  end if;

  select * into v_order from ts_orders where id = p_order_id for update;
  if not found then raise exception 'Pedido no encontrado'; end if;
  if v_order.status = p_status then return v_order; end if;
  v_from := v_order.status;

  v_allowed := case v_order.status
    when 'pendiente_pago' then array['pagado','cancelado']::ts_order_status[]
    when 'pagado'         then array['en_preparacion','cancelado','reembolsado']::ts_order_status[]
    when 'en_preparacion' then array['listo','cancelado']::ts_order_status[]
    when 'listo'          then array['en_ruta','entregado','cancelado']::ts_order_status[]
    when 'en_ruta'        then array['entregado','cancelado']::ts_order_status[]
    when 'entregado'      then array['reembolsado']::ts_order_status[]
    else array[]::ts_order_status[]
  end;

  if not (p_status = any(v_allowed)) then
    raise exception 'Transicion no permitida: % -> %', v_order.status, p_status;
  end if;

  -- cerrar una entrega exige acta firmada, SALVO la venta de mostrador del POS
  if p_status = 'entregado' and coalesce(v_order.channel, 'online') <> 'pos' then
    raise exception 'Ese pedido se cierra con el acta firmada por el cliente. Usá el botón "Entregar con firma".';
  end if;

  if p_status in ('cancelado','reembolsado')
     and v_order.status in ('pagado','en_preparacion','listo','en_ruta','entregado') then
    for v_item in select * from ts_order_items where order_id = v_order.id loop
      update ts_products set stock = stock + v_item.qty where id = v_item.product_id;
      insert into ts_inventory_movements (product_id, delta, reason, order_id, note, user_id)
      values (v_item.product_id, v_item.qty, 'cancelacion', v_order.id,
              'Reingreso por ' || p_status || ' de ' || v_order.code, v_uid);
    end loop;
  end if;

  update ts_orders set
    status = p_status,
    preparing_at = case when p_status = 'en_preparacion' then now() else preparing_at end,
    ready_at     = case when p_status = 'listo' then now() else ready_at end,
    delivered_at = case when p_status = 'entregado' then now() else delivered_at end,
    cancelled_at = case when p_status in ('cancelado','reembolsado') then now() else cancelled_at end
  where id = v_order.id returning * into v_order;

  insert into ts_order_events (order_id, from_status, to_status, note, user_id)
  values (v_order.id, v_from, p_status, p_note, v_uid);

  return v_order;
end $function$
;
CREATE OR REPLACE FUNCTION public.ts_set_package_items(p_package_id uuid, p_item_ids uuid[])
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
declare v_order uuid;
begin
  if not ts_is_staff() then raise exception 'Solo el personal arma los bultos' using errcode='42501'; end if;
  select order_id into v_order from ts_packages where id = p_package_id;
  if v_order is null then raise exception 'Bulto no encontrado'; end if;

  delete from ts_package_items where package_id = p_package_id;
  if p_item_ids is not null then
    insert into ts_package_items (package_id, order_item_id)
    select p_package_id, i.id from ts_order_items i
     where i.id = any(p_item_ids) and i.order_id = v_order;
  end if;

  return jsonb_build_object('ok', true,
    'items', (select count(*) from ts_package_items where package_id = p_package_id));
end $function$
;
CREATE OR REPLACE FUNCTION public.ts_set_packages(p_order_id uuid, p_count integer)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
declare v_base text; v_i int; v_act int; v_pk ts_packages; v_out jsonb;
begin
  if auth.uid() is null then raise exception 'Inicia sesión' using errcode='28000'; end if;
  if not ts_is_staff() then raise exception 'Solo el personal define los bultos' using errcode='42501'; end if;
  if p_count < 1 or p_count > 20 then raise exception 'Entre 1 y 20 bultos'; end if;

  -- base: el primero que exista, o uno nuevo
  select coalesce(base_code, qr_code) into v_base from ts_packages where order_id = p_order_id order by seq limit 1;
  if v_base is null then
    v_base := 'PKG-' || upper(substr(replace(gen_random_uuid()::text,'-',''),1,6));
  end if;

  select count(*) into v_act from ts_packages where order_id = p_order_id;

  -- crear los que faltan
  for v_i in 1..p_count loop
    if not exists (select 1 from ts_packages where order_id = p_order_id and seq = v_i) then
      insert into ts_packages (order_id, qr_code, base_code, seq, total, label)
      values (p_order_id, v_base || '-' || v_i, v_base, v_i, p_count, 'Bulto ' || v_i || ' de ' || p_count);
    end if;
  end loop;

  -- borrar los sobrantes que no tengan escaneo
  delete from ts_packages pk
   where pk.order_id = p_order_id and pk.seq > p_count
     and not exists (select 1 from ts_delivery_scans s where s.package_id = pk.id);

  update ts_packages set total = p_count, label = 'Bulto ' || seq || ' de ' || p_count
   where order_id = p_order_id and seq <= p_count;

  select jsonb_agg(jsonb_build_object('id', pk.id, 'seq', pk.seq, 'qr_code', pk.qr_code, 'label', pk.label)
                   order by pk.seq)
    into v_out from ts_packages pk where pk.order_id = p_order_id;
  return v_out;
end $function$
;
CREATE OR REPLACE FUNCTION public.ts_set_replacement_reason(p_id uuid, p_reason text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
declare r ts_replacements;
begin
  if not ts_is_staff() then raise exception 'Solo el personal' using errcode='42501'; end if;
  if p_reason not in ('contingencia','noshow','cliente') then raise exception 'Motivo no válido'; end if;
  select * into r from ts_replacements where id = p_id for update;
  if not found then raise exception 'No encontrado'; end if;
  update ts_replacements set reason = p_reason, updated_at = now() where id = p_id;
  return jsonb_build_object('ok', true, 'reason', p_reason);
end $function$
;
CREATE OR REPLACE FUNCTION public.ts_set_self_courier(p_uid uuid DEFAULT NULL::uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
begin
  if not ts_is_admin() then
    raise exception 'Solo el administrador configura el repartidor' using errcode = '42501';
  end if;
  perform ts_save_setting('delivery', coalesce(ts_setting('delivery'), '{}'::jsonb) || jsonb_build_object('self_courier', p_uid));
  return jsonb_build_object('self_courier', p_uid);
end $function$
;
CREATE OR REPLACE FUNCTION public.ts_setting(p_key text)
 RETURNS jsonb
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
  select coalesce((select value from ts_settings where key = p_key), '{}'::jsonb);
$function$
;
CREATE OR REPLACE FUNCTION public.ts_ship_apply_event(p_guia text, p_codigo text, p_estatus text DEFAULT NULL::text, p_fecha timestamp with time zone DEFAULT NULL::timestamp with time zone, p_observaciones text DEFAULT NULL::text, p_lat numeric DEFAULT NULL::numeric, p_lon numeric DEFAULT NULL::numeric, p_pod jsonb DEFAULT NULL::jsonb, p_source text DEFAULT 'webhook'::text)
 RETURNS text
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
declare
  v_ship ts_shipments;
  v_order ts_orders;
  v_nuevo text;
  v_filas int;
begin
  if current_setting('role', true) is distinct from 'service_role' and not ts_is_staff() then
    raise exception 'No autorizado' using errcode = '42501';
  end if;

  select * into v_ship from ts_shipments where guia = p_guia for update;
  if not found then
    -- Una guía desconocida no se procesa nunca: evita que un token filtrado
    -- marque pedidos arbitrarios como entregados.
    return 'ignorado: guía desconocida';
  end if;

  -- Idempotencia cuando el evento no trae fecha (el webhook sí la trae; la
  -- sincronización también). Sin esto, un reintento sin fecha se duplicaría
  -- porque now() cambia en cada llamada.
  if p_fecha is null and exists (
    select 1 from ts_shipment_events
     where shipment_id = v_ship.id
       and codigo = p_codigo
       and estatus is not distinct from p_estatus
  ) then
    return 'duplicado';
  end if;

  insert into ts_shipment_events (shipment_id, codigo, estatus, fecha, observaciones, lat, lon, pod, source)
  values (v_ship.id, p_codigo, p_estatus, coalesce(p_fecha, now()), p_observaciones, p_lat, p_lon, p_pod, p_source)
  on conflict do nothing;
  get diagnostics v_filas = row_count;
  if v_filas = 0 then
    return 'duplicado';
  end if;

  select * into v_order from ts_orders where id = v_ship.order_id for update;

  -- El estado de la guía no retrocede: si ya se entregó, un evento posterior
  -- (una incidencia, un reintento) se registra en el historial pero no borra
  -- la entrega.
  if v_ship.status_code is distinct from '15' or p_codigo = '15' then
    update ts_shipments
       set status_code = coalesce(p_codigo, status_code),
           status_label = coalesce(p_estatus, status_label),
           reason_code = case when p_codigo = '16' then split_part(coalesce(p_observaciones,''), ' ', 1) else reason_code end,
           pod = coalesce(p_pod, pod),
           last_event_at = coalesce(p_fecha, now()),
           delivered_at = case when p_codigo = '15' then coalesce(p_fecha, now()) else delivered_at end
     where id = v_ship.id;
  else
    update ts_shipments set last_event_at = coalesce(p_fecha, now()) where id = v_ship.id;
  end if;

  v_nuevo := case p_codigo
    when '10' then 'listo'
    when '11' then 'en_ruta'
    when '14' then 'en_ruta'
    when '15' then 'entregado'
    when '16' then null      -- incidencia: no cambia el estado del pedido
    else null
  end;

  if p_codigo = '15' then
    -- Cobro contra entrega: el dinero se recibe en la puerta, ahí se confirma.
    -- Cualquier fallo se anota y NO se propaga: si devolviéramos error, C807
    -- reintentaría el mismo evento indefinidamente.
    if coalesce(v_ship.cod_amount, 0) > 0 then
      begin
        if v_order.status = 'pendiente_pago' then
          perform ts_confirm_payment(v_order.id, 'contra_entrega', p_guia);
        else
          insert into ts_payments (order_id, provider, status, amount, reference, raw)
          values (v_order.id, 'contra_entrega', 'aprobado', v_ship.cod_amount, p_guia,
                  jsonb_build_object('guia', p_guia, 'cobrado_en_entrega', true));
          update ts_orders set paid_at = coalesce(paid_at, now()) where id = v_order.id;
        end if;
      exception when others then
        insert into ts_order_events (order_id, from_status, to_status, note)
        values (v_order.id, v_order.status, v_order.status,
                'Cobro contra entrega con problema: ' || sqlerrm);
      end;
      select * into v_order from ts_orders where id = v_ship.order_id;
    end if;
    update ts_orders set status = 'entregado', delivered_at = coalesce(p_fecha, now())
      where id = v_order.id;
  elsif v_nuevo is not null and v_order.status not in ('entregado','cancelado','reembolsado','no_show') then
    update ts_orders set status = v_nuevo::ts_order_status where id = v_order.id;
  end if;

  if p_codigo = '16' then
    insert into ts_order_events (order_id, from_status, to_status, note)
    values (v_order.id, v_order.status, v_order.status,
            'Incidencia C807: ' || coalesce(p_estatus,'') || coalesce(' (' || p_observaciones || ')',''));
  else
    insert into ts_order_events (order_id, from_status, to_status, note)
    values (v_order.id, v_order.status, coalesce(v_nuevo::ts_order_status, v_order.status),
            'C807: ' || coalesce(p_estatus, p_codigo));
  end if;

  return 'ok';
end $function$
;
CREATE OR REPLACE FUNCTION public.ts_ship_for_order(p_order_id uuid)
 RETURNS jsonb
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
  select coalesce(jsonb_agg(jsonb_build_object(
    'id', s.id, 'guia', s.guia, 'solicitud', s.solicitud, 'tracking_url', s.tracking_url,
    'status_code', s.status_code, 'status_label', s.status_label, 'reason_code', s.reason_code,
    'servicio', s.servicio, 'tipo_entrega', s.tipo_entrega, 'peso', s.peso,
    'cod_amount', s.cod_amount, 'label_path', s.label_path, 'pod', s.pod,
    'eta_min', s.eta_min, 'eta_max', s.eta_max, 'created_at', s.created_at
  ) order by s.created_at desc), '[]'::jsonb)
  from ts_shipments s
  where s.order_id = p_order_id
    and (current_setting('role', true) = 'service_role'
         or ts_is_staff()
         or exists (select 1 from ts_orders o where o.id = s.order_id and o.user_id = auth.uid()))
$function$
;
CREATE OR REPLACE FUNCTION public.ts_ship_register(p_order_id uuid, p_guia text, p_solicitud text DEFAULT NULL::text, p_tracking_url text DEFAULT NULL::text, p_eta_min timestamp with time zone DEFAULT NULL::timestamp with time zone, p_eta_max timestamp with time zone DEFAULT NULL::timestamp with time zone, p_servicio text DEFAULT 'SER'::text, p_tipo_entrega text DEFAULT 'NRML'::text, p_peso numeric DEFAULT NULL::numeric, p_unidad text DEFAULT 'LB'::text, p_cod numeric DEFAULT 0, p_dept_id integer DEFAULT NULL::integer, p_muni_id integer DEFAULT NULL::integer, p_destinatario text DEFAULT NULL::text, p_direccion text DEFAULT NULL::text, p_telefono text DEFAULT NULL::text, p_label_path text DEFAULT NULL::text, p_raw jsonb DEFAULT '{}'::jsonb)
 RETURNS ts_shipments
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
declare
  v_order ts_orders;
  v_ship ts_shipments;
  v_uid uuid := auth.uid();
begin
  if current_setting('role', true) is distinct from 'service_role' and not ts_is_staff() then
    raise exception 'No autorizado para registrar guías' using errcode = '42501';
  end if;

  select * into v_order from ts_orders where id = p_order_id for update;
  if not found then
    raise exception 'Pedido no encontrado';
  end if;
  if v_order.fulfillment <> 'envio' then
    raise exception 'Un pedido de retiro en tienda no lleva guía';
  end if;
  if v_order.status in ('cancelado','reembolsado') then
    raise exception 'El pedido está % y no se puede enviar', v_order.status;
  end if;

  insert into ts_shipments (
    order_id, carrier, guia, solicitud, tracking_url, status_code, status_label,
    eta_min, eta_max, servicio, tipo_entrega, peso, unidad_medida, cod_amount,
    dept_id, muni_id, destinatario, direccion, telefono, label_path, raw,
    created_by, last_event_at
  ) values (
    p_order_id, 'c807', p_guia, p_solicitud, p_tracking_url, '10', 'Ingresado al sistema',
    p_eta_min, p_eta_max, p_servicio, p_tipo_entrega, p_peso, p_unidad, greatest(coalesce(p_cod,0),0),
    p_dept_id, p_muni_id, p_destinatario, p_direccion, p_telefono, p_label_path, coalesce(p_raw,'{}'::jsonb),
    v_uid, now()
  )
  on conflict (guia) where guia is not null do update
    set solicitud = excluded.solicitud,
        tracking_url = excluded.tracking_url,
        eta_min = excluded.eta_min,
        eta_max = excluded.eta_max,
        label_path = coalesce(excluded.label_path, ts_shipments.label_path),
        raw = excluded.raw
  returning * into v_ship;

  update ts_orders
     set delivery_method = 'c807',
         cod_amount = case when coalesce(p_cod,0) > 0 then p_cod else cod_amount end,
         status = case when status in ('pagado','en_preparacion') then 'listo' else status end,
         ready_at = coalesce(ready_at, now())
   where id = p_order_id;

  insert into ts_order_events (order_id, from_status, to_status, note, user_id)
  values (p_order_id, v_order.status, case when v_order.status in ('pagado','en_preparacion') then 'listo' else v_order.status end,
          'Guía C807 ' || p_guia || ' generada', v_uid);

  return v_ship;
end $function$
;
CREATE OR REPLACE FUNCTION public.ts_simular_reembolso(p_order_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
declare
  v_o ts_orders;
  v_ref text;
begin
  if not ts_is_staff() then
    raise exception 'Solo el personal procesa reembolsos' using errcode = '42501';
  end if;

  select * into v_o from ts_orders where id = p_order_id for update;
  if not found then raise exception 'Pedido no encontrado'; end if;
  if v_o.refund_status is distinct from 'pendiente' then
    raise exception 'Ese pedido no tiene un reembolso pendiente';
  end if;
  if coalesce(v_o.refund_amount, 0) <= 0 then
    raise exception 'Ese pedido no tiene monto a devolver';
  end if;

  v_ref := 'SIM-' || upper(substr(replace(gen_random_uuid()::text, '-', ''), 1, 10));

  update ts_orders set
    refund_status = 'simulado',
    refund_ref = v_ref,
    refund_at = now(),
    updated_at = now()
  where id = p_order_id
  returning * into v_o;

  insert into ts_order_events (order_id, from_status, to_status, note, user_id)
  values (p_order_id, v_o.status, v_o.status,
          'Reembolso SIMULADO de ' || ts_dinero(v_o.refund_amount) || ' · ref ' || v_ref ||
          ' (sin pasarela conectada)', auth.uid());

  if v_o.user_id is not null then
    insert into ts_messages (user_id, order_id, kind, title, body, channel, dedupe_key, read_at)
    values (
      v_o.user_id, v_o.id, 'reembolso', 'Te devolvimos el dinero',
      'Ya procesamos la devolución de ' || ts_dinero(v_o.refund_amount) || ' de tu pedido ' || v_o.code ||
      '. Referencia ' || v_ref || '. Puede tardar en reflejarse según tu banco.',
      'web', 'refund-' || v_o.id, now()
    )
    on conflict (dedupe_key) do nothing;
  end if;

  return jsonb_build_object('ok', true, 'referencia', v_ref,
                            'devuelto', v_o.refund_amount, 'estado', v_o.refund_status);
end $function$
;
CREATE OR REPLACE FUNCTION public.ts_slot_block(p_time time without time zone)
 RETURNS text
 LANGUAGE sql
 IMMUTABLE
AS $function$
  select case when p_time < time '12:00' then 'manana' else 'tarde' end;
$function$
;
CREATE OR REPLACE FUNCTION public.ts_slots_available(p_point uuid DEFAULT NULL::uuid, p_days integer DEFAULT 21, p_include_today boolean DEFAULT false)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
declare
  v_hoy date := (now() at time zone 'America/El_Salvador')::date;
  v_ahora time := (now() at time zone 'America/El_Salvador')::time;
  v_desde date;
begin
  perform ts_generate_slots(greatest(coalesce(p_days,21), 30));

  if p_include_today then v_desde := v_hoy - 1; else v_desde := null; end if;

  return coalesce((
    select jsonb_agg(jsonb_build_object(
      'id', s.id, 'date', s.slot_date,
      'start', to_char(s.start_time,'HH24:MI'),
      'end', to_char(s.end_time,'HH24:MI'),
      'left', s.capacity - s.booked,
      'point_id', s.point_id, 'point_name', p.name,
      'block', ts_slot_block(s.start_time),
      'locked', f.point_id is not null,
      'locked_point', f.point_id) order by s.slot_date, s.start_time)
    from ts_delivery_slots s
    join ts_pickup_points p on p.id = s.point_id
    left join ts_journey_locks() f
      on f.slot_date = s.slot_date and f.bloque = ts_slot_block(s.start_time)
    where s.booked < s.capacity and p.active
      and (p_point is null or s.point_id = p_point)
      and (f.point_id is null or s.point_id = f.point_id)
      and s.slot_date in (select ts_next_delivery_days(2, v_desde))
      and not (s.slot_date = v_hoy and s.start_time <= v_ahora)
  ), '[]'::jsonb);
end $function$
;
CREATE OR REPLACE FUNCTION public.ts_tax_cfg()
 RETURNS jsonb
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
  select coalesce((select value from ts_settings where key = 'taxes'),
                  '{"iva":13,"retention_services":10,"apply_retention":true}'::jsonb);
$function$
;
CREATE OR REPLACE FUNCTION public.ts_touch_updated_at()
 RETURNS trigger
 LANGUAGE plpgsql
AS $function$
begin
  new.updated_at := now();
  return new;
end $function$
;
CREATE OR REPLACE FUNCTION public.ts_track_public(p_code text, p_phone text)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
declare
  v_order ts_orders;
  v_ship ts_shipments;
  v_eventos jsonb;
  v_falta int;
begin
  if coalesce(btrim(p_code), '') = '' or coalesce(btrim(p_phone), '') = '' then
    return jsonb_build_object('error', 'Faltan el código y el teléfono');
  end if;

  select * into v_order from ts_orders where upper(code) = upper(btrim(p_code));
  if not found then
    return jsonb_build_object('error', 'No encontramos un pedido con ese código');
  end if;

  -- Solo se comparan dígitos, tomando los últimos 8: tolera espacios, guiones
  -- y el prefijo del país.
  if right(regexp_replace(coalesce(v_order.customer_phone, ''), '\D', '', 'g'), 8)
     <> right(regexp_replace(p_phone, '\D', '', 'g'), 8)
  then
    return jsonb_build_object('error', 'El teléfono no coincide con el pedido');
  end if;

  select * into v_ship from ts_shipments
   where order_id = v_order.id and guia is not null
   order by created_at desc limit 1;

  if v_ship.id is not null then
    select coalesce(
             jsonb_agg(jsonb_build_object(
               'codigo', e.codigo, 'estatus', e.estatus,
               'fecha', e.fecha, 'observaciones', e.observaciones
             ) order by e.fecha), '[]'::jsonb)
      into v_eventos
      from ts_shipment_events e where e.shipment_id = v_ship.id;
  else
    v_eventos := '[]'::jsonb;
  end if;

  select count(*) into v_falta from ts_order_items where order_id = v_order.id;

  return jsonb_build_object(
    'code', v_order.code,
    'status', v_order.status,
    'fulfillment', v_order.fulfillment,
    'delivery_method', v_order.delivery_method,
    'created_at', v_order.created_at,
    'ready_at', v_order.ready_at,
    'delivered_at', v_order.delivered_at,
    'items_count', v_falta,
    'guia', v_ship.guia,
    'carrier', case when v_ship.guia is not null then 'C807' else null end,
    'status_label', v_ship.status_label,
    'tracking_url', v_ship.tracking_url,
    'eta_min', v_ship.eta_min,
    'eta_max', v_ship.eta_max,
    'events', v_eventos
  );
end $function$
;
CREATE OR REPLACE FUNCTION public.ts_trigger_ensure_package()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
begin
  if new.status in ('en_preparacion','listo','en_ruta','entregado') then
    perform ts_ensure_package(new.id);
  end if;
  return new;
end $function$
;
CREATE OR REPLACE FUNCTION public.ts_trigger_referral_reward()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
declare v_ref ts_referrals; v_code text; v_promo uuid;
begin
  if new.status <> 'entregado' then return new; end if;
  if old.status = 'entregado' then return new; end if;
  if new.user_id is null then return new; end if;

  select * into v_ref from ts_referrals
   where referred_id = new.user_id and status = 'pendiente' limit 1;
  if not found then return new; end if;

  v_code := 'REFERIDO-' || upper(substr(replace(gen_random_uuid()::text,'-',''),1,5));

  insert into ts_promos (code, name, kind, discount_type, discount_value, scope, active,
                         owner_id, starts_at, ends_at, max_uses, max_uses_per_user, new_customers_only)
  values (v_code, 'Cupón por referido', 'cupon', 'percent', 10, 'all', true,
          v_ref.referrer_id, now(), now() + interval '90 days', 1, 1, false)
  returning id into v_promo;

  update ts_referrals
     set status = 'completado', completed_at = now(),
         first_order_id = new.id, reward_promo_id = v_promo
   where id = v_ref.id;

  return new;
end $function$
;
CREATE OR REPLACE FUNCTION public.ts_update_my_fiscal(p_billing_name text DEFAULT NULL::text, p_nit text DEFAULT NULL::text, p_nrc text DEFAULT NULL::text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
declare
  v_uid uuid := auth.uid();
  v_name text := nullif(trim(coalesce(p_billing_name,'')),'');
  v_nit  text := nullif(regexp_replace(coalesce(p_nit,''), '[^0-9]', '', 'g'),'');
  v_nrc  text := nullif(regexp_replace(coalesce(p_nrc,''), '[^0-9]', '', 'g'),'');
  v_nit_fmt text;
  v_nrc_fmt text;
begin
  if v_uid is null then raise exception 'Inicia sesión primero' using errcode = '28000'; end if;

  if v_name is not null and length(v_name) > 120 then
    raise exception 'El nombre fiscal es demasiado largo';
  end if;

  if v_nit is not null then
    if length(v_nit) <> 14 then
      raise exception 'El NIT debe tener 14 dígitos: 0614-000000-000-0';
    end if;
    v_nit_fmt := substr(v_nit,1,4) || '-' || substr(v_nit,5,6) || '-' || substr(v_nit,11,3) || '-' || substr(v_nit,14,1);
  end if;

  if v_nrc is not null then
    if length(v_nrc) <> 7 then
      raise exception 'El NRC debe tener 7 dígitos: 000000-0';
    end if;
    v_nrc_fmt := substr(v_nrc,1,6) || '-' || substr(v_nrc,7,1);
  end if;

  update ts_profiles set
    billing_name = v_name,
    nit = v_nit_fmt,
    nrc = v_nrc_fmt
  where id = v_uid;

  return jsonb_build_object('ok', true, 'billing_name', v_name, 'nit', v_nit_fmt, 'nrc', v_nrc_fmt);
end $function$
;
CREATE OR REPLACE FUNCTION public.ts_update_my_profile(p_full_name text DEFAULT NULL::text, p_dui text DEFAULT NULL::text, p_address text DEFAULT NULL::text, p_phone text DEFAULT NULL::text, p_address_parts jsonb DEFAULT NULL::jsonb)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
declare
  v_uid uuid := auth.uid();
  v_name text := nullif(trim(coalesce(p_full_name,'')), '');
  v_dui text := nullif(trim(coalesce(p_dui,'')), '');
  v_addr text := nullif(trim(coalesce(p_address,'')), '');
  v_phone text := regexp_replace(coalesce(p_phone,''), '[^0-9]', '', 'g');
  v_old text; v_changed bool := false;
begin
  if v_uid is null then raise exception 'Inicia sesión primero' using errcode = '28000'; end if;
  if v_name is null then raise exception 'El nombre no puede quedar vacío'; end if;
  if length(v_name) > 120 then raise exception 'El nombre es demasiado largo'; end if;
  if v_dui is not null and v_dui !~ '^[0-9]{8}-?[0-9]$' then
    raise exception 'El DUI debe tener el formato 00000000-0';
  end if;
  if v_addr is not null and length(v_addr) > 300 then raise exception 'La dirección es demasiado larga'; end if;
  if length(v_phone) = 11 and left(v_phone,3) = '503' then v_phone := substr(v_phone, 4); end if;
  if v_phone <> '' and length(v_phone) <> 8 then raise exception 'El teléfono debe tener 8 dígitos'; end if;

  select phone into v_old from ts_profiles where id = v_uid;
  if v_phone <> '' and v_phone is distinct from v_old then v_changed := true; end if;

  perform set_config('ts.skip_phone_guard', '1', true);
  update ts_profiles set
    full_name = v_name,
    dui = v_dui,
    address = v_addr,
    address_parts = coalesce(p_address_parts, address_parts),
    phone = case when v_changed then v_phone else phone end,
    phone_verified = case when v_changed then false else phone_verified end
  where id = v_uid;
  perform set_config('ts.skip_phone_guard', '0', true);

  return jsonb_build_object('ok', true, 'full_name', v_name, 'dui', v_dui, 'address', v_addr,
    'phone_changed', v_changed, 'phone', case when v_changed then v_phone else v_old end);
end $function$
;
CREATE OR REPLACE FUNCTION public.ts_warranty_remaining(p_product_id uuid, p_at date DEFAULT CURRENT_DATE)
 RETURNS integer
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
  select greatest(0, ((w.warranty_from + (w.warranty_days || ' days')::interval)::date - p_at))::int
  from ts_products w
  where w.id = p_product_id and w.warranty_days is not null and w.warranty_from is not null;
$function$
;
grant execute on function public.shop_cambiar_estado_pedido(p_pedido_id uuid, p_estado text, p_estado_pago text) to authenticated;
grant execute on function public.shop_crear_pedido(p_items jsonb, p_nombre text, p_telefono text, p_email text, p_tipo_entrega text, p_direccion text, p_departamento text, p_municipio text, p_referencia text, p_cupon_codigo text, p_metodo_pago text, p_idempotency_key text) to authenticated;
grant execute on function public.shop_es_admin() to authenticated;
grant execute on function public.shop_generar_numero_pedido() to authenticated;
grant execute on function public.shop_marcar_vendido(p_producto_id uuid, p_vendido boolean) to authenticated;
grant execute on function public.shop_proteger_montos_pedido() to authenticated;
grant execute on function public.shop_touch_updated() to authenticated;
grant execute on function public.ts_adjust_stock(p_product_id uuid, p_delta integer, p_note text) to authenticated;
grant execute on function public.ts_admin_alert_done(p_id uuid) to authenticated;
grant execute on function public.ts_admin_alerts_list(p_limit integer) to authenticated;
grant execute on function public.ts_admin_audit_list(p_limit integer) to authenticated;
grant execute on function public.ts_admin_create_user(p_email text, p_password text, p_full_name text, p_role ts_staff_role, p_phone text) to authenticated;
grant execute on function public.ts_admin_delete_account(p_user_id uuid, p_confirmacion text, p_reason text) to authenticated;
grant execute on function public.ts_admin_delete_promo(p_promo_id uuid, p_confirmacion text, p_reason text) to authenticated;
grant execute on function public.ts_admin_incidents(p_scope text) to authenticated;
grant execute on function public.ts_admin_list_users() to authenticated;
grant execute on function public.ts_admin_messages(p_limit integer, p_solo_pendientes boolean) to authenticated;
grant execute on function public.ts_admin_reagendas(p_scope text) to authenticated;
grant execute on function public.ts_admin_refund_queue() to authenticated;
grant execute on function public.ts_admin_replacement_status(p_id uuid, p_status text, p_reason text) to authenticated;
grant execute on function public.ts_admin_replacements(p_scope text) to authenticated;
grant execute on function public.ts_admin_reset_password(p_user_id uuid, p_reason text, p_password text) to authenticated;
grant execute on function public.ts_admin_set_scan_delivery(p_user_id uuid, p_enabled boolean) to authenticated;
grant execute on function public.ts_admin_set_user_active(p_user_id uuid, p_active boolean) to authenticated;
grant execute on function public.ts_admin_set_user_role(p_user_id uuid, p_role ts_staff_role) to authenticated;
grant execute on function public.ts_admin_update_user(p_user_id uuid, p_full_name text, p_phone text, p_reason text) to authenticated;
grant execute on function public.ts_admin_wipe_orders(p_confirmacion text, p_reason text) to authenticated;
grant execute on function public.ts_admin_wipe_quotes(p_confirmacion text, p_reason text) to authenticated;
grant execute on function public.ts_apply_self_courier(p_order uuid) to authenticated;
grant execute on function public.ts_assert_slot_free(p_slot uuid, p_exclude_order uuid) to authenticated;
grant execute on function public.ts_assign_courier(p_order_id uuid, p_courier_id uuid) to authenticated;
grant execute on function public.ts_backup_finish(p_id bigint, p_ok boolean, p_tables integer, p_rows integer, p_bytes bigint, p_file text, p_file_id text, p_link text, p_error text) to authenticated;
grant execute on function public.ts_backup_start(p_trigger text) to authenticated;
grant execute on function public.ts_book_slot(p_order_id uuid, p_slot_id uuid, p_point_id uuid, p_token uuid) to authenticated;
grant execute on function public.ts_calendar(p_from date, p_to date) to authenticated;
grant execute on function public.ts_calendar_slots(p_from date, p_to date) to authenticated;
grant execute on function public.ts_cancel_no_show(p_order_id uuid) to authenticated;
grant execute on function public.ts_cancel_replacement(p_id uuid, p_reason text) to authenticated;
grant execute on function public.ts_case_close(p_case_id uuid, p_code text, p_notes text, p_satisfaction smallint) to authenticated;
grant execute on function public.ts_case_list(p_status text, p_limit integer) to authenticated;
grant execute on function public.ts_case_open(p jsonb) to authenticated;
grant execute on function public.ts_case_reply(p_case_id uuid, p_body text, p_direction text) to authenticated;
grant execute on function public.ts_case_set_status(p_case_id uuid, p_status text, p_note text) to authenticated;
grant execute on function public.ts_cash_close(p_counted numeric, p_breakdown jsonb, p_notes text) to authenticated;
grant execute on function public.ts_cash_current() to authenticated;
grant execute on function public.ts_cash_detail(p_id uuid) to authenticated;
grant execute on function public.ts_cash_list(p_limit integer) to authenticated;
grant execute on function public.ts_cash_movement(p_kind text, p_amount numeric, p_reason text) to authenticated;
grant execute on function public.ts_cash_open(p_opening numeric, p_notes text) to authenticated;
grant execute on function public.ts_cash_summary(p_session uuid) to authenticated;
grant execute on function public.ts_chat_area_for_role(p_role text) to authenticated;
grant execute on function public.ts_chat_bootstrap() to authenticated;
grant execute on function public.ts_chat_contactos() to authenticated;
grant execute on function public.ts_chat_folder_conv(p_name text) to authenticated;
grant execute on function public.ts_chat_list() to authenticated;
grant execute on function public.ts_chat_messages(p_conv uuid, p_before timestamp with time zone, p_limit integer) to authenticated;
grant execute on function public.ts_chat_open_direct(p_user uuid) to authenticated;
grant execute on function public.ts_chat_open_order(p_order uuid) to authenticated;
grant execute on function public.ts_chat_read(p_conv uuid) to authenticated;
grant execute on function public.ts_chat_send(p_conv uuid, p_body text, p_kind text, p_path text, p_reply uuid) to authenticated;
grant execute on function public.ts_confirm_by_phone(p_order_id uuid, p_note text) to authenticated;
grant execute on function public.ts_confirm_payment(p_order_id uuid, p_provider text, p_reference text) to authenticated;
grant execute on function public.ts_confirm_phone_code(p_code text) to authenticated;
grant execute on function public.ts_courier_can_scan() to authenticated;
grant execute on function public.ts_courier_deliver(p_order_id uuid) to authenticated;
grant execute on function public.ts_courier_incident_offer(p_id uuid) to authenticated;
grant execute on function public.ts_courier_open_incidents() to authenticated;
grant execute on function public.ts_courier_order_detail(p_order_id uuid) to authenticated;
grant execute on function public.ts_courier_orders(p_scope text) to authenticated;
grant execute on function public.ts_courier_repl_scan(p_id uuid, p_code text) to authenticated;
grant execute on function public.ts_courier_replacements() to authenticated;
grant execute on function public.ts_courier_scan(p_order_id uuid, p_code text) to authenticated;
grant execute on function public.ts_courier_set_status(p_order_id uuid, p_status ts_order_status) to authenticated;
grant execute on function public.ts_custody_reserve() to authenticated;
grant execute on function public.ts_customer_detail(p_user_id uuid) to authenticated;
grant execute on function public.ts_customer_extra(p_user_id uuid) to authenticated;
grant execute on function public.ts_customer_update(p_user_id uuid, p_full_name text, p_phone text, p_dui text, p_nit text, p_nrc text, p_address text) to authenticated;
grant execute on function public.ts_customers_list() to authenticated;
grant execute on function public.ts_day_check(p_date date) to authenticated;
grant execute on function public.ts_delete_my_account(p_confirmacion text, p_reason text) to authenticated;
grant execute on function public.ts_delete_secret(p_key text) to authenticated;
grant execute on function public.ts_delivery_plan(p_date date) to authenticated;
grant execute on function public.ts_dinero(p numeric) to authenticated;
grant execute on function public.ts_disculpa_coupon(p_user uuid, p_order uuid, p_amount numeric, p_pct numeric) to authenticated;
grant execute on function public.ts_dte_demo_mark(p_doc uuid, p_sello text, p_codigo text) to authenticated;
grant execute on function public.ts_ensure_package(p_order_id uuid) to authenticated;
grant execute on function public.ts_expire_confirmations() to authenticated;
grant execute on function public.ts_expire_incidents() to authenticated;
grant execute on function public.ts_expire_no_show_windows() to authenticated;
grant execute on function public.ts_expire_reagendas() to authenticated;
grant execute on function public.ts_fecha_hablada(p date) to authenticated;
grant execute on function public.ts_generate_slots(p_days integer) to authenticated;
grant execute on function public.ts_grant_welcome_coupon(p_user uuid) to authenticated;
grant execute on function public.ts_guard_phone_change() to authenticated;
grant execute on function public.ts_handle_new_user() to authenticated;
grant execute on function public.ts_hora_hablada(p time without time zone) to authenticated;
grant execute on function public.ts_incident_after_sustituir() to authenticated;
grant execute on function public.ts_incident_anular(p_id uuid, p_reason text) to authenticated;
grant execute on function public.ts_incident_approve(p_id uuid, p_ok boolean, p_reason text, p_severity ts_incident_severity) to authenticated;
grant execute on function public.ts_incident_authorize(p_id uuid) to authenticated;
grant execute on function public.ts_incident_bank(p_token uuid, p_bank text, p_type text, p_number text, p_holder text, p_dui text) to authenticated;
grant execute on function public.ts_incident_can_see(p_inc uuid) to authenticated;
grant execute on function public.ts_incident_cfg() to authenticated;
grant execute on function public.ts_incident_chat(p_id uuid, p_body text) to authenticated;
grant execute on function public.ts_incident_compensation(p_severity ts_incident_severity) to authenticated;
grant execute on function public.ts_incident_coupon(p_inc ts_incidents, p_pct numeric, p_tipo text) to authenticated;
grant execute on function public.ts_incident_create(p_item uuid, p_severity text, p_description text, p_photo_path text) to authenticated;
grant execute on function public.ts_incident_create_group(p_items uuid[], p_severity text, p_description text, p_photo_path text) to authenticated;
grant execute on function public.ts_incident_decide(p_id uuid, p_action text, p_pago text) to authenticated;
grant execute on function public.ts_incident_decide(p_token uuid, p_action text) to authenticated;
grant execute on function public.ts_incident_execute(p_id uuid, p_reserve boolean) to authenticated;
grant execute on function public.ts_incident_expire() to authenticated;
grant execute on function public.ts_incident_liquidation_pct(p_severity ts_incident_severity) to authenticated;
grant execute on function public.ts_incident_log_event() to authenticated;
grant execute on function public.ts_incident_offer(p_id uuid, p_options jsonb) to authenticated;
grant execute on function public.ts_incident_options(p_incident_id uuid) to authenticated;
grant execute on function public.ts_incident_public(p_token uuid) to authenticated;
grant execute on function public.ts_incident_report(p_item uuid, p_severity ts_incident_severity, p_description text, p_photo_path text, p_units integer) to authenticated;
grant execute on function public.ts_incident_resolve(p_id uuid) to authenticated;
grant execute on function public.ts_is_accountant() to authenticated;
grant execute on function public.ts_is_admin() to authenticated;
grant execute on function public.ts_is_cashier() to authenticated;
grant execute on function public.ts_is_courier() to authenticated;
grant execute on function public.ts_is_manager() to authenticated;
grant execute on function public.ts_is_marketing() to authenticated;
grant execute on function public.ts_is_member(p_conv uuid) to authenticated;
grant execute on function public.ts_is_staff() to authenticated;
grant execute on function public.ts_issue_replacement_qr(p_id uuid) to authenticated;
grant execute on function public.ts_journey_locks() to authenticated;
grant execute on function public.ts_journey_route(p_day date, p_block text) to authenticated;
grant execute on function public.ts_list_couriers() to authenticated;
grant execute on function public.ts_mark_cash_paid(p_id uuid) to authenticated;
grant execute on function public.ts_mark_no_show(p_order_id uuid) to authenticated;
grant execute on function public.ts_marketing_products(p_q text) to authenticated;
grant execute on function public.ts_message_mark_read(p_message_id uuid) to authenticated;
grant execute on function public.ts_message_respond(p_message_id uuid, p_action text) to authenticated;
grant execute on function public.ts_my_cancel_order(p_order_id uuid, p_reason text) to authenticated;
grant execute on function public.ts_my_coupons() to authenticated;
grant execute on function public.ts_my_incidents() to authenticated;
grant execute on function public.ts_my_messages() to authenticated;
grant execute on function public.ts_my_order_tracking(p_order_id uuid) to authenticated;
grant execute on function public.ts_my_referral() to authenticated;
grant execute on function public.ts_my_replacements() to authenticated;
grant execute on function public.ts_my_reschedule_order(p_order_id uuid, p_slot_id uuid, p_reason text) to authenticated;
grant execute on function public.ts_new_qr_code() to authenticated;
grant execute on function public.ts_next_delivery_day(p_date date) to authenticated;
grant execute on function public.ts_next_delivery_days(p_n integer, p_from date) to authenticated;
grant execute on function public.ts_no_show_fee(p_total numeric) to authenticated;
grant execute on function public.ts_notify(p_user_id uuid, p_order_id uuid, p_kind text, p_title text, p_body text, p_action text, p_dedupe text) to authenticated;
grant execute on function public.ts_order_by_token(p_token uuid) to authenticated;
grant execute on function public.ts_order_confirm_pickup(p_order_id uuid, p_token uuid, p_yes boolean) to authenticated;
grant execute on function public.ts_order_document(p_order_id uuid, p_kind text) to authenticated;
grant execute on function public.ts_order_label(p_order_id uuid) to authenticated;
grant execute on function public.ts_order_scan_state(p_order uuid, p_phase text) to authenticated;
grant execute on function public.ts_orders_block_delivery_incident() to authenticated;
grant execute on function public.ts_phone_verified(p_uid uuid) to authenticated;
grant execute on function public.ts_pickup_agenda(p_date date) to authenticated;
grant execute on function public.ts_place_order(p_items jsonb, p_fulfillment ts_fulfillment, p_customer jsonb, p_shipping jsonb, p_channel ts_channel, p_promo text, p_slot uuid, p_point uuid) to authenticated;
grant execute on function public.ts_pos_customer_find(p_q text) to authenticated;
grant execute on function public.ts_pos_customer_save(p jsonb) to authenticated;
grant execute on function public.ts_pos_doc_get(p_order_id uuid) to authenticated;
grant execute on function public.ts_pos_issue_doc(p_order_id uuid, p_doc_type text, p_receiver jsonb, p_payment jsonb, p_total_letters text) to authenticated;
grant execute on function public.ts_promo_auto_for(p_product_id uuid, p_total numeric) to authenticated;
grant execute on function public.ts_promo_check(p_code text, p_items jsonb) to authenticated;
grant execute on function public.ts_promo_covers(p_promo_id uuid, p_scope text, p_product_id uuid) to authenticated;
grant execute on function public.ts_promo_eval(p_code text, p_items jsonb, p_uid uuid) to authenticated;
grant execute on function public.ts_promo_options(p_items jsonb, p_uid uuid) to authenticated;
grant execute on function public.ts_promo_recount() to authenticated;
grant execute on function public.ts_promo_welcome_30d() to authenticated;
grant execute on function public.ts_puede_subir_entrega(p_ruta text) to authenticated;
grant execute on function public.ts_puede_ver_entrega(p_ruta text) to authenticated;
grant execute on function public.ts_purchase_cancel(p_purchase_id uuid) to authenticated;
grant execute on function public.ts_purchase_create(p_supplier_id uuid, p_items jsonb, p_notes text) to authenticated;
grant execute on function public.ts_purchase_receive(p_purchase_id uuid) to authenticated;
grant execute on function public.ts_push_borrar(p_endpoint text) to authenticated;
grant execute on function public.ts_push_notify() to authenticated;
grant execute on function public.ts_push_save(p_endpoint text, p_p256dh text, p_auth text, p_ua text) to authenticated;
grant execute on function public.ts_quote_convert(p_quote_id uuid) to authenticated;
grant execute on function public.ts_quote_save(p_quote_id uuid, p_customer jsonb, p_items jsonb, p_valid_days integer, p_notes text, p_discount numeric, p_status ts_quote_status) to authenticated;
grant execute on function public.ts_recalc_slots() to authenticated;
grant execute on function public.ts_redeem_referral(p_code text) to authenticated;
grant execute on function public.ts_release_slot_on_cancel() to authenticated;
grant execute on function public.ts_repl_deliver(p_id uuid, p_received_by text, p_doc text, p_signature text, p_photo text, p_notes text) to authenticated;
grant execute on function public.ts_replacement_label(p_id uuid) to authenticated;
grant execute on function public.ts_req_anular(p_id uuid, p_reason text) to authenticated;
grant execute on function public.ts_req_approve(p_id uuid, p_note text) to authenticated;
grant execute on function public.ts_req_can_see(p_req uuid) to authenticated;
grant execute on function public.ts_req_close(p_id uuid) to authenticated;
grant execute on function public.ts_req_invoice(p_id uuid, p_invoice text, p_subtotal numeric, p_tax numeric, p_retention numeric) to authenticated;
grant execute on function public.ts_req_issue_oc(p_id uuid) to authenticated;
grant execute on function public.ts_req_pay(p_id uuid, p_method text, p_ref text, p_from_cash boolean) to authenticated;
grant execute on function public.ts_req_receive(p_id uuid, p_note text) to authenticated;
grant execute on function public.ts_req_save(p_id uuid, p_kind text, p_title text, p_department uuid, p_supplier uuid, p_items jsonb, p_justification text, p_notes text, p_submit boolean) to authenticated;
grant execute on function public.ts_req_set_status(p_id uuid, p_status ts_req_status, p_note text) to authenticated;
grant execute on function public.ts_request_phone_code(p_phone text) to authenticated;
grant execute on function public.ts_reschedule_replacement(p_id uuid, p_slot_id uuid) to authenticated;
grant execute on function public.ts_rfq_create(p_req uuid, p_supplier uuid, p_to text, p_cc text, p_note text, p_days integer) to authenticated;
grant execute on function public.ts_route_rank(p_point uuid) to authenticated;
grant execute on function public.ts_sales_summary(p_days integer) to authenticated;
grant execute on function public.ts_save_secret(p_key text, p_value text) to authenticated;
grant execute on function public.ts_save_setting(p_key text, p_value jsonb) to authenticated;
grant execute on function public.ts_secrets_status() to authenticated;
grant execute on function public.ts_self_change_password(p_password text) to authenticated;
grant execute on function public.ts_send_day_confirmations(p_date date, p_bloque text) to authenticated;
grant execute on function public.ts_send_document_whatsapp(p_order_id uuid, p_kind text) to authenticated;
grant execute on function public.ts_set_order_status(p_order_id uuid, p_status ts_order_status, p_note text) to authenticated;
grant execute on function public.ts_set_package_items(p_package_id uuid, p_item_ids uuid[]) to authenticated;
grant execute on function public.ts_set_packages(p_order_id uuid, p_count integer) to authenticated;
grant execute on function public.ts_set_replacement_reason(p_id uuid, p_reason text) to authenticated;
grant execute on function public.ts_set_self_courier(p_uid uuid) to authenticated;
grant execute on function public.ts_setting(p_key text) to authenticated;
grant execute on function public.ts_ship_for_order(p_order_id uuid) to authenticated;
grant execute on function public.ts_simular_reembolso(p_order_id uuid) to authenticated;
grant execute on function public.ts_slot_block(p_time time without time zone) to authenticated;
grant execute on function public.ts_slots_available(p_point uuid, p_days integer, p_include_today boolean) to authenticated;
grant execute on function public.ts_tax_cfg() to authenticated;
grant execute on function public.ts_touch_updated_at() to authenticated;
grant execute on function public.ts_track_public(p_code text, p_phone text) to authenticated;
grant execute on function public.ts_trigger_ensure_package() to authenticated;
grant execute on function public.ts_trigger_referral_reward() to authenticated;
grant execute on function public.ts_update_my_fiscal(p_billing_name text, p_nit text, p_nrc text) to authenticated;
grant execute on function public.ts_update_my_profile(p_full_name text, p_dui text, p_address text, p_phone text, p_address_parts jsonb) to authenticated;
grant execute on function public.ts_warranty_remaining(p_product_id uuid, p_at date) to authenticated;
grant select, insert, update, delete on public.shop_categorias to authenticated;
grant select, insert, update, delete on public.shop_clientes to authenticated;
grant select, insert, update, delete on public.shop_cupones to authenticated;
grant select, insert, update, delete on public.shop_direcciones to authenticated;
grant select, insert, update, delete on public.shop_pedido_items to authenticated;
grant select, insert, update, delete on public.shop_pedidos to authenticated;
grant select, insert, update, delete on public.shop_productos to authenticated;
grant select, insert, update, delete on public.ts_addresses to authenticated;
grant select, insert, update, delete on public.ts_admin_alerts to authenticated;
grant select, insert, update, delete on public.ts_admin_audit to authenticated;
grant select, insert, update, delete on public.ts_backup_config to authenticated;
grant select, insert, update, delete on public.ts_backup_runs to authenticated;
grant select, insert, update, delete on public.ts_bank_accounts to authenticated;
grant select, insert, update, delete on public.ts_c807_agencies to authenticated;
grant select, insert, update, delete on public.ts_c807_departments to authenticated;
grant select, insert, update, delete on public.ts_c807_municipalities to authenticated;
grant select, insert, update, delete on public.ts_campaigns to authenticated;
grant select, insert, update, delete on public.ts_case_events to authenticated;
grant select, insert, update, delete on public.ts_case_messages to authenticated;
grant select, insert, update, delete on public.ts_cases to authenticated;
grant select, insert, update, delete on public.ts_cash_movements to authenticated;
grant select, insert, update, delete on public.ts_cash_sessions to authenticated;
grant select, insert, update, delete on public.ts_categories to authenticated;
grant select, insert, update, delete on public.ts_chat_messages to authenticated;
grant select, insert, update, delete on public.ts_content to authenticated;
grant select, insert, update, delete on public.ts_content_ideas to authenticated;
grant select, insert, update, delete on public.ts_content_metrics to authenticated;
grant select, insert, update, delete on public.ts_conversation_members to authenticated;
grant select, insert, update, delete on public.ts_conversations to authenticated;
grant select, insert, update, delete on public.ts_custody to authenticated;
grant select, insert, update, delete on public.ts_custody_lines to authenticated;
grant select, insert, update, delete on public.ts_customer_notes to authenticated;
grant select, insert, update, delete on public.ts_damaged_stock to authenticated;
grant select, insert, update, delete on public.ts_delivery_proofs to authenticated;
grant select, insert, update, delete on public.ts_delivery_scans to authenticated;
grant select, insert, update, delete on public.ts_delivery_slots to authenticated;
grant select, insert, update, delete on public.ts_departments to authenticated;
grant select, insert, update, delete on public.ts_doc_series to authenticated;
grant select, insert, update, delete on public.ts_documents to authenticated;
grant select, insert, update, delete on public.ts_dte_log to authenticated;
grant select, insert, update, delete on public.ts_fiscal_config to authenticated;
grant select, insert, update, delete on public.ts_help_articles to authenticated;
grant select, insert, update, delete on public.ts_incident_docs to authenticated;
grant select, insert, update, delete on public.ts_incident_events to authenticated;
grant select, insert, update, delete on public.ts_incident_items to authenticated;
grant select, insert, update, delete on public.ts_incident_messages to authenticated;
grant select, insert, update, delete on public.ts_incident_offers to authenticated;
grant select, insert, update, delete on public.ts_incidents to authenticated;
grant select, insert, update, delete on public.ts_inventory_movements to authenticated;
grant select, insert, update, delete on public.ts_messages to authenticated;
grant select, insert, update, delete on public.ts_notifications to authenticated;
grant select, insert, update, delete on public.ts_order_events to authenticated;
grant select, insert, update, delete on public.ts_order_items to authenticated;
grant select, insert, update, delete on public.ts_orders to authenticated;
grant select, insert, update, delete on public.ts_outbound_messages to authenticated;
grant select, insert, update, delete on public.ts_package_items to authenticated;
grant select, insert, update, delete on public.ts_packages to authenticated;
grant select, insert, update, delete on public.ts_payment_info to authenticated;
grant select, insert, update, delete on public.ts_payments to authenticated;
grant select, insert, update, delete on public.ts_phone_verifications to authenticated;
grant select, insert, update, delete on public.ts_pickup_points to authenticated;
grant select, insert, update, delete on public.ts_pos_customers to authenticated;
grant select, insert, update, delete on public.ts_pos_docs to authenticated;
grant select, insert, update, delete on public.ts_product_costs to authenticated;
grant select, insert, update, delete on public.ts_products to authenticated;
grant select, insert, update, delete on public.ts_profiles to authenticated;
grant select, insert, update, delete on public.ts_promo_categories to authenticated;
grant select, insert, update, delete on public.ts_promo_products to authenticated;
grant select, insert, update, delete on public.ts_promo_redemptions to authenticated;
grant select, insert, update, delete on public.ts_promos to authenticated;
grant select, insert, update, delete on public.ts_purchase_items to authenticated;
grant select, insert, update, delete on public.ts_purchases to authenticated;
grant select, insert, update, delete on public.ts_push_subs to authenticated;
grant select, insert, update, delete on public.ts_quote_items to authenticated;
grant select, insert, update, delete on public.ts_quote_requests to authenticated;
grant select, insert, update, delete on public.ts_quotes to authenticated;
grant select, insert, update, delete on public.ts_referrals to authenticated;
grant select, insert, update, delete on public.ts_refund_accounts to authenticated;
grant select, insert, update, delete on public.ts_replacements to authenticated;
grant select, insert, update, delete on public.ts_requisition_docs to authenticated;
grant select, insert, update, delete on public.ts_requisition_events to authenticated;
grant select, insert, update, delete on public.ts_requisition_items to authenticated;
grant select, insert, update, delete on public.ts_requisition_quotes to authenticated;
grant select, insert, update, delete on public.ts_requisitions to authenticated;
grant select, insert, update, delete on public.ts_secrets to authenticated;
grant select, insert, update, delete on public.ts_settings to authenticated;
grant select, insert, update, delete on public.ts_shipment_events to authenticated;
grant select, insert, update, delete on public.ts_shipments to authenticated;
grant select, insert, update, delete on public.ts_shipping_zones to authenticated;
grant select, insert, update, delete on public.ts_social_stats to authenticated;
grant select, insert, update, delete on public.ts_suppliers to authenticated;
grant select, insert, update, delete on public.ts_wa_inbox to authenticated;
