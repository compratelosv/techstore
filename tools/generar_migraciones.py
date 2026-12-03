#!/usr/bin/env python
"""Genera las migraciones de las tablas a partir del volcado del esquema.

Lee `db/ESQUEMA-COMPLETO.sql` (que produce `tools/backup_esquema.py`) y escribe
en `supabase/migrations/` un archivo por área funcional con:

  * secuencias
  * tablas            (create table if not exists)
  * claves primarias / únicas / de control (bloque condicional, sin borrar nada)
  * claves foráneas   (archivo aparte, al final)
  * índices           (create index if not exists)
  * RLS + políticas
  * disparadores
  * las funciones que usan esas políticas y disparadores

Es idempotente: se puede correr las veces que haga falta. Si se agregan tablas a
la base, aparecen en el archivo que corresponda.

Uso:
    python tools/generar_migraciones.py            # escribe los archivos
    python tools/generar_migraciones.py --revisar  # solo informa qué generaría

Las tablas se reparten según `DOMINIOS`; una tabla nueva que no esté en ningún
dominio se informa como "sin clasificar" y hay que agregarla a la lista.
"""
import os
import re
import sys
import collections

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
DUMP = os.path.join(RAIZ, "db", "ESQUEMA-COMPLETO.sql")
DESTINO = os.path.join(RAIZ, "supabase", "migrations")
FECHA = "20261203"

DOMINIOS = {
    # el orden de esta lista es el orden de los archivos
    "nucleo_pedidos": ["ts_categories", "ts_products", "ts_profiles", "ts_addresses",
                       "ts_shipping_zones", "ts_orders", "ts_order_items", "ts_payments",
                       "ts_inventory_movements", "ts_order_events", "ts_shipments",
                       "ts_shipment_events", "ts_quote_requests"],
    "operacion_y_seguridad": ["ts_secrets", "ts_settings", "ts_admin_audit", "ts_backup_config",
                              "ts_backup_runs", "ts_help_articles", "ts_customer_notes"],
    "compras_internas": ["ts_departments", "ts_requisitions", "ts_requisition_items",
                         "ts_requisition_quotes", "ts_requisition_docs", "ts_requisition_events",
                         "ts_quotes", "ts_quote_items"],
    "catalogo_y_compras": ["ts_suppliers", "ts_purchases", "ts_purchase_items",
                           "ts_product_costs", "ts_damaged_stock"],
    "incidencias_y_casos": ["ts_incidents", "ts_incident_items", "ts_incident_events",
                            "ts_incident_docs", "ts_incident_messages", "ts_incident_offers",
                            "ts_refund_accounts", "ts_replacements", "ts_admin_alerts",
                            "ts_cases", "ts_case_events", "ts_case_messages"],
    "entrega_y_custodia": ["ts_pickup_points", "ts_delivery_slots", "ts_packages",
                           "ts_package_items", "ts_delivery_scans", "ts_delivery_proofs",
                           "ts_custody", "ts_custody_lines", "ts_documents"],
    "mensajeria": ["ts_messages", "ts_notifications", "ts_wa_inbox", "ts_outbound_messages"],
    "caja_y_promociones": ["ts_cash_sessions", "ts_cash_movements", "ts_bank_accounts",
                           "ts_payment_info", "ts_promos", "ts_promo_products",
                           "ts_promo_categories", "ts_promo_redemptions", "ts_referrals"],
    "fiscal_y_pos": ["ts_fiscal_config", "ts_doc_series", "ts_dte_log", "ts_pos_customers",
                     "ts_pos_docs", "ts_phone_verifications"],
    "marketing": ["ts_campaigns", "ts_content", "ts_content_ideas", "ts_content_metrics",
                  "ts_social_stats"],
    "courier_c807": ["ts_c807_departments", "ts_c807_municipalities", "ts_c807_agencies"],
    "tienda_legado": ["shop_admins", "shop_categorias", "shop_clientes", "shop_cupones",
                      "shop_direcciones", "shop_pedido_items", "shop_pedidos", "shop_productos"],
}
# tablas que ya tienen su create table en migraciones escritas a mano
YA_EN_REPO = {"ts_conversations", "ts_conversation_members", "ts_chat_messages", "ts_push_subs"}


def leer_piezas(ruta):
    """Parte el volcado en sentencias completas (una por elemento)."""
    interes = re.compile(
        r"^(create table|alter table|create (unique )?index|create policy|create trigger"
        r"|create sequence|create or replace function|grant )", re.I)
    piezas, cur = [], []
    for linea in open(ruta, encoding="utf-8").read().splitlines():
        if not cur:
            if not interes.match(linea.strip()):
                continue
            cur = [linea]
        else:
            cur.append(linea)
        if "\n".join(cur).strip().endswith(";"):
            piezas.append("\n".join(cur).strip())
            cur = []
    if cur:
        piezas.append("\n".join(cur))
    return piezas


def clasificar(piezas):
    """Devuelve diccionarios por tabla."""
    tablas, restr, fk, idx, pol, trg, rls = {}, collections.defaultdict(list), \
        collections.defaultdict(list), collections.defaultdict(list), \
        collections.defaultdict(list), collections.defaultdict(list), set()
    funciones, secuencias = {}, []
    for p in piezas:
        m = re.match(r"create table public\.(\w+)", p, re.I)
        if m:
            tablas[m.group(1)] = p
            continue
        m = re.match(r"create or replace function (?:public\.)?(\w+)\s*\(", p, re.I)
        if m:
            funciones[m.group(1)] = p
            continue
        if re.match(r"create sequence", p, re.I):
            secuencias.append(p)
            continue
        m = re.match(r"alter table (?:only )?public\.(\w+) (add constraint|enable row level security)", p, re.I)
        if m:
            if m.group(2).lower() == "add constraint":
                (fk if re.search(r"\bforeign key\b", p, re.I) else restr)[m.group(1)].append(p)
            else:
                rls.add(m.group(1))
            continue
        m = re.match(r"create (?:unique )?index \S+ on public\.(\w+)", p, re.I)
        if m:
            idx[m.group(1)].append(p)
            continue
        m = re.match(r"create policy .*? on (?:public\.)?(\w+)", p, re.I | re.S)
        if m:
            pol[m.group(1)].append(p)
            continue
        m = re.match(r"create trigger .*? on (?:public\.)?(\w+)", p, re.I | re.S)
        if m:
            trg[m.group(1)].append(p)
    return tablas, restr, fk, idx, pol, trg, rls, funciones, secuencias


def idempotente(s):
    s = re.sub(r"^create table public\.", "CREATE TABLE IF NOT EXISTS public.", s.strip(), flags=re.I)
    s = re.sub(r"^create (unique )?index ",
               lambda m: f"CREATE {m.group(1) or ''}INDEX IF NOT EXISTS ", s, flags=re.I)
    return s


def idem_restriccion(s):
    """Solo crea la restricción si falta. No se borra: dropear una PK con FK colgando falla (2BP01)."""
    m = re.search(r"alter table (?:only )?public\.(\w+)\s+add constraint (\w+)", s, re.I | re.S)
    if not m:
        return s
    tabla, nombre = m.group(1), m.group(2)
    cuerpo = re.sub(r"^alter table (?:only )?public\.\w+\s+add constraint (\w+)\s+",
                    f"alter table public.{tabla} add constraint \\1 ", s.strip(), flags=re.I)
    return (f"do $$ begin\n"
            f"  if not exists (select 1 from pg_constraint where conname = '{nombre}'\n"
            f"                 and conrelid = 'public.{tabla}'::regclass) then\n"
            f"    {cuerpo.rstrip().rstrip(';')};\n"
            f"  end if;\n"
            f"end $$;")


def con_drop(s):
    """Políticas y disparadores: se pueden borrar y recrear sin dependencias."""
    m = re.search(r"^create policy \"?([\w]+)\"? on (?:public\.)?(\w+)", s, re.I)
    if m:
        return f'DROP POLICY IF EXISTS "{m.group(1)}" ON public.{m.group(2)};\n' + s
    m = re.search(r"^create trigger (\w+) .*? on (?:public\.)?(\w+)", s, re.I | re.S)
    if m:
        return f"DROP TRIGGER IF EXISTS {m.group(1)} ON public.{m.group(2)};\n" + s
    return s


def funciones_necesarias(texto, funciones, ya_definidas):
    """Funciones citadas que no están definidas todavía (transitivo)."""
    pendientes, vistas = [], set()
    for n in funciones:
        if re.search(r"(?<![\w.])" + re.escape(n) + r"\s*\(", texto):
            pendientes.append(n)
    while pendientes:
        n = pendientes.pop()
        if n in vistas or n in ya_definidas:
            continue
        vistas.add(n)
        for otro in funciones:
            if re.search(r"(?<![\w.])" + re.escape(otro) + r"\s*\(", funciones[n]):
                pendientes.append(otro)
    return vistas


def main():
    solo_informe = "--revisar" in sys.argv
    tablas, restr, fk, idx, pol, trg, rls, funciones, secuencias = clasificar(leer_piezas(DUMP))
    print(f"volcado: {len(tablas)} tablas · {len(funciones)} funciones · {len(secuencias)} secuencias")

    clasificadas = {t for v in DOMINIOS.values() for t in v} | YA_EN_REPO
    sueltas = sorted(set(tablas) - clasificadas)
    if sueltas:
        print(f"⚠ {len(sueltas)} tablas sin dominio asignado (agregarlas a DOMINIOS): {sueltas}")

    escritos = []
    if not solo_informe:
        # secuencias
        ruta = os.path.join(DESTINO, f"{FECHA}_19_secuencias.sql")
        cuerpo = [re.sub(r"^create sequence ", "CREATE SEQUENCE IF NOT EXISTS ", s, flags=re.I)
                  for s in secuencias]
        with open(ruta, "w", encoding="utf-8", newline="\n") as fh:
            fh.write(f"-- SECUENCIAS ({len(secuencias)}) — deben existir antes que las tablas.\n\n"
                     + "\n".join(cuerpo) + "\n")
        escritos.append(ruta)

    for i, (dom, ts) in enumerate(DOMINIOS.items()):
        n = 18 if dom == "nucleo_pedidos" else 20 + (i - 1)
        ts = [t for t in ts if t in tablas]
        if not ts:
            continue
        cuerpo_restr = "\n\n".join(idem_restriccion(s) for t in ts for s in restr[t])
        cuerpo_pol = "\n\n".join(con_drop(s) for t in ts for s in pol[t])
        cuerpo_trg = "\n".join(con_drop(s) for t in ts for s in trg[t])
        fns = funciones_necesarias(cuerpo_pol + "\n" + cuerpo_trg + "\n" + cuerpo_restr,
                                   funciones, YA_EN_REPO)
        fns |= funciones_necesarias("\n".join(funciones[n] for n in fns), funciones, YA_EN_REPO)

        partes = [f"""-- =====================================================================
-- {dom.replace('_', ' ').upper()}  ·  {len(ts)} tablas
-- =====================================================================
-- Generado por `tools/generar_migraciones.py` desde db/ESQUEMA-COMPLETO.sql:
-- el texto es el que devuelve Postgres al describir su propio catálogo.
--
-- Tablas: {', '.join(ts)}
-- Idempotente sin borrar nada (create ... if not exists y bloques condicionales).
-- =====================================================================
"""]
        if fns:
            partes.append("-- ---- funciones que usan estas tablas (RLS y disparadores) ----\n\n"
                          + "\n\n".join(funciones[n] for n in sorted(fns)))
        partes.append("-- ---- tablas ----\n\n" + "\n\n".join(idempotente(tablas[t]) for t in ts))
        if cuerpo_restr:
            partes.append("-- ---- claves primarias, únicas y de control ----\n\n" + cuerpo_restr)
        if fk and dom == "nucleo_pedidos":  # en el núcleo las claves son internas
            cuerpo_fk = "\n\n".join(idem_restriccion(s) for t in ts for s in fk[t])
            partes.append("-- ---- claves foráneas ----\n\n" + cuerpo_fk)
        if any(idx[t] for t in ts):
            partes.append("-- ---- índices ----\n\n"
                          + "\n".join(idempotente(s) for t in ts for s in idx[t]))
        partes.append("-- ---- seguridad por fila ----\n\n"
                      + "\n".join(f"ALTER TABLE public.{t} ENABLE ROW LEVEL SECURITY;" for t in ts))
        if cuerpo_pol:
            partes.append("-- ---- políticas de acceso ----\n\n" + cuerpo_pol)
        if cuerpo_trg:
            partes.append("-- ---- disparadores ----\n\n" + cuerpo_trg)

        ruta = os.path.join(DESTINO, f"{FECHA}_{n}_{dom}.sql")
        if not solo_informe:
            with open(ruta, "w", encoding="utf-8", newline="\n") as fh:
                fh.write("\n\n".join(partes) + "\n")
        escritos.append(ruta)

    # claves foráneas de todo lo que no sea el núcleo
    resto = [t for v in DOMINIOS.values() for t in v
             if t in tablas and v is not DOMINIOS["nucleo_pedidos"]]
    cuerpo = [idem_restriccion(s) for t in resto for s in fk[t]]
    if not solo_informe and cuerpo:
        ruta = os.path.join(DESTINO, f"{FECHA}_31_claves_foraneas.sql")
        with open(ruta, "w", encoding="utf-8", newline="\n") as fh:
            fh.write("-- CLAVES FORÁNEAS del resto de las tablas (al final: hay referencias cruzadas).\n\n"
                     + "\n\n".join(cuerpo) + "\n")
        escritos.append(ruta)

    for r in escritos:
        print(" ", os.path.basename(r), f"{os.path.getsize(r):,} bytes" if not solo_informe else "")
    print(f"{'revisado' if solo_informe else 'escrito'}: {len(escritos)} archivos")


if __name__ == "__main__":
    main()
