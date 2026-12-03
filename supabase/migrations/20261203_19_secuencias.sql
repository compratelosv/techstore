-- SECUENCIAS (20) — deben existir antes que las tablas.

CREATE SEQUENCE IF NOT EXISTS public.shop_pedido_seq start with 1 increment by 1 minvalue 1 maxvalue 9223372036854775807 no cycle;
CREATE SEQUENCE IF NOT EXISTS public.ts_admin_audit_id_seq start with 1 increment by 1 minvalue 1 maxvalue 9223372036854775807 no cycle;
CREATE SEQUENCE IF NOT EXISTS public.ts_backup_runs_id_seq start with 1 increment by 1 minvalue 1 maxvalue 9223372036854775807 no cycle;
CREATE SEQUENCE IF NOT EXISTS public.ts_case_events_id_seq start with 1 increment by 1 minvalue 1 maxvalue 9223372036854775807 no cycle;
CREATE SEQUENCE IF NOT EXISTS public.ts_case_seq start with 1 increment by 1 minvalue 1 maxvalue 9223372036854775807 no cycle;
CREATE SEQUENCE IF NOT EXISTS public.ts_cash_seq start with 1 increment by 1 minvalue 1 maxvalue 9223372036854775807 no cycle;
CREATE SEQUENCE IF NOT EXISTS public.ts_ccf_seq start with 1 increment by 1 minvalue 1 maxvalue 9223372036854775807 no cycle;
CREATE SEQUENCE IF NOT EXISTS public.ts_content_seq start with 1 increment by 1 minvalue 1 maxvalue 9223372036854775807 no cycle;
CREATE SEQUENCE IF NOT EXISTS public.ts_dte_log_id_seq start with 1 increment by 1 minvalue 1 maxvalue 9223372036854775807 no cycle;
CREATE SEQUENCE IF NOT EXISTS public.ts_incident_seq start with 1 increment by 1 minvalue 1 maxvalue 9223372036854775807 no cycle;
CREATE SEQUENCE IF NOT EXISTS public.ts_inventory_movements_id_seq start with 1 increment by 1 minvalue 1 maxvalue 9223372036854775807 no cycle;
CREATE SEQUENCE IF NOT EXISTS public.ts_oc_seq start with 1 increment by 1 minvalue 1 maxvalue 9223372036854775807 no cycle;
CREATE SEQUENCE IF NOT EXISTS public.ts_order_events_id_seq start with 1 increment by 1 minvalue 1 maxvalue 9223372036854775807 no cycle;
CREATE SEQUENCE IF NOT EXISTS public.ts_order_seq start with 1000 increment by 1 minvalue 1 maxvalue 9223372036854775807 no cycle;
CREATE SEQUENCE IF NOT EXISTS public.ts_purchase_seq start with 1 increment by 1 minvalue 1 maxvalue 9223372036854775807 no cycle;
CREATE SEQUENCE IF NOT EXISTS public.ts_quote_seq start with 1 increment by 1 minvalue 1 maxvalue 9223372036854775807 no cycle;
CREATE SEQUENCE IF NOT EXISTS public.ts_req_seq start with 1 increment by 1 minvalue 1 maxvalue 9223372036854775807 no cycle;
CREATE SEQUENCE IF NOT EXISTS public.ts_rfq_seq start with 1 increment by 1 minvalue 1 maxvalue 9223372036854775807 no cycle;
CREATE SEQUENCE IF NOT EXISTS public.ts_shipment_events_id_seq start with 1 increment by 1 minvalue 1 maxvalue 9223372036854775807 no cycle;
CREATE SEQUENCE IF NOT EXISTS public.ts_ticket_seq start with 1 increment by 1 minvalue 1 maxvalue 9223372036854775807 no cycle;
