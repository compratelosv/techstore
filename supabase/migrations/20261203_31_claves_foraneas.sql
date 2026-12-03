-- CLAVES FORÁNEAS del resto de las tablas (al final: hay referencias cruzadas).

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_secrets_updated_by_fkey'
                 and conrelid = 'public.ts_secrets'::regclass) then
    alter table public.ts_secrets add constraint ts_secrets_updated_by_fkey FOREIGN KEY (updated_by) REFERENCES auth.users(id) ON DELETE SET NULL;
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_settings_updated_by_fkey'
                 and conrelid = 'public.ts_settings'::regclass) then
    alter table public.ts_settings add constraint ts_settings_updated_by_fkey FOREIGN KEY (updated_by) REFERENCES auth.users(id) ON DELETE SET NULL;
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_customer_notes_created_by_fkey'
                 and conrelid = 'public.ts_customer_notes'::regclass) then
    alter table public.ts_customer_notes add constraint ts_customer_notes_created_by_fkey FOREIGN KEY (created_by) REFERENCES auth.users(id) ON DELETE SET NULL;
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_customer_notes_user_id_fkey'
                 and conrelid = 'public.ts_customer_notes'::regclass) then
    alter table public.ts_customer_notes add constraint ts_customer_notes_user_id_fkey FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE CASCADE;
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_requisitions_approved_by_fkey'
                 and conrelid = 'public.ts_requisitions'::regclass) then
    alter table public.ts_requisitions add constraint ts_requisitions_approved_by_fkey FOREIGN KEY (approved_by) REFERENCES ts_profiles(id);
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_requisitions_department_id_fkey'
                 and conrelid = 'public.ts_requisitions'::regclass) then
    alter table public.ts_requisitions add constraint ts_requisitions_department_id_fkey FOREIGN KEY (department_id) REFERENCES ts_departments(id) ON DELETE SET NULL;
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_requisitions_purchase_id_fkey'
                 and conrelid = 'public.ts_requisitions'::regclass) then
    alter table public.ts_requisitions add constraint ts_requisitions_purchase_id_fkey FOREIGN KEY (purchase_id) REFERENCES ts_purchases(id) ON DELETE SET NULL;
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_requisitions_received_by_fkey'
                 and conrelid = 'public.ts_requisitions'::regclass) then
    alter table public.ts_requisitions add constraint ts_requisitions_received_by_fkey FOREIGN KEY (received_by) REFERENCES ts_profiles(id);
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_requisitions_requested_by_fkey'
                 and conrelid = 'public.ts_requisitions'::regclass) then
    alter table public.ts_requisitions add constraint ts_requisitions_requested_by_fkey FOREIGN KEY (requested_by) REFERENCES ts_profiles(id);
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_requisitions_supplier_id_fkey'
                 and conrelid = 'public.ts_requisitions'::regclass) then
    alter table public.ts_requisitions add constraint ts_requisitions_supplier_id_fkey FOREIGN KEY (supplier_id) REFERENCES ts_suppliers(id) ON DELETE SET NULL;
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_requisition_items_product_id_fkey'
                 and conrelid = 'public.ts_requisition_items'::regclass) then
    alter table public.ts_requisition_items add constraint ts_requisition_items_product_id_fkey FOREIGN KEY (product_id) REFERENCES ts_products(id) ON DELETE SET NULL;
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_requisition_items_requisition_id_fkey'
                 and conrelid = 'public.ts_requisition_items'::regclass) then
    alter table public.ts_requisition_items add constraint ts_requisition_items_requisition_id_fkey FOREIGN KEY (requisition_id) REFERENCES ts_requisitions(id) ON DELETE CASCADE;
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_requisition_quotes_requisition_id_fkey'
                 and conrelid = 'public.ts_requisition_quotes'::regclass) then
    alter table public.ts_requisition_quotes add constraint ts_requisition_quotes_requisition_id_fkey FOREIGN KEY (requisition_id) REFERENCES ts_requisitions(id) ON DELETE CASCADE;
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_requisition_quotes_supplier_id_fkey'
                 and conrelid = 'public.ts_requisition_quotes'::regclass) then
    alter table public.ts_requisition_quotes add constraint ts_requisition_quotes_supplier_id_fkey FOREIGN KEY (supplier_id) REFERENCES ts_suppliers(id) ON DELETE SET NULL;
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_requisition_docs_requisition_id_fkey'
                 and conrelid = 'public.ts_requisition_docs'::regclass) then
    alter table public.ts_requisition_docs add constraint ts_requisition_docs_requisition_id_fkey FOREIGN KEY (requisition_id) REFERENCES ts_requisitions(id) ON DELETE CASCADE;
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_requisition_docs_uploaded_by_fkey'
                 and conrelid = 'public.ts_requisition_docs'::regclass) then
    alter table public.ts_requisition_docs add constraint ts_requisition_docs_uploaded_by_fkey FOREIGN KEY (uploaded_by) REFERENCES ts_profiles(id);
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_requisition_events_requisition_id_fkey'
                 and conrelid = 'public.ts_requisition_events'::regclass) then
    alter table public.ts_requisition_events add constraint ts_requisition_events_requisition_id_fkey FOREIGN KEY (requisition_id) REFERENCES ts_requisitions(id) ON DELETE CASCADE;
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_requisition_events_user_id_fkey'
                 and conrelid = 'public.ts_requisition_events'::regclass) then
    alter table public.ts_requisition_events add constraint ts_requisition_events_user_id_fkey FOREIGN KEY (user_id) REFERENCES ts_profiles(id);
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_quotes_converted_order_id_fkey'
                 and conrelid = 'public.ts_quotes'::regclass) then
    alter table public.ts_quotes add constraint ts_quotes_converted_order_id_fkey FOREIGN KEY (converted_order_id) REFERENCES ts_orders(id) ON DELETE SET NULL;
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_quotes_created_by_fkey'
                 and conrelid = 'public.ts_quotes'::regclass) then
    alter table public.ts_quotes add constraint ts_quotes_created_by_fkey FOREIGN KEY (created_by) REFERENCES auth.users(id) ON DELETE SET NULL;
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_quote_items_product_id_fkey'
                 and conrelid = 'public.ts_quote_items'::regclass) then
    alter table public.ts_quote_items add constraint ts_quote_items_product_id_fkey FOREIGN KEY (product_id) REFERENCES ts_products(id) ON DELETE SET NULL;
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_quote_items_quote_id_fkey'
                 and conrelid = 'public.ts_quote_items'::regclass) then
    alter table public.ts_quote_items add constraint ts_quote_items_quote_id_fkey FOREIGN KEY (quote_id) REFERENCES ts_quotes(id) ON DELETE CASCADE;
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_purchases_created_by_fkey'
                 and conrelid = 'public.ts_purchases'::regclass) then
    alter table public.ts_purchases add constraint ts_purchases_created_by_fkey FOREIGN KEY (created_by) REFERENCES auth.users(id) ON DELETE SET NULL;
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_purchases_supplier_id_fkey'
                 and conrelid = 'public.ts_purchases'::regclass) then
    alter table public.ts_purchases add constraint ts_purchases_supplier_id_fkey FOREIGN KEY (supplier_id) REFERENCES ts_suppliers(id) ON DELETE SET NULL;
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_purchase_items_product_id_fkey'
                 and conrelid = 'public.ts_purchase_items'::regclass) then
    alter table public.ts_purchase_items add constraint ts_purchase_items_product_id_fkey FOREIGN KEY (product_id) REFERENCES ts_products(id) ON DELETE SET NULL;
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_purchase_items_purchase_id_fkey'
                 and conrelid = 'public.ts_purchase_items'::regclass) then
    alter table public.ts_purchase_items add constraint ts_purchase_items_purchase_id_fkey FOREIGN KEY (purchase_id) REFERENCES ts_purchases(id) ON DELETE CASCADE;
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_product_costs_product_id_fkey'
                 and conrelid = 'public.ts_product_costs'::regclass) then
    alter table public.ts_product_costs add constraint ts_product_costs_product_id_fkey FOREIGN KEY (product_id) REFERENCES ts_products(id) ON DELETE CASCADE;
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_damaged_stock_incident_id_fkey'
                 and conrelid = 'public.ts_damaged_stock'::regclass) then
    alter table public.ts_damaged_stock add constraint ts_damaged_stock_incident_id_fkey FOREIGN KEY (incident_id) REFERENCES ts_incidents(id) ON DELETE SET NULL;
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_damaged_stock_product_id_fkey'
                 and conrelid = 'public.ts_damaged_stock'::regclass) then
    alter table public.ts_damaged_stock add constraint ts_damaged_stock_product_id_fkey FOREIGN KEY (product_id) REFERENCES ts_products(id) ON DELETE SET NULL;
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_incidents_authorized_by_fkey'
                 and conrelid = 'public.ts_incidents'::regclass) then
    alter table public.ts_incidents add constraint ts_incidents_authorized_by_fkey FOREIGN KEY (authorized_by) REFERENCES ts_profiles(id);
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_incidents_custody_id_fkey'
                 and conrelid = 'public.ts_incidents'::regclass) then
    alter table public.ts_incidents add constraint ts_incidents_custody_id_fkey FOREIGN KEY (custody_id) REFERENCES ts_custody(id) ON DELETE SET NULL;
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_incidents_order_id_fkey'
                 and conrelid = 'public.ts_incidents'::regclass) then
    alter table public.ts_incidents add constraint ts_incidents_order_id_fkey FOREIGN KEY (order_id) REFERENCES ts_orders(id) ON DELETE CASCADE;
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_incidents_order_item_id_fkey'
                 and conrelid = 'public.ts_incidents'::regclass) then
    alter table public.ts_incidents add constraint ts_incidents_order_item_id_fkey FOREIGN KEY (order_item_id) REFERENCES ts_order_items(id) ON DELETE SET NULL;
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_incidents_product_id_fkey'
                 and conrelid = 'public.ts_incidents'::regclass) then
    alter table public.ts_incidents add constraint ts_incidents_product_id_fkey FOREIGN KEY (product_id) REFERENCES ts_products(id) ON DELETE SET NULL;
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_incidents_reported_by_fkey'
                 and conrelid = 'public.ts_incidents'::regclass) then
    alter table public.ts_incidents add constraint ts_incidents_reported_by_fkey FOREIGN KEY (reported_by) REFERENCES ts_profiles(id);
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_incidents_resolved_by_fkey'
                 and conrelid = 'public.ts_incidents'::regclass) then
    alter table public.ts_incidents add constraint ts_incidents_resolved_by_fkey FOREIGN KEY (resolved_by) REFERENCES ts_profiles(id);
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_incident_items_incident_id_fkey'
                 and conrelid = 'public.ts_incident_items'::regclass) then
    alter table public.ts_incident_items add constraint ts_incident_items_incident_id_fkey FOREIGN KEY (incident_id) REFERENCES ts_incidents(id) ON DELETE CASCADE;
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_incident_items_order_item_id_fkey'
                 and conrelid = 'public.ts_incident_items'::regclass) then
    alter table public.ts_incident_items add constraint ts_incident_items_order_item_id_fkey FOREIGN KEY (order_item_id) REFERENCES ts_order_items(id) ON DELETE CASCADE;
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_incident_events_incident_id_fkey'
                 and conrelid = 'public.ts_incident_events'::regclass) then
    alter table public.ts_incident_events add constraint ts_incident_events_incident_id_fkey FOREIGN KEY (incident_id) REFERENCES ts_incidents(id) ON DELETE CASCADE;
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_incident_events_user_id_fkey'
                 and conrelid = 'public.ts_incident_events'::regclass) then
    alter table public.ts_incident_events add constraint ts_incident_events_user_id_fkey FOREIGN KEY (user_id) REFERENCES ts_profiles(id);
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_incident_docs_incident_id_fkey'
                 and conrelid = 'public.ts_incident_docs'::regclass) then
    alter table public.ts_incident_docs add constraint ts_incident_docs_incident_id_fkey FOREIGN KEY (incident_id) REFERENCES ts_incidents(id) ON DELETE CASCADE;
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_incident_docs_uploaded_by_fkey'
                 and conrelid = 'public.ts_incident_docs'::regclass) then
    alter table public.ts_incident_docs add constraint ts_incident_docs_uploaded_by_fkey FOREIGN KEY (uploaded_by) REFERENCES ts_profiles(id);
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_incident_messages_incident_id_fkey'
                 and conrelid = 'public.ts_incident_messages'::regclass) then
    alter table public.ts_incident_messages add constraint ts_incident_messages_incident_id_fkey FOREIGN KEY (incident_id) REFERENCES ts_incidents(id) ON DELETE CASCADE;
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_incident_offers_incident_id_fkey'
                 and conrelid = 'public.ts_incident_offers'::regclass) then
    alter table public.ts_incident_offers add constraint ts_incident_offers_incident_id_fkey FOREIGN KEY (incident_id) REFERENCES ts_incidents(id) ON DELETE CASCADE;
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_refund_accounts_incident_id_fkey'
                 and conrelid = 'public.ts_refund_accounts'::regclass) then
    alter table public.ts_refund_accounts add constraint ts_refund_accounts_incident_id_fkey FOREIGN KEY (incident_id) REFERENCES ts_incidents(id) ON DELETE CASCADE;
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_refund_accounts_order_id_fkey'
                 and conrelid = 'public.ts_refund_accounts'::regclass) then
    alter table public.ts_refund_accounts add constraint ts_refund_accounts_order_id_fkey FOREIGN KEY (order_id) REFERENCES ts_orders(id) ON DELETE CASCADE;
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_replacements_incident_id_fkey'
                 and conrelid = 'public.ts_replacements'::regclass) then
    alter table public.ts_replacements add constraint ts_replacements_incident_id_fkey FOREIGN KEY (incident_id) REFERENCES ts_incidents(id) ON DELETE SET NULL;
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_replacements_order_id_fkey'
                 and conrelid = 'public.ts_replacements'::regclass) then
    alter table public.ts_replacements add constraint ts_replacements_order_id_fkey FOREIGN KEY (order_id) REFERENCES ts_orders(id) ON DELETE CASCADE;
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_replacements_point_id_fkey'
                 and conrelid = 'public.ts_replacements'::regclass) then
    alter table public.ts_replacements add constraint ts_replacements_point_id_fkey FOREIGN KEY (point_id) REFERENCES ts_pickup_points(id);
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_replacements_slot_id_fkey'
                 and conrelid = 'public.ts_replacements'::regclass) then
    alter table public.ts_replacements add constraint ts_replacements_slot_id_fkey FOREIGN KEY (slot_id) REFERENCES ts_delivery_slots(id);
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_admin_alerts_incident_id_fkey'
                 and conrelid = 'public.ts_admin_alerts'::regclass) then
    alter table public.ts_admin_alerts add constraint ts_admin_alerts_incident_id_fkey FOREIGN KEY (incident_id) REFERENCES ts_incidents(id) ON DELETE CASCADE;
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_admin_alerts_order_id_fkey'
                 and conrelid = 'public.ts_admin_alerts'::regclass) then
    alter table public.ts_admin_alerts add constraint ts_admin_alerts_order_id_fkey FOREIGN KEY (order_id) REFERENCES ts_orders(id) ON DELETE CASCADE;
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_cases_order_id_fkey'
                 and conrelid = 'public.ts_cases'::regclass) then
    alter table public.ts_cases add constraint ts_cases_order_id_fkey FOREIGN KEY (order_id) REFERENCES ts_orders(id) ON DELETE SET NULL;
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_case_events_case_id_fkey'
                 and conrelid = 'public.ts_case_events'::regclass) then
    alter table public.ts_case_events add constraint ts_case_events_case_id_fkey FOREIGN KEY (case_id) REFERENCES ts_cases(id) ON DELETE CASCADE;
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_case_messages_case_id_fkey'
                 and conrelid = 'public.ts_case_messages'::regclass) then
    alter table public.ts_case_messages add constraint ts_case_messages_case_id_fkey FOREIGN KEY (case_id) REFERENCES ts_cases(id) ON DELETE CASCADE;
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_delivery_slots_point_id_fkey'
                 and conrelid = 'public.ts_delivery_slots'::regclass) then
    alter table public.ts_delivery_slots add constraint ts_delivery_slots_point_id_fkey FOREIGN KEY (point_id) REFERENCES ts_pickup_points(id) ON DELETE CASCADE;
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_packages_order_id_fkey'
                 and conrelid = 'public.ts_packages'::regclass) then
    alter table public.ts_packages add constraint ts_packages_order_id_fkey FOREIGN KEY (order_id) REFERENCES ts_orders(id) ON DELETE CASCADE;
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_package_items_order_item_id_fkey'
                 and conrelid = 'public.ts_package_items'::regclass) then
    alter table public.ts_package_items add constraint ts_package_items_order_item_id_fkey FOREIGN KEY (order_item_id) REFERENCES ts_order_items(id) ON DELETE CASCADE;
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_package_items_package_id_fkey'
                 and conrelid = 'public.ts_package_items'::regclass) then
    alter table public.ts_package_items add constraint ts_package_items_package_id_fkey FOREIGN KEY (package_id) REFERENCES ts_packages(id) ON DELETE CASCADE;
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_delivery_scans_item_id_fkey'
                 and conrelid = 'public.ts_delivery_scans'::regclass) then
    alter table public.ts_delivery_scans add constraint ts_delivery_scans_item_id_fkey FOREIGN KEY (item_id) REFERENCES ts_order_items(id) ON DELETE SET NULL;
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_delivery_scans_order_id_fkey'
                 and conrelid = 'public.ts_delivery_scans'::regclass) then
    alter table public.ts_delivery_scans add constraint ts_delivery_scans_order_id_fkey FOREIGN KEY (order_id) REFERENCES ts_orders(id) ON DELETE CASCADE;
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_delivery_scans_package_id_fkey'
                 and conrelid = 'public.ts_delivery_scans'::regclass) then
    alter table public.ts_delivery_scans add constraint ts_delivery_scans_package_id_fkey FOREIGN KEY (package_id) REFERENCES ts_packages(id) ON DELETE CASCADE;
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_delivery_scans_scanned_by_fkey'
                 and conrelid = 'public.ts_delivery_scans'::regclass) then
    alter table public.ts_delivery_scans add constraint ts_delivery_scans_scanned_by_fkey FOREIGN KEY (scanned_by) REFERENCES auth.users(id) ON DELETE SET NULL;
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_custody_order_id_fkey'
                 and conrelid = 'public.ts_custody'::regclass) then
    alter table public.ts_custody add constraint ts_custody_order_id_fkey FOREIGN KEY (order_id) REFERENCES ts_orders(id) ON DELETE CASCADE;
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_custody_lines_custody_id_fkey'
                 and conrelid = 'public.ts_custody_lines'::regclass) then
    alter table public.ts_custody_lines add constraint ts_custody_lines_custody_id_fkey FOREIGN KEY (custody_id) REFERENCES ts_custody(id) ON DELETE CASCADE;
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_custody_lines_order_item_id_fkey'
                 and conrelid = 'public.ts_custody_lines'::regclass) then
    alter table public.ts_custody_lines add constraint ts_custody_lines_order_item_id_fkey FOREIGN KEY (order_item_id) REFERENCES ts_order_items(id) ON DELETE CASCADE;
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_documents_order_id_fkey'
                 and conrelid = 'public.ts_documents'::regclass) then
    alter table public.ts_documents add constraint ts_documents_order_id_fkey FOREIGN KEY (order_id) REFERENCES ts_orders(id) ON DELETE CASCADE;
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_messages_order_id_fkey'
                 and conrelid = 'public.ts_messages'::regclass) then
    alter table public.ts_messages add constraint ts_messages_order_id_fkey FOREIGN KEY (order_id) REFERENCES ts_orders(id) ON DELETE CASCADE;
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_messages_user_id_fkey'
                 and conrelid = 'public.ts_messages'::regclass) then
    alter table public.ts_messages add constraint ts_messages_user_id_fkey FOREIGN KEY (user_id) REFERENCES ts_profiles(id) ON DELETE CASCADE;
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_notifications_order_id_fkey'
                 and conrelid = 'public.ts_notifications'::regclass) then
    alter table public.ts_notifications add constraint ts_notifications_order_id_fkey FOREIGN KEY (order_id) REFERENCES ts_orders(id) ON DELETE CASCADE;
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_wa_inbox_order_id_fkey'
                 and conrelid = 'public.ts_wa_inbox'::regclass) then
    alter table public.ts_wa_inbox add constraint ts_wa_inbox_order_id_fkey FOREIGN KEY (order_id) REFERENCES ts_orders(id) ON DELETE SET NULL;
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_outbound_messages_order_id_fkey'
                 and conrelid = 'public.ts_outbound_messages'::regclass) then
    alter table public.ts_outbound_messages add constraint ts_outbound_messages_order_id_fkey FOREIGN KEY (order_id) REFERENCES ts_orders(id) ON DELETE CASCADE;
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_outbound_messages_user_id_fkey'
                 and conrelid = 'public.ts_outbound_messages'::regclass) then
    alter table public.ts_outbound_messages add constraint ts_outbound_messages_user_id_fkey FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE SET NULL;
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_cash_sessions_closed_by_fkey'
                 and conrelid = 'public.ts_cash_sessions'::regclass) then
    alter table public.ts_cash_sessions add constraint ts_cash_sessions_closed_by_fkey FOREIGN KEY (closed_by) REFERENCES auth.users(id);
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_cash_sessions_opened_by_fkey'
                 and conrelid = 'public.ts_cash_sessions'::regclass) then
    alter table public.ts_cash_sessions add constraint ts_cash_sessions_opened_by_fkey FOREIGN KEY (opened_by) REFERENCES auth.users(id);
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_cash_movements_session_id_fkey'
                 and conrelid = 'public.ts_cash_movements'::regclass) then
    alter table public.ts_cash_movements add constraint ts_cash_movements_session_id_fkey FOREIGN KEY (session_id) REFERENCES ts_cash_sessions(id) ON DELETE CASCADE;
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_cash_movements_user_id_fkey'
                 and conrelid = 'public.ts_cash_movements'::regclass) then
    alter table public.ts_cash_movements add constraint ts_cash_movements_user_id_fkey FOREIGN KEY (user_id) REFERENCES auth.users(id);
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_promos_owner_id_fkey'
                 and conrelid = 'public.ts_promos'::regclass) then
    alter table public.ts_promos add constraint ts_promos_owner_id_fkey FOREIGN KEY (owner_id) REFERENCES auth.users(id) ON DELETE CASCADE;
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_promo_products_product_id_fkey'
                 and conrelid = 'public.ts_promo_products'::regclass) then
    alter table public.ts_promo_products add constraint ts_promo_products_product_id_fkey FOREIGN KEY (product_id) REFERENCES ts_products(id) ON DELETE CASCADE;
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_promo_products_promo_id_fkey'
                 and conrelid = 'public.ts_promo_products'::regclass) then
    alter table public.ts_promo_products add constraint ts_promo_products_promo_id_fkey FOREIGN KEY (promo_id) REFERENCES ts_promos(id) ON DELETE CASCADE;
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_promo_categories_category_id_fkey'
                 and conrelid = 'public.ts_promo_categories'::regclass) then
    alter table public.ts_promo_categories add constraint ts_promo_categories_category_id_fkey FOREIGN KEY (category_id) REFERENCES ts_categories(id) ON DELETE CASCADE;
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_promo_categories_promo_id_fkey'
                 and conrelid = 'public.ts_promo_categories'::regclass) then
    alter table public.ts_promo_categories add constraint ts_promo_categories_promo_id_fkey FOREIGN KEY (promo_id) REFERENCES ts_promos(id) ON DELETE CASCADE;
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_promo_redemptions_order_id_fkey'
                 and conrelid = 'public.ts_promo_redemptions'::regclass) then
    alter table public.ts_promo_redemptions add constraint ts_promo_redemptions_order_id_fkey FOREIGN KEY (order_id) REFERENCES ts_orders(id) ON DELETE CASCADE;
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_promo_redemptions_promo_id_fkey'
                 and conrelid = 'public.ts_promo_redemptions'::regclass) then
    alter table public.ts_promo_redemptions add constraint ts_promo_redemptions_promo_id_fkey FOREIGN KEY (promo_id) REFERENCES ts_promos(id) ON DELETE CASCADE;
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_promo_redemptions_user_id_fkey'
                 and conrelid = 'public.ts_promo_redemptions'::regclass) then
    alter table public.ts_promo_redemptions add constraint ts_promo_redemptions_user_id_fkey FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE SET NULL;
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_referrals_referred_id_fkey'
                 and conrelid = 'public.ts_referrals'::regclass) then
    alter table public.ts_referrals add constraint ts_referrals_referred_id_fkey FOREIGN KEY (referred_id) REFERENCES ts_profiles(id) ON DELETE CASCADE;
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_referrals_referrer_id_fkey'
                 and conrelid = 'public.ts_referrals'::regclass) then
    alter table public.ts_referrals add constraint ts_referrals_referrer_id_fkey FOREIGN KEY (referrer_id) REFERENCES ts_profiles(id) ON DELETE CASCADE;
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_dte_log_doc_id_fkey'
                 and conrelid = 'public.ts_dte_log'::regclass) then
    alter table public.ts_dte_log add constraint ts_dte_log_doc_id_fkey FOREIGN KEY (doc_id) REFERENCES ts_pos_docs(id) ON DELETE CASCADE;
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_pos_customers_created_by_fkey'
                 and conrelid = 'public.ts_pos_customers'::regclass) then
    alter table public.ts_pos_customers add constraint ts_pos_customers_created_by_fkey FOREIGN KEY (created_by) REFERENCES ts_profiles(id);
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_pos_docs_created_by_fkey'
                 and conrelid = 'public.ts_pos_docs'::regclass) then
    alter table public.ts_pos_docs add constraint ts_pos_docs_created_by_fkey FOREIGN KEY (created_by) REFERENCES ts_profiles(id);
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_pos_docs_order_id_fkey'
                 and conrelid = 'public.ts_pos_docs'::regclass) then
    alter table public.ts_pos_docs add constraint ts_pos_docs_order_id_fkey FOREIGN KEY (order_id) REFERENCES ts_orders(id) ON DELETE SET NULL;
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_pos_docs_original_doc_id_fkey'
                 and conrelid = 'public.ts_pos_docs'::regclass) then
    alter table public.ts_pos_docs add constraint ts_pos_docs_original_doc_id_fkey FOREIGN KEY (original_doc_id) REFERENCES ts_pos_docs(id);
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_pos_docs_pos_customer_id_fkey'
                 and conrelid = 'public.ts_pos_docs'::regclass) then
    alter table public.ts_pos_docs add constraint ts_pos_docs_pos_customer_id_fkey FOREIGN KEY (pos_customer_id) REFERENCES ts_pos_customers(id) ON DELETE SET NULL;
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_phone_verifications_user_id_fkey'
                 and conrelid = 'public.ts_phone_verifications'::regclass) then
    alter table public.ts_phone_verifications add constraint ts_phone_verifications_user_id_fkey FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE CASCADE;
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_content_campaign_id_fkey'
                 and conrelid = 'public.ts_content'::regclass) then
    alter table public.ts_content add constraint ts_content_campaign_id_fkey FOREIGN KEY (campaign_id) REFERENCES ts_campaigns(id) ON DELETE SET NULL;
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_content_created_by_fkey'
                 and conrelid = 'public.ts_content'::regclass) then
    alter table public.ts_content add constraint ts_content_created_by_fkey FOREIGN KEY (created_by) REFERENCES ts_profiles(id);
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_content_product_id_fkey'
                 and conrelid = 'public.ts_content'::regclass) then
    alter table public.ts_content add constraint ts_content_product_id_fkey FOREIGN KEY (product_id) REFERENCES ts_products(id) ON DELETE SET NULL;
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_content_metrics_content_id_fkey'
                 and conrelid = 'public.ts_content_metrics'::regclass) then
    alter table public.ts_content_metrics add constraint ts_content_metrics_content_id_fkey FOREIGN KEY (content_id) REFERENCES ts_content(id) ON DELETE CASCADE;
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'ts_c807_municipalities_department_id_fkey'
                 and conrelid = 'public.ts_c807_municipalities'::regclass) then
    alter table public.ts_c807_municipalities add constraint ts_c807_municipalities_department_id_fkey FOREIGN KEY (department_id) REFERENCES ts_c807_departments(id) ON DELETE CASCADE;
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'shop_clientes_id_fkey'
                 and conrelid = 'public.shop_clientes'::regclass) then
    alter table public.shop_clientes add constraint shop_clientes_id_fkey FOREIGN KEY (id) REFERENCES auth.users(id) ON DELETE CASCADE;
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'shop_cupones_cliente_id_fkey'
                 and conrelid = 'public.shop_cupones'::regclass) then
    alter table public.shop_cupones add constraint shop_cupones_cliente_id_fkey FOREIGN KEY (cliente_id) REFERENCES shop_clientes(id) ON DELETE CASCADE;
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'shop_direcciones_cliente_id_fkey'
                 and conrelid = 'public.shop_direcciones'::regclass) then
    alter table public.shop_direcciones add constraint shop_direcciones_cliente_id_fkey FOREIGN KEY (cliente_id) REFERENCES shop_clientes(id) ON DELETE CASCADE;
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'shop_pedido_items_pedido_id_fkey'
                 and conrelid = 'public.shop_pedido_items'::regclass) then
    alter table public.shop_pedido_items add constraint shop_pedido_items_pedido_id_fkey FOREIGN KEY (pedido_id) REFERENCES shop_pedidos(id) ON DELETE CASCADE;
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'shop_pedido_items_producto_id_fkey'
                 and conrelid = 'public.shop_pedido_items'::regclass) then
    alter table public.shop_pedido_items add constraint shop_pedido_items_producto_id_fkey FOREIGN KEY (producto_id) REFERENCES shop_productos(id) ON DELETE SET NULL;
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'shop_pedidos_cliente_id_fkey'
                 and conrelid = 'public.shop_pedidos'::regclass) then
    alter table public.shop_pedidos add constraint shop_pedidos_cliente_id_fkey FOREIGN KEY (cliente_id) REFERENCES shop_clientes(id) ON DELETE SET NULL;
  end if;
end $$;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'shop_productos_categoria_id_fkey'
                 and conrelid = 'public.shop_productos'::regclass) then
    alter table public.shop_productos add constraint shop_productos_categoria_id_fkey FOREIGN KEY (categoria_id) REFERENCES shop_categorias(id) ON DELETE RESTRICT;
  end if;
end $$;
