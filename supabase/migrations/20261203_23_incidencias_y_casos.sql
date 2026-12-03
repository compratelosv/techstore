-- =====================================================================
-- INCIDENCIAS Y CASOS  ·  12 tablas
-- =====================================================================
-- Generado por `tools/generar_migraciones.py` desde db/ESQUEMA-COMPLETO.sql:
-- el texto es el que devuelve Postgres al describir su propio catálogo.
--
-- Tablas: ts_incidents, ts_incident_items, ts_incident_events, ts_incident_docs, ts_incident_messages, ts_incident_offers, ts_refund_accounts, ts_replacements, ts_admin_alerts, ts_cases, ts_case_events, ts_case_messages
-- Idempotente sin borrar nada (create ... if not exists y bloques condicionales).
-- =====================================================================


-- ---- funciones que usan estas tablas (RLS y disparadores) ----

CREATE OR REPLACE FUNCTION public.ts_incident_after_sustituir()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
declare v_ord ts_orders;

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

-- ---- tablas ----

CREATE TABLE IF NOT EXISTS public.ts_incidents (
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

CREATE TABLE IF NOT EXISTS public.ts_incident_items (
  id uuid not null default gen_random_uuid(),
  incident_id uuid not null,
  order_item_id uuid,
  qty_damaged integer default 1,
  severity ts_incident_severity,
  offer_json jsonb,
  created_at timestamp with time zone not null default now()
);

CREATE TABLE IF NOT EXISTS public.ts_incident_events (
  id uuid not null default gen_random_uuid(),
  incident_id uuid not null,
  from_status ts_incident_status,
  to_status ts_incident_status,
  note text,
  user_id uuid,
  created_at timestamp with time zone not null default now()
);

CREATE TABLE IF NOT EXISTS public.ts_incident_docs (
  id uuid not null default gen_random_uuid(),
  incident_id uuid not null,
  kind text not null,
  file_path text not null,
  file_name text,
  uploaded_by uuid,
  created_at timestamp with time zone not null default now()
);

CREATE TABLE IF NOT EXISTS public.ts_incident_messages (
  id uuid not null default gen_random_uuid(),
  incident_id uuid not null,
  sender_role text not null,
  sender_id uuid,
  sender_name text,
  body text not null,
  created_at timestamp with time zone not null default now()
);

CREATE TABLE IF NOT EXISTS public.ts_incident_offers (
  id uuid not null default gen_random_uuid(),
  incident_id uuid not null,
  token uuid not null default gen_random_uuid(),
  options jsonb not null default '[]'::jsonb,
  viewed_at timestamp with time zone,
  answered_at timestamp with time zone,
  created_at timestamp with time zone not null default now()
);

CREATE TABLE IF NOT EXISTS public.ts_refund_accounts (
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

CREATE TABLE IF NOT EXISTS public.ts_replacements (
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

CREATE TABLE IF NOT EXISTS public.ts_admin_alerts (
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

CREATE TABLE IF NOT EXISTS public.ts_cases (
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

CREATE TABLE IF NOT EXISTS public.ts_case_events (
  id bigint not null default nextval('ts_case_events_id_seq'::regclass),
  case_id uuid not null,
  actor_id uuid,
  action text not null,
  note text,
  created_at timestamp with time zone not null default now()
);

CREATE TABLE IF NOT EXISTS public.ts_case_messages (
  id uuid not null default gen_random_uuid(),
  case_id uuid not null,
  direction text not null,
  channel text not null default 'panel'::text,
  author_id uuid,
  author_name text,
  body text not null,
  created_at timestamp with time zone not null default now()
);

-- ---- claves primarias, únicas y de control ----

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_incidents_area_check'
                 and conrelid = 'public.ts_incidents'::regclass) then
    alter table public.ts_incidents add constraint ts_incidents_area_check CHECK (((area_responsable IS NULL) OR (area_responsable = ANY (ARRAY['compras'::text, 'bodega'::text, 'transporte'::text, 'cliente'::text]))));
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_incidents_code_key'
                 and conrelid = 'public.ts_incidents'::regclass) then
    alter table public.ts_incidents add constraint ts_incidents_code_key UNIQUE (code);
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_incidents_compensation_mode_check'
                 and conrelid = 'public.ts_incidents'::regclass) then
    alter table public.ts_incidents add constraint ts_incidents_compensation_mode_check CHECK ((compensation_mode = ANY (ARRAY['efectivo'::text, 'transferencia'::text, 'cupon'::text])));
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_incidents_pkey'
                 and conrelid = 'public.ts_incidents'::regclass) then
    alter table public.ts_incidents add constraint ts_incidents_pkey PRIMARY KEY (id);
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_incidents_qty_check'
                 and conrelid = 'public.ts_incidents'::regclass) then
    alter table public.ts_incidents add constraint ts_incidents_qty_check CHECK ((qty > 0));
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_incident_items_incident_id_order_item_id_key'
                 and conrelid = 'public.ts_incident_items'::regclass) then
    alter table public.ts_incident_items add constraint ts_incident_items_incident_id_order_item_id_key UNIQUE (incident_id, order_item_id);
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_incident_items_pkey'
                 and conrelid = 'public.ts_incident_items'::regclass) then
    alter table public.ts_incident_items add constraint ts_incident_items_pkey PRIMARY KEY (id);
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_incident_events_pkey'
                 and conrelid = 'public.ts_incident_events'::regclass) then
    alter table public.ts_incident_events add constraint ts_incident_events_pkey PRIMARY KEY (id);
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_incident_docs_kind_check'
                 and conrelid = 'public.ts_incident_docs'::regclass) then
    alter table public.ts_incident_docs add constraint ts_incident_docs_kind_check CHECK ((kind = ANY (ARRAY['foto'::text, 'acta'::text, 'comprobante'::text, 'otro'::text])));
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_incident_docs_pkey'
                 and conrelid = 'public.ts_incident_docs'::regclass) then
    alter table public.ts_incident_docs add constraint ts_incident_docs_pkey PRIMARY KEY (id);
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_incident_messages_body_check'
                 and conrelid = 'public.ts_incident_messages'::regclass) then
    alter table public.ts_incident_messages add constraint ts_incident_messages_body_check CHECK ((length(TRIM(BOTH FROM body)) > 0));
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_incident_messages_pkey'
                 and conrelid = 'public.ts_incident_messages'::regclass) then
    alter table public.ts_incident_messages add constraint ts_incident_messages_pkey PRIMARY KEY (id);
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_incident_messages_sender_role_check'
                 and conrelid = 'public.ts_incident_messages'::regclass) then
    alter table public.ts_incident_messages add constraint ts_incident_messages_sender_role_check CHECK ((sender_role = ANY (ARRAY['cliente'::text, 'equipo'::text])));
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_incident_offers_pkey'
                 and conrelid = 'public.ts_incident_offers'::regclass) then
    alter table public.ts_incident_offers add constraint ts_incident_offers_pkey PRIMARY KEY (id);
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_incident_offers_token_key'
                 and conrelid = 'public.ts_incident_offers'::regclass) then
    alter table public.ts_incident_offers add constraint ts_incident_offers_token_key UNIQUE (token);
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_refund_accounts_pkey'
                 and conrelid = 'public.ts_refund_accounts'::regclass) then
    alter table public.ts_refund_accounts add constraint ts_refund_accounts_pkey PRIMARY KEY (id);
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_replacements_pkey'
                 and conrelid = 'public.ts_replacements'::regclass) then
    alter table public.ts_replacements add constraint ts_replacements_pkey PRIMARY KEY (id);
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_replacements_reason_chk'
                 and conrelid = 'public.ts_replacements'::regclass) then
    alter table public.ts_replacements add constraint ts_replacements_reason_chk CHECK ((reason = ANY (ARRAY['contingencia'::text, 'noshow'::text, 'cliente'::text])));
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_replacements_status_chk'
                 and conrelid = 'public.ts_replacements'::regclass) then
    alter table public.ts_replacements add constraint ts_replacements_status_chk CHECK ((status = ANY (ARRAY['pendiente'::text, 'agendado'::text, 'en_preparacion'::text, 'entregado'::text, 'cancelado'::text])));
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_admin_alerts_pkey'
                 and conrelid = 'public.ts_admin_alerts'::regclass) then
    alter table public.ts_admin_alerts add constraint ts_admin_alerts_pkey PRIMARY KEY (id);
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_cases_category_check'
                 and conrelid = 'public.ts_cases'::regclass) then
    alter table public.ts_cases add constraint ts_cases_category_check CHECK ((category = ANY (ARRAY['cuenta'::text, 'pago'::text, 'pedido'::text, 'entrega'::text, 'devolucion'::text, 'garantia'::text, 'factura'::text, 'otro'::text])));
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_cases_channel_check'
                 and conrelid = 'public.ts_cases'::regclass) then
    alter table public.ts_cases add constraint ts_cases_channel_check CHECK ((channel = ANY (ARRAY['whatsapp'::text, 'telefono'::text, 'correo'::text, 'presencial'::text])));
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_cases_code_key'
                 and conrelid = 'public.ts_cases'::regclass) then
    alter table public.ts_cases add constraint ts_cases_code_key UNIQUE (code);
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_cases_pkey'
                 and conrelid = 'public.ts_cases'::regclass) then
    alter table public.ts_cases add constraint ts_cases_pkey PRIMARY KEY (id);
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_cases_priority_check'
                 and conrelid = 'public.ts_cases'::regclass) then
    alter table public.ts_cases add constraint ts_cases_priority_check CHECK ((priority = ANY (ARRAY['baja'::text, 'normal'::text, 'alta'::text, 'urgente'::text])));
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_cases_status_check'
                 and conrelid = 'public.ts_cases'::regclass) then
    alter table public.ts_cases add constraint ts_cases_status_check CHECK ((status = ANY (ARRAY['nuevo'::text, 'en_proceso'::text, 'esperando_cliente'::text, 'escalado'::text, 'resuelto'::text, 'cerrado'::text])));
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_case_events_pkey'
                 and conrelid = 'public.ts_case_events'::regclass) then
    alter table public.ts_case_events add constraint ts_case_events_pkey PRIMARY KEY (id);
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_case_messages_direction_check'
                 and conrelid = 'public.ts_case_messages'::regclass) then
    alter table public.ts_case_messages add constraint ts_case_messages_direction_check CHECK ((direction = ANY (ARRAY['cliente'::text, 'agente'::text, 'sistema'::text])));
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_case_messages_pkey'
                 and conrelid = 'public.ts_case_messages'::regclass) then
    alter table public.ts_case_messages add constraint ts_case_messages_pkey PRIMARY KEY (id);
  end if;
end $$;

-- ---- índices ----

CREATE INDEX IF NOT EXISTS ts_incidents_group_idx ON public.ts_incidents USING btree (group_id);
CREATE INDEX IF NOT EXISTS ts_incidents_order_idx ON public.ts_incidents USING btree (order_id);
CREATE INDEX IF NOT EXISTS ts_incidents_status_idx ON public.ts_incidents USING btree (status);
CREATE UNIQUE INDEX IF NOT EXISTS ts_incidents_item_live_uidx ON public.ts_incidents USING btree (order_item_id) WHERE (status <> ALL (ARRAY['resuelto'::ts_incident_status, 'anulado'::ts_incident_status]));
CREATE INDEX IF NOT EXISTS ts_incident_items_inc_idx ON public.ts_incident_items USING btree (incident_id);
CREATE INDEX IF NOT EXISTS ts_incident_messages_inc ON public.ts_incident_messages USING btree (incident_id, created_at);
CREATE INDEX IF NOT EXISTS ix_refund_acc_inc ON public.ts_refund_accounts USING btree (incident_id);
CREATE INDEX IF NOT EXISTS ts_replacements_order_idx ON public.ts_replacements USING btree (order_id);
CREATE INDEX IF NOT EXISTS ts_replacements_status_idx ON public.ts_replacements USING btree (status);
CREATE INDEX IF NOT EXISTS ts_replacements_user_idx ON public.ts_replacements USING btree (user_id);
CREATE UNIQUE INDEX IF NOT EXISTS ts_replacements_qr_uidx ON public.ts_replacements USING btree (qr_code) WHERE (qr_code IS NOT NULL);
CREATE INDEX IF NOT EXISTS ix_alerts_status ON public.ts_admin_alerts USING btree (status, created_at DESC);
CREATE INDEX IF NOT EXISTS ts_cases_order ON public.ts_cases USING btree (order_id);
CREATE INDEX IF NOT EXISTS ts_cases_status ON public.ts_cases USING btree (status, created_at DESC);
CREATE INDEX IF NOT EXISTS ts_cases_user ON public.ts_cases USING btree (user_id);
CREATE INDEX IF NOT EXISTS ts_case_messages_case ON public.ts_case_messages USING btree (case_id, created_at);

-- ---- seguridad por fila ----

ALTER TABLE public.ts_incidents ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.ts_incident_items ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.ts_incident_events ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.ts_incident_docs ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.ts_incident_messages ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.ts_incident_offers ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.ts_refund_accounts ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.ts_replacements ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.ts_admin_alerts ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.ts_cases ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.ts_case_events ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.ts_case_messages ENABLE ROW LEVEL SECURITY;

-- ---- políticas de acceso ----

DROP POLICY IF EXISTS "ts_incidents_read" ON public.ts_incidents;
create policy ts_incidents_read on public.ts_incidents for all to authenticated using (ts_incident_can_see(id));

create policy "caso items: escribir" on public.ts_incident_items for all to public using ((ts_is_staff() OR ts_is_admin())) with check ((ts_is_staff() OR ts_is_admin()));

create policy "caso items: leer" on public.ts_incident_items for all to public using ((ts_incident_can_see(incident_id) OR ts_is_staff() OR ts_is_admin()));

DROP POLICY IF EXISTS "ts_incident_events_read" ON public.ts_incident_events;
create policy ts_incident_events_read on public.ts_incident_events for all to authenticated using (ts_incident_can_see(incident_id));

DROP POLICY IF EXISTS "ts_incident_docs_all" ON public.ts_incident_docs;
create policy ts_incident_docs_all on public.ts_incident_docs for all to authenticated using (ts_incident_can_see(incident_id)) with check (ts_incident_can_see(incident_id));

DROP POLICY IF EXISTS "ts_inc_msg_insert" ON public.ts_incident_messages;
create policy ts_inc_msg_insert on public.ts_incident_messages for all to authenticated with check ((((EXISTS ( SELECT 1
   FROM (ts_incidents i
     JOIN ts_orders o ON ((o.id = i.order_id)))
  WHERE ((i.id = ts_incident_messages.incident_id) AND (o.user_id = auth.uid())))) AND (sender_role = 'cliente'::text)) OR (ts_is_staff() AND (sender_role = 'equipo'::text))));

DROP POLICY IF EXISTS "ts_inc_msg_read" ON public.ts_incident_messages;
create policy ts_inc_msg_read on public.ts_incident_messages for all to authenticated using (((EXISTS ( SELECT 1
   FROM (ts_incidents i
     JOIN ts_orders o ON ((o.id = i.order_id)))
  WHERE ((i.id = ts_incident_messages.incident_id) AND (o.user_id = auth.uid())))) OR ts_is_staff()));

DROP POLICY IF EXISTS "ts_incident_offers_read" ON public.ts_incident_offers;
create policy ts_incident_offers_read on public.ts_incident_offers for all to authenticated using (ts_incident_can_see(incident_id));

DROP POLICY IF EXISTS "ts_refund_acc_rw" ON public.ts_refund_accounts;
create policy ts_refund_acc_rw on public.ts_refund_accounts for all to authenticated using (ts_is_staff()) with check (ts_is_staff());

DROP POLICY IF EXISTS "ts_repl_read" ON public.ts_replacements;
create policy ts_repl_read on public.ts_replacements for all to authenticated using (((user_id = auth.uid()) OR ts_is_staff()));

DROP POLICY IF EXISTS "ts_repl_staff" ON public.ts_replacements;
create policy ts_repl_staff on public.ts_replacements for all to authenticated using (ts_is_staff()) with check (ts_is_staff());

DROP POLICY IF EXISTS "ts_alerts_staff" ON public.ts_admin_alerts;
create policy ts_alerts_staff on public.ts_admin_alerts for all to authenticated using (ts_is_staff()) with check (ts_is_staff());

DROP POLICY IF EXISTS "ts_cases_read" ON public.ts_cases;
create policy ts_cases_read on public.ts_cases for all to authenticated using ((ts_is_manager() OR (user_id = auth.uid())));

DROP POLICY IF EXISTS "ts_case_events_read" ON public.ts_case_events;
create policy ts_case_events_read on public.ts_case_events for all to authenticated using (ts_is_manager());

DROP POLICY IF EXISTS "ts_case_messages_read" ON public.ts_case_messages;
create policy ts_case_messages_read on public.ts_case_messages for all to authenticated using ((EXISTS ( SELECT 1
   FROM ts_cases c
  WHERE ((c.id = ts_case_messages.case_id) AND (ts_is_manager() OR (c.user_id = auth.uid()))))));

-- ---- disparadores ----

DROP TRIGGER IF EXISTS ts_incident_log_ins ON public.ts_incidents;
CREATE TRIGGER ts_incident_log_ins AFTER INSERT ON public.ts_incidents FOR EACH ROW EXECUTE FUNCTION ts_incident_log_event();
DROP TRIGGER IF EXISTS ts_incident_log_upd ON public.ts_incidents;
CREATE TRIGGER ts_incident_log_upd AFTER UPDATE OF customer_action ON public.ts_incidents FOR EACH ROW EXECUTE FUNCTION ts_incident_log_event();
DROP TRIGGER IF EXISTS ts_incident_sustituir ON public.ts_incidents;
CREATE TRIGGER ts_incident_sustituir AFTER UPDATE OF customer_action ON public.ts_incidents FOR EACH ROW EXECUTE FUNCTION ts_incident_after_sustituir();
