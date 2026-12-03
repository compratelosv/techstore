# Cobertura de migraciones — TechStore SV

Tablas en la base: **93**. Con archivo de migración: **17**. Sin archivo (solo viven en Supabase): **76**.

El respaldo completo del esquema está en `db/ESQUEMA-COMPLETO.sql` (se regenera con `python tools/backup_esquema.py`). Lo que falta es escribir migraciones legibles para las tablas de abajo: hoy existen, pero nadie puede leer su historia ni reconstruirlas desde el repo paso a paso.

## Con migración

- ts_addresses
- ts_categories
- ts_chat_messages
- ts_conversation_members
- ts_conversations
- ts_inventory_movements
- ts_order_events
- ts_order_items
- ts_orders
- ts_payments
- ts_products
- ts_profiles
- ts_push_subs
- ts_quote_requests
- ts_shipment_events
- ts_shipments
- ts_shipping_zones

## Sin migración

- shop_admins
- shop_categorias
- shop_clientes
- shop_cupones
- shop_direcciones
- shop_pedido_items
- shop_pedidos
- shop_productos
- ts_admin_alerts
- ts_admin_audit
- ts_backup_config
- ts_backup_runs
- ts_bank_accounts
- ts_c807_agencies
- ts_c807_departments
- ts_c807_municipalities
- ts_campaigns
- ts_case_events
- ts_case_messages
- ts_cases
- ts_cash_movements
- ts_cash_sessions
- ts_content
- ts_content_ideas
- ts_content_metrics
- ts_custody
- ts_custody_lines
- ts_customer_notes
- ts_damaged_stock
- ts_delivery_proofs
- ts_delivery_scans
- ts_delivery_slots
- ts_departments
- ts_doc_series
- ts_documents
- ts_dte_log
- ts_fiscal_config
- ts_help_articles
- ts_incident_docs
- ts_incident_events
- ts_incident_items
- ts_incident_messages
- ts_incident_offers
- ts_incidents
- ts_messages
- ts_notifications
- ts_outbound_messages
- ts_package_items
- ts_packages
- ts_payment_info
- ts_phone_verifications
- ts_pickup_points
- ts_pos_customers
- ts_pos_docs
- ts_product_costs
- ts_promo_categories
- ts_promo_products
- ts_promo_redemptions
- ts_promos
- ts_purchase_items
- ts_purchases
- ts_quote_items
- ts_quotes
- ts_referrals
- ts_refund_accounts
- ts_replacements
- ts_requisition_docs
- ts_requisition_events
- ts_requisition_items
- ts_requisition_quotes
- ts_requisitions
- ts_secrets
- ts_settings
- ts_social_stats
- ts_suppliers
- ts_wa_inbox
