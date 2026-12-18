# Estado del proyecto — TechStore SV

> Documento de traspaso. Si abrís una sesión nueva con el agente, **leé esto primero**.
> Última actualización: 2026-12-18

## Limpieza 2026-12-09 (lo viejo fuera)

**Migrado antes de borrar:** nada. Las 8 tablas `shop_*` y las 24 tablas de módulos retirados
estaban **vacías** (única excepción: `ts_content` con 2 filas de prueba, exportadas). El esquema
nuevo es `ts_*` y no había datos productivos en lo viejo.

**Borrado en base (con respaldo JSON en `docs/backup/`)**
- `shop_*` (8): admins, categorias, clientes, cupones, direcciones, pedido_items, pedidos, productos → `shop-legado-2026-12-09.json`.
- Módulos retirados (22): cases/events/messages, requisitions (5), campaigns, content(+ideas+metrics), social_stats, referrals, notifications, push_subs, shipments(+events), custody_lines, damaged_stock, dte_log, quote_requests → `tablas-retiradas-2026-12-09.json`.
- Cotizaciones (2): `ts_quotes`, `ts_quote_items` → `cotizaciones-2026-12-09.json`.
- Funciones muertas: `shop_*`, `ts_case_*`, `ts_req*`, `ts_push_*`, `ts_*referral*`, `ts_dte_demo_mark`, `ts_admin_wipe_quotes`.

**Restaurado tras verificar dependencias** (se habían borrado y funciones vivas las usan):
`ts_shipments`, `ts_shipment_events`, `ts_damaged_stock`, `ts_notifications` — recreadas vacías con
RLS y políticas staff. Seguimiento del cliente (`ts_my_order_tracking`), portal transportista
(`ts_courier_orders`) e incidencias (`ts_admin_incidents`) probados OK después.

**Borrado en el repo (no destructivo: movido a `C:/mysoftware/_archivo/retirados-2026-12-09/`)**
`cotizacion.html`, `requisicion.html`, `cita.html` y `js/quote-print.js`, `req-print.js`,
`requisitions.js`, `support.js`, `marketing.js`, `cita.js`.

**Panel:** menú sin Calendario, Cotizaciones, Requisiciones, Soporte ni grupo Crecimiento.
`HASH_TO_VIEW` solo con vistas vivas; hash viejo (`#quotes`, `#agenda`, `#citas`, `#requisitions`,
`#support`, `#content`) se normaliza a `#pedidos`. Verificado con sesión real: pedidos 12,
inventario 26, clientes 8, ventas 8, incidencias, caja y configuración abren sin errores JS.

**Purga del markup inerte (2026-12-09):** se eliminaron del frontend las 8 secciones
retiradas de `admin.html` (cotizaciones, agenda/citas, requisiciones, soporte, marketing,
editorial, contenido y métricas — 277 líneas) y de `admin.js` el módulo de cotizaciones
(`renderQuotes`/`openQuoteEditor`/`wipeQuotes`), el calendario/agenda, los bloques de
mensajes/reembolsos y sus listeners. `realtime.js` dejó de suscribirse a `ts_messages`.
HTML y JS en el mismo commit. Verificado: `node --check` en todos los módulos y carga del
panel en navegador con 0 errores de consola (módulo ES completo, pantalla de login OK).

## Qué es

Tienda de tecnología en El Salvador (San Salvador / La Libertad) con panel de administración,
punto de venta, entregas propias y facturación. Entorno **de prueba**: los datos que hay
(productos, pedidos, clientes) son fixtures, **no** operación real.

## Infraestructura

| Servicio | Detalle |
|---|---|
| Supabase | proyecto **`techstore`**, ref `hnpjkaiylibjnrqgfiku`, región us-east-1 |
| Cuenta dueña | `compratelo.sv@gmail.com` (Owner). Queda `fractalconstructora` como Owner de respaldo |
| Dominio | **`compratelosv.com`** comprado en Cloudflare (NS `melnicoff`/`maisie`). Apunta a GitHub Pages por A/AAAA + `www` CNAME. HTTPS obligatorio activo. Registrado el 2026-12-07 |
| GitHub (sitio) | org `compratelosv`, repo **`compratelosv.github.io`** → sirve **`https://compratelosv.com/`** (el `compratelosv.github.io` sigue respondiendo) |
| GitHub (código) | repo `techstore` → espejo publicado en `https://compratelosv.github.io/techstore/` |
| Pagos | Wompi SV, **modo prueba** (comercio sin activar) |
| Base | **71 tablas `ts_*`**. Las `shop_*` (tienda vieja) y 24 tablas de módulos retirados se borraron el 2026-12-09 |

### Sitio público (desde el 2026-12-01)

La tienda vive en **la raíz del dominio**, sin `/techstore/`. La fuente de trabajo sigue
siendo `C:\mysoftware\techstore` y se publica con un solo comando:

```bash
cd /c/mysoftware/techstore
python tools/publicar.py "mensaje del cambio"
```

Ese script versiona los assets, sube el repo de trabajo y espeja el mismo árbol en
`compratelosv.github.io`, que es el que sirve GitHub Pages.

**`/techstore/` ya no está publicado** (Pages apagado en ese repo el 2026-12-01). Queda un
`techstore/index.html` en la raíz que desvía a `/`, y un `404.html` que reubica enlaces
viejos del tipo `/techstore/producto.html?sku=…` a su ruta real.

Los enlaces de pago de Wompi se arman con el secreto `SITE_URL`, hoy
`https://compratelosv.github.io`; el respaldo en el código también apunta a la raíz.

La tienda anterior (ropa y skincare), su widget `bot-demo` y sus páginas se retiraron el
2026-12-01; siguen en el historial de Git del repo de la raíz (commit `a9c948e` y previos).


### Credenciales (NUNCA en el repo)

Viven en `C:\Users\Diseño\AppData\Local\hermes\profiles\mysoftware\.env`:

- `SUPABASE_SERVICE_ROLE` (salta RLS; solo backend)
- `SUPABASE_ACCESS_TOKEN` (despliegue de Edge Functions)
- `WOMPI_APP_ID` / `WOMPI_API_SECRET` (OAuth de Wompi)
- `SUPABASE_DB_PASSWORD` — **incorrecta**, no usar; la vía válida es la service_role

## Pagos (Wompi SV) — implementado y probado

Autenticación: OAuth 2.0 client credentials en `https://id.wompi.sv/connect/token`
(`client_id` = App ID, `client_secret` = API Secret, `audience=wompi_api`).

### Edge Functions desplegadas

| Función | JWT | Qué hace |
|---|---|---|
| `wompi-create` | sí | Verifica dueño y estado del pedido, **recalcula el total** desde `ts_order_items`, crea el enlace (`POST /EnlacePago`) y lo registra en `ts_payments` |
| `wompi-webhook` | **no** | Valida header `wompi_hash` (HMAC-SHA256 del body crudo con el API Secret), ignora eventos que no sean `ExitosaAprobada`, evita duplicados y llama `ts_confirm_payment` |

### Frontend

`js/pagos-provider.js` centraliza el cobro. `MODO_PAGO = 'wompi' | 'simulado'`.
Ningún proveedor escribe el estado: la única puerta es `ts_confirm_payment`.

### `ts_confirm_payment`

Acepta tres casos (el resto se rechaza con 42501):
1. staff (`ts_is_staff()`)
2. dueño del pedido cuando `p_provider = 'simulado'`
3. `auth.role() = 'service_role'` cuando `p_provider = 'wompi'` ← agregado para el webhook

### Pruebas ejecutadas (2026-11-27)

- Payload falsificado al webhook → `401 hash inválido`
- Enlace real creado para pedido de $35 → `s.wompi.sv/2533051sDN`
- Webhook firmado → `200 pedido confirmado`; pedido → `pagado`, **stock descontado**, evento auditado
- Reintento idéntico → `200 duplicado` (idempotencia correcta)

### LÍMITES CONFIRMADOS DE WOMPI

- **Máximo $1,000 por enlace de pago.** Un pedido de $1,499 fue rechazado:
  *"El monto máximo por cada enlace o botón de pago es de $1000.00"*.
  Pendiente decidir: Transacción Compra directa / dividir pago / transferencia para montos altos.
- Si `permitirPagoEnCuotasAgricola = true`, hay que enviar `cantidadMaximaCuotas` (usamos `"Tres"`).
- Para cobrar de verdad falta: registrar cuenta de **Banco Agrícola** en Wompi ("Mis Cuentas Bancarias")
  y activar el comercio. Es el único requisito. Persona natural, no exige representante legal.

## Reglas de negocio implementadas

- **Cupones**: el servidor calcula el descuento desde `ts_products.price` (el navegador no puede inflarlo).
  Tope **20% por compra**. Bienvenida 10%, vence a los **30 días** (trigger `trg_promo_welcome_30d`).
  Un WhatsApp verificado = una cuenta.
- **Registro — WhatsApp obligatorio (2026-12-18):** el paso 2 del alta ya no se puede saltar
  (botón "Prefiero agregarlo después" eliminado). El número se verifica ahí mismo con un código OTP
  enviado por WhatsApp; sin confirmarlo no se pasa al paso 3 (crear cuenta). Flujo anónimo de
  pre-registro: tabla `ts_phone_otp` + RPCs `ts_phone_otp_send` / `ts_phone_otp_verify` (emiten un
  token de un solo uso); `ts_handle_new_user` reclama el teléfono al crear la cuenta y marca
  `phone_verified=true`. Código con validez de **3 min** (cronómetro visible; al vencer se bloquea y
  pide reenvío) y, tras **3 fallos seguidos**, bloque de ayuda con WhatsApp de atención (+503 6689 9129);
  el backend frena a los **3 intentos** por código (bloquea el campo y fuerza reenvío).
  Migración: `supabase/migrations/20261218_otp_pre_registro.sql`.
- **Referido como paso 4 + correo no bloqueante (2026-12-18):** el alta tiene 4 pasos: 1) nombres, 2) WhatsApp (OTP obligatorio), 3) correo + contraseña, 4) ¿Alguien te invitó? (Sí/No). El correo ya no bloquea la cuenta (se auto-confirma en `ts_handle_new_user`); se puede verificar y editar después desde la cuenta. En el paso 4, al ingresar el código de una amiga se registra la invitación (`ts_redeem_referral`) y se otorga el cupón **Invitada 10%** (30 días, precio regular, no combinable) vía `ts_grant_referral_coupon`. Migraciones: `20261218_referido_cupon_y_email.sql` y `20261218_email_no_bloqueante.sql`.
- **Vista de cupones del cliente (2026-12-09):** `ts_my_coupons` ya **no** lista los cupones de
  **bienvenida** (se aplican solos en el checkout, sin mostrarse en la cuenta) ni los ya **usados**.
  En la cuenta solo aparecen los asignados por el admin (`kind='cupon'`) o por referidos
  (`kind='referido'`); al gastarse desaparecen de la vista. Se borraron las 9 promos de prueba
  (8 de bienvenida + 1 de disculpa) y se retiró el toast/diálogo que mostraba el cupón de
  bienvenida en `account.js`. Migración: `supabase/migrations/20261209_cupones_perfil.sql`.
- **Entregas**: miércoles y sábado, franjas 9:00–11:30 y 14:00–17:30, ruta Metrocentro → Plaza Merliot.
  Inasistencia: aviso 7:00 a.m., reagenda única, segunda falta = cancelación con cargo 20%.
- **Acta de entrega**: nombre de quien recibe, DUI, foto, **firma en canvas**, conformidad.
  Se guarda en `ts_delivery_proofs` + bucket privado `ts_entregas`. Si el pedido no pasa a
  entregado, el acta se revierte.
- **Escaneo de bultos**: el botón "Entregado" se bloquea hasta completar el escaneo.
  El escaneo se habilita **por usuario** con `ts_profiles.scan_delivery`.
- **Roles**: `admin`, `community_manager`, `cajero`, `transportista`, `cliente`.
  Cajero solo ve POS, Caja y Clientes. Transportista: no entra al panel; su portal es /transporte.
- **Borrado de cuentas**: exige correo exacto, motivo (≥5) y contraseña del admin;
  queda en `ts_admin_audit`.

## Acceso del personal

`staff.html` — página aparte, sin enlaces públicos, `noindex`, sin registro.
Redirige según rol: transportista → `#entregas`, cajero → `#pos`, admin → panel.
Una cuenta de cliente recibe *"Esta cuenta no tiene acceso al panel"* y se le cierra la sesión.

## Cómo desplegar

```bash
# frontend (GitHub Pages)
python tools/stamp_assets.py          # versiona los assets
git add -A && git commit -m "..." && git push

# Edge Functions
export SUPABASE_ACCESS_TOKEN=$(grep '^SUPABASE_ACCESS_TOKEN=' "$ENVF" | cut -d= -f2-)
supabase functions deploy wompi-create wompi-webhook --remote=hnpjkaiylibjnrqgfiku --yes
# el webhook SIEMPRE con --no-verify-jwt
supabase functions deploy wompi-webhook --remote=hnpjkaiylibjnrqgfiku --no-verify-jwt --yes

# secretos
supabase secrets set --env-file <archivo> --remote=hnpjkaiylibjnrqgfiku --yes
```

Notas del entorno: el CLI no necesita Docker para desplegar; en modo agente exige `--yes`.
Los archivos temporales para `node` deben ir en ruta nativa (`C:/...`), no en `/tmp`.

## Respaldo

- Datos: `C:\mysoftware\backups\techstore_2026-11-25\` — 69 tablas, 740 filas, exportadas por PostgREST
  con la service_role.
- **Falta el esquema** (DDL de tablas, funciones, triggers y políticas). Sin él, restaurar es incompleto.

## Flujo de confirmación de entrega por WhatsApp — BD + backend + frontend (2026-12-17)

Confirmación de asistencia del cliente el día de entrega, con reagenda obligatoria y regla de salida del transportista.

**Regla de negocio (congelada):** a la hora fija (7 a.m. mañana / 12 m. tarde) el sistema envía a cada cliente de la jornada un mensaje con dos botones. Si **al menos 1 confirma** que llegará → el transportista **sale**. Si **ninguno contesta** → **NO sale** esa jornada. "No podré asistir" obliga a reagendar al siguiente día de entrega con cupo.

**Implementado y verificado en la BD (`techstore`):**
- `ts_orders.client_confirm` (`confirmado`/`no_asiste`/null) + `client_confirmed_at` + CHECK.
- `ts_client_confirm(order_id, respuesta)` — registra la respuesta (llamada solo por el webhook).
- `ts_reschedule_from_wa(order_id, slot_id)` — reagenda, libera el slot viejo, reserva el nuevo, `reschedule_count+1`, resetea `client_confirm`.
- `ts_slots_reagenda_wa(order_id)` — próximos 8 slots con cupo del mismo punto (solo miércoles/sábado).
- `ts_jornada_resumen(courier, fecha, bloque)` — total/confirmados/no_asisten/sin_responder + `decision` (`sale` si ≥1 confirmado, si no `no_sale`). Valida `auth.uid()` = courier o staff.
- `ts_wa_confirmaciones(bloque)` — envía la confirmación solo a pedidos `listo`/`en_ruta` con escaneo de fase `carga` hecho (transportista ya registró su jornada), dedupe diario por `template='confirmacion'`.
- Cron `wa-confirmar-manana` (`0 13 * * *`, 7 a.m. SV) y `wa-confirmar-tarde` (`0 18 * * *`, 12 m. SV).
- **Seguridad:** revocado `EXECUTE` público de las RPC de WhatsApp (solo `service_role`); `ts_jornada_resumen` solo `authenticated`+staff.

**Backend (desplegado 2026-12-17):**
- `wa-avisos` evento `confirmacion` → mensaje interactivo con botones `conf_<id>` / `reag_<id>` (fallback texto libre numerado).
- `wa-webhook` → procesa `button_reply` (confirmo / reagendar), `list_reply` (elige horario) y texto `1`/`2`/`N` de fallback. Confirma con `ts_client_confirm`, reagenda con `ts_slots_reagenda_wa` + `ts_reschedule_from_wa`.
- 2º mensaje "ya va en camino de la mano de Repartidor #1" = evento `en_camino` ya existente (al salir de verdad).

**Frontend (desplegado 2026-12-17):**
- `ts_courier_route` y `ts_courier_stop` exponen `client_confirm` / `client_confirmed_at` (migraciones `20261217_confirmacion_route` y `_stop`).
- `transporte/portal.js` (v=14): pill por pedido (✓ Confirmó / ✗ No asiste / … Sin responder), estado en el detalle de la parada, y banner de jornada con `ts_jornada_resumen` (bloque actual mañana/tarde) → «🟢 SALIR a repartir» / «🔴 NO salir».

**Commits:** `92d3a25` (BD + edge functions), `2556c44` (Fase 3 frontend), `5eda67a` (sync wa-factura), `18ae458` (fix teléfono). Publicado a producción.

**Prueba en vivo 2026-12-18 (verificada punta a punta en WhatsApp):**
- **Confirmación:** botón «Confirmo que llegaré» → `client_confirm = confirmado`; `ts_jornada_resumen` → `decision = sale` con 1 confirmado. ✅
- **Reagenda:** botón «No podré asistir» → `client_confirm = no_asiste` + lista de horarios → selección → `reschedule_count = 1`, slot 19-dic 09:00 → 09:30 (cupo transferido), evento «Reagendado por WhatsApp». ✅
- **Bug corregido en el camino:** el webhook recibía el teléfono con prefijo E.164 (`50376527809`) pero la BD guarda el local (`76527809`); `pedidoPendienteReagenda`/`pedidoDelDia` no encontraban el pedido y la selección de horario fallaba en silencio. Fix: `telLocal()` + búsqueda directa por `ts_orders.customer_phone` (evita los 6 perfiles de prueba con el mismo teléfono). `wa-webhook` re-desplegado.

**Reset a cero 2026-12-18 (autorizado por Leo):** sistema limpiado — pedidos, clientes (8 perfiles + sus `auth.users`), productos (27), promos, mensajes WhatsApp/chat, verificaciones y caja, todo a cero. Conservados: 6 empleados, configuración (categorías, puntos de entrega, `ts_secrets`, series fiscales) y grilla de slots (792, `booked=0`). Respaldo previo en `C:\mysoftware\backups\compratelosv-reset-2026-12-18.json`. Queda 1 `auth.user` huérfano preexistente (`fractalconstructora.sv@gmail.com`, cuenta de Leo, sin perfil).

## Pendientes

> ✅ **Seguridad (RESUELTO 2026-12-18):** el sitio público ya **no** expone directorios internos. Se añadió `.gitattributes` con `export-ignore` para `/docs/**`, `/supabase/**`, `/db/**`, `/tools/**`, `/serve.mjs`, `/README.md`, `/package.json`, `/package-lock.json` y `/.gitignore`; el `git archive` de `tools/publicar.py` los respeta. Verificado en producción: `docs/`, `db/`, `tools/`, `package.json`, `README.md` y `supabase/migrations/…` devuelven **404**. ⚠️ Residual (bajo): el historial de Git del repo público `compratelosv.github.io` conserva los archivos viejos (sin secretos ni datos de clientes, solo DDL/código interno); borrarlos del historial exige reescribirlo con force-push, pendiente de autorización.

1. Registrar cuenta bancaria en Wompi y activar el comercio (bloquea cobrar de verdad).
2. Decidir cómo cobrar montos > $1,000.
3. Backup del **esquema** en `.sql`.
4. Purga reproducible de los datos de prueba antes de abrir.
5. Visor + PDF del acta de entrega.
6. Módulo de Finanzas (margen por producto) y conciliación de pagos.
7. Plantilla de correo de confirmación en español.
8. Dominio propio (hoy `compratelosv.github.io/techstore`).
   **Dónde comprar (verificado 2026-11-27):** el `.sv` se registra **directo en SVNet**
   (`svnet.sv`, tel. 2249-2300, info@svnet.org.sv) — forma B-1 + pago por Pagadito o depósito.
   Precios SVNet: `.com.sv` $25/$45/$65/$100 (1/2/3/5 años); `.sv` $50/$90/$130/$200.
   Los revendedores cobran 3-5x: Nominus $82.99 (.com.sv) y $112.99 (.sv), Regery $99.99,
   101Domain $125.99, thexyz $257.95.
   **Disponibilidad:** `compratelo.sv`, `compratelo.com.sv` y `compratelosv.com.sv` no resuelven
   (probablemente libres; `.sv` no tiene whois público). **`compratelosv.com` está LIBRE**
   (confirmado por RDAP de Verisign); **`compratelo.com` está OCUPADO** por un tercero (expira 2027-09-01).
   Al registrar, actualizar en cascada: `SITE_URL` de la Edge Function de Wompi, Redirect URLs
   de Supabase (hoy apuntan a `compratelosv.github.io`), y CNAME de GitHub Pages.
9. Decidir identidad: "TechStore · tecnología" vs catálogo multirubro.
10. `🐴` en el `<title>` de todas las páginas (lo inyecta `js/core.js`).

## C807 (Xpress) — en curso

Análisis y diseño completo en `docs/INTEGRACION-C807.md`. Estado al 2026-11-30:

### Verificado en la base (aplicado y probado)

- Migración `db/009_c807_shipping.sql`: tablas `ts_shipments`, `ts_shipment_events`,
  catálogos `ts_c807_*`, `delivery_method` + `cod_amount` en pedidos, RLS e índices.
- Migración `db/010_confirm_payment_cod.sql`: `ts_confirm_payment` acepta `service_role`
  también para `contra_entrega` (antes solo `wompi`).
- Bucket privado `ts_guias` creado para las etiquetas PDF.
- **Pruebas ejecutadas (service_role):** registrar guía → pedido `listo`; evento 14 →
  `en_ruta`; 15 → `entregado` con POD; reintento → `duplicado`; 16 posterior a la
  entrega se registra sin pisar el estado; guía desconocida → `ignorado`;
  cobro contra entrega de $1,499 → pedido pagado, stock 5→4, `ts_payments`
  `contra_entrega` y movimiento de inventario.

### Bugs corregidos durante la prueba

1. `ON CONFLICT (guia)` no matcheaba porque el índice es parcial.
2. Casteo a `ts_order_status` (enum) faltante.
3. Reintentos sin fecha no eran idempotentes (`now()` cambiaba la clave).
4. Un evento posterior borraba el estado "entregado".
5. `ts_ship_for_order` no dejaba consultar a `service_role`.

### Estado de las piezas

- **Credenciales de C807.** El método de autenticación ya se conoce
  (Basic → `admin.php/sesion/get_token` → Bearer 24 h) y está implementado,
  pero las credenciales del portal son rechazadas con *código 2 — Acceso denegado*.
  Sin ellas no se pueden importar catálogos ni crear guías reales.
- **Edge Functions desplegadas** (`c807-catalogs`, `c807-create`, `c807-webhook`,
  `c807-sync`), con secretos `C807_USUARIO`, `C807_CLAVE` y `C807_WEBHOOK_TOKEN`.
  El webhook corre sin JWT (C807 no lo envía) y se protege con `x-token`.
  Probado: sin token → 401; guía conocida → aplica el evento; guía desconocida → ignorada.
- **Interfaz lista y verificada en navegador**: bloque "Envío · C807" en la ficha del
  pedido (formulario de guía con catálogos, resumen con estado/POD, etiqueta PDF,
  botón de WhatsApp con el enlace de rastreo) y `rastreo.html` público con línea
  de tiempo (probado en móvil 390×844 y en el sitio publicado).
- **Pendiente**: al importar catálogos o crear guías, la API responde
  *código 2 — Acceso denegado*. Todo el camino está construido y probado hasta
  ese punto; falta que C807 entregue credenciales de API válidas.

## Cadena de custodia (2026-12-02)

Modelo aplicado en la base (`supabase/migrations/20261202_custodia_y_actas.sql`).
Todavía **no hay pantalla**: es la base sobre la que se monta el reporte por fases.

- `ts_custody` — un acta por cada paso de mano: fase, áreas, quién entrega y quién
  recibe, condición (`conforme` / `con_reserva`), firma con nombre y DUI, fotos.
- `ts_custody_lines` — qué ítems iban en el acta y en qué condición cada uno.
- `ts_incident_items` — varios productos afectados dentro del mismo caso, con
  gravedad y opciones por producto.
- `ts_incidents` suma `phase`, `custody_id`, `area_responsable` y `offer_approved`.
- Regla implementada: recepción **con reserva** abre 4 h para reportar daño no
  visible (trigger `ts_custody_reserve_trg`, verificado: firmada 12:43 → vence 16:43).
- Fases: `ingreso_bodega` · `bodega_interna` · `entrega_transportista` · `en_ruta` ·
  `entrega_cliente`. La fase del caso debe salir del acta vigente, no del reportante.
- **Firma en el escáner** (`admin.js`): al escanear el paquete en bodega se abre el
  acta bodega → transporte (conforme / con reserva, quién recibe, DUI, observación);
  al entregar se registra sola el acta `entrega_cliente` con el DUI y la firma que
  ya captura el acta de entrega.
- **Aviso de contingencias en la ficha del transportista**: `ts_courier_open_incidents()`
  devuelve solo los casos abiertos de sus pedidos (la tabla no se abre al rol). La
  ficha pinta banda naranja con producto y gravedad, y **oculta el botón de escanear**
  mientras haya un caso sin resolver.
- **Reporte con varios productos**: el transportista marca varios productos de la
  ficha y envía **un solo reporte** (`ts_incident_create_group`, comparten `group_id`);
  cada producto conserva su propio descuento. El reporte **ya no manda al cliente a
  decidir**: cae en Gerencia y vuelve a la lista con el aviso. El formulario suma
  *Tipo de daño* (golpe, rayón, mojado, no enciende, pieza faltante, presentación).
- **Corregido**: la unicidad de `order_item_id` era total, así que una línea con
  contingencia resuelta no podía volver a reportarse nunca. Ahora es índice parcial
  (`status not in ('resuelto','anulado')`): hay historial, pero solo un caso vivo.
- **Bandeja de Gerencia agrupada**: los productos de un mismo reporte se muestran en
  una sola tarjeta («BackupBox 2TB y 1 más») con la lista de productos, el monto en
  juego sumado y un solo juego de botones que actúa sobre todos
  («Enviar al cliente (2)», «Aprobar (2)»). Los KPI cuentan reportes, no casos sueltos.
  La ficha suma el panel **Productos del mismo reporte** con acceso a cada uno.
  Verificado inyectando datos en el panel publicado: 3 casos → 2 tarjetas.

### Fase automática y oferta editable (2026-12-02)

- **La fase la pone el sistema**: al crear el caso, `ts_incident_create` lee el acta
  más reciente del pedido y copia `phase`, `custody_id` y `area_responsable`
  (el área que acaba de recibir es la que responde). Sin actas todavía, se deduce del
  estado del pedido: `en_ruta` → transporte; cualquier otro → bodega interna.
  El reportante ya no elige la fase: solo reporta.
- **La ficha muestra** Fase y Responsable, y la tarjeta de la bandeja lleva la línea
  `📍 Entrega al transportista · responde: transporte`.
- **Oferta editable**: `ts_incident_offer(p_id, p_options jsonb default null)`. El gerente
  destilda lo que no quiere ofrecer y cambia el descuento (%, monto) en la misma ficha;
  al enviar, esa lista reemplaza la calculada y el descuento ajustado manda también en
  `ts_incidents` (`discount_pct` / `discount_amount`). Sin `p_options` todo sigue igual.
- **Consulta de Gerencia**: `ts_admin_incidents` ahora devuelve `group_id`, `phase` y
  `area_responsable`, así el panel no hace consultas extra.
- **Verificado**: prueba transaccional con acta `entrega_transportista` → los dos casos
  quedaron con fase `entrega_transportista`, área `transporte` y `custody_id`; el CEO
  aprobó y envió una oferta editada a **15% / $13.35** → `discount_pct 15`,
  `discount_amount 13.35`, 2 opciones guardadas (`Quedatelo con 15%`). Datos de prueba
  revertidos: 3 incidencias (todas resueltas), 0 actas.
  En el navegador, con la capa de datos simulada: 3 opciones renderizadas, caja de
  descuento editable, destildar una opción → se enviaron 2, etiqueta reescrita a 15%.

### Dos defectos encontrados y corregidos (2026-12-02)

1. **La oferta no generaba el enlace del cliente.** La versión nueva de
   `ts_incident_offer` guardaba la oferta en `ts_incidents.offer_snapshot` pero no creaba
   la fila en `ts_incident_offers`, que es justo la que lee `ts_incident_public(token)`.
   Resultado: «Enlace no válido» al abrir el link. Ahora inserta la fila y devuelve
   `token` en la respuesta.
2. **`ts_incident_decide` estaba duplicada y era ambigua.** Convivían dos versiones
   (`uuid, text` para el cliente por token y `uuid, text, text` para la cuenta) y la
   segunda tenía `p_pago` con DEFAULT, así que una llamada con dos argumentos fallaba con
   `function ts_incident_decide(uuid, text) is not unique`. Se recreó sin DEFAULT:
   2 argumentos → versión por token, 3 → versión por id.
   Verificado después: el cliente abrió el enlace (rol `anon`), vio las 2 opciones con la
   etiqueta editada y decidió `descuento` → caso `resuelto`, `discount_pct 15.00`,
   `discount_amount 13.35`.
---

## Chat interno y con clientes (en tiempo real) — 2026-12-02

**Qué es.** Una sola bandeja (`chat.html`) para todo: canales de área, conversaciones
de pedido con el cliente y (previsto) directos entre personas. Sirve tanto al personal
como al cliente; lo que ve cada uno lo decide RLS, no el frontend.

**Tablas**
- `ts_conversations` — `kind` (`area` / `directo` / `pedido`), `title`, `area`,
  `order_id`, `last_message_at`, `archived_at`.
- `ts_conversation_members` — quién participa y `last_read_at` (de ahí salen los no leídos).
- `ts_chat_messages` — autor, `body`, `kind` (`texto`/`foto`/`sistema`), adjunto,
  `reply_to`, `edited_at`, `deleted_at`.

**Índices únicos parciales**: un solo canal por área (`kind='area'`) y una sola
conversación por pedido (`kind='pedido'`).

**Canales automáticos** (`ts_chat_bootstrap`): `gerencia` (admin; ve todos),
`bodega` (operador), `transporte` (transportista), `ventas` (cajero, vendedor).
Si entra un `cliente`, se le abre una conversación por cada pedido suyo no cancelado
(últimos 5) y se suma el transportista asignado.

**RPCs**: `ts_chat_bootstrap()`, `ts_chat_list()`, `ts_chat_messages(conv, before, limit)`,
`ts_chat_send(conv, body, kind, path, reply)`, `ts_chat_read(conv)`,
`ts_chat_open_order(order)`.

**Tiempo real**: `ts_chat_messages`, `ts_conversations` y `ts_conversation_members`
publicadas en `supabase_realtime`. El cliente se suscribe con filtro
`conversation_id=eq.<id>`, así solo baja lo de la conversación abierta; la presencia
(`track()`) da el «N en línea». Si el canal falla, el hilo se refresca cada 10 s y la
lista cada 25 s.

**Permisos verificados** (simulación con claims reales, dentro de una transacción):
- bodega ve 1 canal; gerencia ve los 4;
- ventas intentando escribir en bodega → *No participás de esa conversación*;
- cliente ve solo `Pedido TEC-001075`, y gerencia lo ve con sus mensajes;
- no leídos: 1 antes de abrir, 0 después de abrir.

**Interfaz probada** con capa de datos simulada: 4 conversaciones con icono por área
(📦 🧾 🛵 🏛️), badges 2 y 1, burbujas propias a la derecha y ajenas a la izquierda,
separador de fecha, envío que limpia el campo y actualiza la lista, y en móvil
(390×844) la lista y el hilo se alternan con «←».

**Dos defectos de CSS encontrados al mirar la captura**
1. El aviso «Elegí una conversación» seguía ocupando media pantalla: mis clases
   `display:flex/grid` anulaban el atributo `hidden`. Corregido con `[hidden]{display:none!important}`.
2. Las burbujas se estiraban a todo el ancho (el contenedor flex tenía `align-items:stretch`).
   Corregido con `align-items:flex-start`; anchos medidos después: 202/312/191 px en 858.

**Límite conocido**: tiempo real = app abierta. Con el teléfono bloqueado no suena nada;
para eso hace falta push (PWA + service worker) o WhatsApp (sigue bloqueado por Meta).

**Pendiente**: adjuntos desde la interfaz, directos entre personas (el tipo `directo`
existe y la UI lo pinta, pero falta el botón para abrirlos), y notificaciones push.

**Actualización 2026-12-17 — chat como widget flotante (estilo Messenger):** el chat dejó
de ser una página del menú lateral. Ahora es un widget flotante (burbuja + panel
deslizante) montado en `admin.html`, `pos.html` y `transporte/index.html`; el hilo se
carga en un iframe a `chat.html?embed=1`, reusando todo el chat existente (tiempo real,
fotos, directos, push). Archivos nuevos `css/chat-float.css` y `js/chat-float.js` (expone
`window.TSChatFloat` con `open()` y `openConversation(order)` para los botones «Escribir al
cliente» del panel y «Chat tienda» de transporte). Solo se monta para personal
(`role !== 'cliente'`); el cliente conserva su página. El badge de la burbuja suma los
no-leídos de `ts_chat_list()`. Verificado E2E con sesión real de operador: monta, abre,
carga el chat embebido (✕ cierra por `postMessage`), `openConversation` apunta al pedido,
0 errores de consola.

---

## Chat: fotos adjuntas y chats directos — 2026-12-02

**Fotos.** Bucket privado `chat` (8 MB por archivo, solo jpg/png/webp/heic). La carpeta
es el id de la conversación: `chat/<conversation_id>/<uuid>.jpg`. Las políticas de
`storage.objects` usan `ts_is_member(ts_chat_folder_conv(name))`, así que solo los
participantes de ese hilo pueden subir o leer; el dueño puede borrar lo suyo.
En pantalla se resuelven con `createSignedUrls` (1 h) porque el bucket no es público.
Botón 📷 en la barra de escribir, con `capture="environment"` para que en el teléfono
abra la cámara directamente.

**Chats directos.** `ts_chat_open_direct(p_user)` con clave determinista
`dm_key = least(id1,id2):greatest(id1,id2)` e índice único parcial: una sola conversación
por pareja, sin importar quién la abra. Solo el personal abre directos; los clientes
siguen hablando por su pedido. El botón ＋ lista los compañeros (`ts_chat_contactos`).

**Verificado con claims reales (transacción revertida)**
- misma pareja, dos llamadas → **un solo hilo**; abriéndolo en sentido inverso →
  el mismo hilo; otra pareja → hilo aparte;
- un cliente intentando abrir un directo → *Solo el personal abre chats directos*;
- un miembro sube foto a su hilo ✔ / alguien ajeno → *new row violates row-level
  security policy for table "objects"*.

**Defecto real encontrado en mi propio SQL**: la primera versión de
`ts_chat_open_direct` buscaba el hilo con `group by … having count(*) = 2`, pero al
unir miembros por conversación el conteo daba 1, así que **creaba un hilo nuevo en cada
llamada**. Se sustituyó por `dm_key` + índice único.

**Interfaz verificada con datos simulados**: burbuja de foto con imagen cargada
(320×220, burbuja 333 px), vista previa «📷 Foto» en la lista, diálogo ＋ con los
compañeros y su rol, y al elegir uno se abre el hilo correcto. En móvil (390×844) no
hay desborde horizontal y la foto se ve completa.

**Ajustes de móvil tras mirar la captura**: el *placeholder* del campo de escribir se
cortaba porque el texto era largo para 227 px; ahora dice «Escribí un mensaje…» y la
ayuda de teclas pasó al `title`.

**Pendiente**: notificaciones push (para que suene con la app cerrada) y borrar/editar
mensajes desde la interfaz (la base ya lo permite: `deleted_at` y edición propia dentro
de 15 minutos).

### Avisos push: suena aunque el chat esté cerrado — 2026-12-02

Piezas:

1. **`sw.js`** (raíz del sitio) — recibe el aviso y lo muestra; al tocarlo abre `chat.html`
   (reusa la pestaña si ya está abierta).
2. **Botón 🔔 Avisarme** en la cabecera del chat: pide permiso, se suscribe con la clave
   VAPID y guarda la suscripción en `ts_push_subs` (`ts_push_save`). Si ya estaba activo,
   el mismo botón la desactiva (`ts_push_borrar` / `unsubscribe`).
3. **Tabla `ts_push_subs`** con RLS por dueño (endpoint único, un registro por navegador).
4. **Disparador** `trg_push_msg` en `ts_chat_messages`: cada mensaje nuevo llama por
   `pg_net` a la Edge Function `push-send` con el secreto compartido. Va dentro de un
   `begin … exception when others then null`, así **un fallo de aviso nunca frena el mensaje**.
5. **Edge Function `push-send`** (`verify_jwt = false`, se autentica con `x-push-secret`
   contra `ts_secrets`): busca el mensaje, el autor, los demás miembros del hilo y sus
   suscripciones, y envía con `web-push` y las claves VAPID. Borra las suscripciones
   muertas (404/410) y guarda el último error de las demás.

**Prueba de punta a punta (real, no simulada)**
- función con secreto incorrecto o ausente → **401**; sin `message_id` → *falta message_id*;
  con id inexistente → *mensaje no válido*;
- suscripción real del navegador guardada → inserté un mensaje de otro usuario →
  `net._http_response` = `{"sent":1,"failed":0,"destinatarios":1}` y el service worker
  mostró la notificación: **«Agente de ventas · Bodega :: Probando el aviso: revisá la caja 4»**;
- con un endpoint falso → `{"sent":0,"failed":1}` (no rompe nada).

Datos de la prueba borrados después (`conversaciones=0, mensajes=0, suscripciones=0`).

**Límites honestos**: en iPhone los avisos web solo funcionan si la tienda se agrega a la
pantalla de inicio (iOS 16.4+); en Android/Chrome funcionan directo. Las claves VAPID
están en `ts_secrets` (nunca en el repo) y son de este proyecto: si se regeneran, hay que
volver a activar los avisos en cada teléfono.

---

## Respaldo del esquema (2026-12-02)

Al revisar el estado apareció un hueco: la base tiene **93 tablas y solo 17 estaban
escritas en un archivo de migración**. Las otras 76 se crearon directo en Supabase, así
que no había forma de reconstruirlas desde el repo.

- `tools/backup_esquema.py` lee el DDL que arma Postgres (tabla interna `ts_schema_dump`)
  por PostgREST con la service role, en páginas, y escribe `db/ESQUEMA-COMPLETO.sql`.
- El archivo lleva **20 secuencias, 93 tablas, 353 restricciones, 89 índices, 93 tablas con
  RLS, 148 políticas, 17 disparadores, 226 funciones y 313 permisos** (2486 líneas,
  476 KB). El orden permite aplicarlo de corrido.
- Bug del propio respaldo, corregido: la primera versión no incluía las **secuencias**,
  así que los `default nextval(...)` habrían fallado al reconstruir.
- Revisado antes de publicarlo: no contiene claves ni tokens (solo nombres de columnas y
  de parámetros).
- `db/COBERTURA-MIGRACIONES.md` lista qué tablas tienen migración y cuáles no.

**Pendiente aquí**: probar la reconstrucción real en un proyecto vacío (hoy está
verificado contra los catálogos de Postgres: 93/93 tablas, 148/148 políticas,
226/226 funciones, 17/17 disparadores). Y escribir migraciones legibles para las 76.

---

## Acta de entrega imprimible (2026-12-03)

`acta.html?order=<id>` muestra el acta completa del pedido y se guarda como PDF con el
botón **🖨️ Guardar PDF** (diálogo de impresión del teléfono o la computadora).

Lleva: cliente (nombre, DUI, teléfono, correo), entrega, forma de pago, productos con
cantidades y precios, totales, la **cadena de custodia** paso por paso con quién firmó,
y las **firmas y fotos** de la prueba de entrega con enlaces firmados de una hora.

- Entradas: botón **📄 Acta de entrega** en la ficha del pedido del panel y en "Mis
  pedidos" de la cuenta, solo cuando el pedido está entregado.
- Verificado con datos simulados: 3 productos, subtotales y total correctos, 2 pasos de
  custodia, sello "Entregado", y en vista de impresión la barra desaparece y queda una
  sola columna.

### Hueco de permisos encontrado y cerrado

El bucket `ts_entregas` tenía las políticas mirando **solo el bucket**: cualquier usuario
con sesión podía leer cualquier firma o foto si conocía la ruta, y cualquiera podía subir
archivos. Ahora `ts_puede_ver_entrega()` y `ts_puede_subir_entrega()` (SECURITY DEFINER,
porque el RLS de `ts_orders` esconde los pedidos ya entregados) limitan el acceso a
personal, al cliente dueño y al transportista de ese pedido.

Comprobado sobre los 11 archivos reales del bucket:

| Quién | Archivos que ve |
|---|---|
| Admin / personal | 11 ✔ |
| Transportista asignado | 11 ✔ |
| Cliente A (5 pedidos) | 9 ✔ |
| Cliente B (2 pedidos) | 2 ✔ |
| Usuario con sesión ajeno | 0 ✔ |

Y un cliente intentando subir a un pedido ajeno recibe **42501 (rechazado)**.
Migración: `supabase/migrations/20261203_acta_entrega.sql`.

---

## WhatsApp: bandeja y diagnóstico de la conexión (2026-12-03)

### Lo que se sumó

- **Bandeja** (`wa.html`, en el menú del panel como 💬 WhatsApp): conversaciones agrupadas
  por número, mensajes entrantes y salientes en orden, contador de no leídos, marcas
  ✓/✓✓/⚠ según el estado que devuelve Meta, buscador y caja para responder.
  Si la conversación está enlazada a un pedido, aparecen los botones de plantilla
  (pedido confirmado, listo, recordatorio, documento) y el enlace al acta.
- **Función `wa-send`**: nueva plantilla `libre` para responder a mano sin pedido
  (valida texto vacío y límite de 1000 caracteres) y nuevo modo `estado` que consulta el
  número en Meta **sin enviar nada**.
- **Panel → Configuración → Redes y APIs**: la tarjeta de WhatsApp ahora guarda los cuatro
  valores (token, Phone Number ID, token del webhook, App Secret), muestra la URL del
  webhook con botón de copiar, lista las plantillas que faltan crear en Meta y tiene
  **Probar conexión**.
- **Webhook**: ahora valida la firma `X-Hub-Signature-256` con el App Secret (comparación en
  tiempo constante). Si el App Secret no está guardado sigue aceptando, pero avisa en el
  registro: se cierra solo cuando se carga el dato.

### Comprobado de verdad

| Prueba | Resultado |
|---|---|
| Webhook, verificación de Meta (`GET` con token correcto) | devuelve el reto ✔ |
| Webhook, `GET` con token equivocado | 403 ✔ |
| Webhook, `POST` sin firma | 401 ✔ |
| Webhook, `POST` con firma incorrecta | 401 ✔ |
| Webhook, `POST` con firma correcta | 200 ✔ |
| Bandeja con datos simulados (escritorio y teléfono) | lista, hilo, marcas, envío y plantillas ✔ |
| Tarjeta del panel | 4 valores, URL, plantillas, botón copiar y probar ✔ |

### El bloqueo real

Consultado contra la API de Meta con las credenciales guardadas:

- **Phone Number ID** ya cargado: `1406862759186011`.
- **El token está vencido** desde el 1 de diciembre, 18:00 (Pacífico). Meta responde
  **190 / Session has expired**. Era un token temporal de 24 h.
- Nunca se cargaron el **token del webhook** ni el **App Secret**.

Falta un solo dato para que funcione: un **token permanente**, generado con un usuario del
sistema en Meta (permiso `whatsapp_business_messaging`). Guía completa en
`docs/WHATSAPP-CONECTAR.md`.

**Actualización 2026-12-16 — conexión operativa, banner = falsa alarma:** verificado contra la
API de Meta con las credenciales de `ts_secrets`: número `+503 6689 9129` ("Compratelosv"),
estado `CONNECTED`, `code_verification_status: VERIFIED`, calidad `GREEN`. El banner naranja
"Faltan las credenciales de Meta" en `wa.html` lo disparaba **un solo** mensaje viejo del
2026-12-01 (`template: prueba`, estado `sin_configurar`, anterior a cargar el token) que nunca se
limpió; borrado y verificado (0 pendientes). Pendiente opcional (no bloquea): `whatsapp_app_secret`
(firma del webhook) y aprobar la plantilla `otp_verificacion` en Meta (el OTP funciona igual por
texto libre).

---

## Migraciones de las tablas (2026-12-03)

Antes: 93 tablas en la base, 17 con archivo, 76 solo en Supabase — y de las 13 tablas
centrales (catálogo, pedidos, pagos, envíos) no existía ni el `create table`, solo cambios
sueltos (`alter table ... add column`).

Ahora: **93 de 93 tablas tienen `create table`**, con sus restricciones, índices, RLS,
políticas y disparadores.

| | En la base | En el repositorio |
|---|---|---|
| Tablas | 93 | 93 |
| Claves foráneas | 129 | 129 |
| Políticas | 148 | 148 |
| Disparadores | 17 | 17 |
| Secuencias | 20 | 20 |
| Funciones | 227 | 72 |

Archivos: `supabase/migrations/20261203_18` a `20261203_31` (14 archivos, ~135 KB). Se
generan con `python tools/generar_migraciones.py` a partir de `db/ESQUEMA-COMPLETO.sql`; no
se escribieron a mano, así que dicen exactamente lo que dice la base.

Son idempotentes y no borran nada: `create table if not exists`, `create index if not
exists` y bloques `do $$ ... if not exists (pg_constraint)`. Se comprobó contra la base real
que el patrón funciona (dropear una clave primaria con claves foráneas colgando falla con
`2BP01`, por eso el bloque condicional en vez de `drop`).

Pendiente: **155 funciones** sin archivo propio (RPC del panel, del punto de venta y de las
alertas) y probar la reconstrucción completa sobre una base vacía.

## Panel de punto de venta independiente (2026-12-03)

Se separó el punto de venta del panel monolítico. El POS vivía dentro de `admin.html` (sección
`view-pos`) con su lógica en `admin.js`, mientras en `js/pos.js` había una segunda
implementación (módulo, 970 líneas) que **ninguna página cargaba**.

Ahora existe **`pos.html`**: pantalla completa, sin menú, pensada para el teléfono del mostrador.

- `pos.html` — maqueta del POS (extraída de `admin.html`) + barra superior con **estado de caja
  siempre visible** + visor de escaneo + modal de caja.
- `js/pos-page.js` — arranque: exige sesión, comprueba rol de mostrador
  (`admin`, `cajero`, `vendedor`, `operador`), monta `initPos()` de `js/pos.js` con las
  dependencias de `core.js` y maneja la caja (`ts_cash_open`, `ts_cash_close`,
  `ts_cash_movement`, `ts_cash_current`).
- `css/pos.css` — móvil primero: una columna bajo 820 px, barra fija, botones de 46 px.

El POS no cobra sin caja abierta (`ts_place_order` necesita sesión de caja para arquear el
efectivo), por eso abrir y cerrar caja están en la barra y no en un menú.

Verificado en navegador con Supabase simulado (390×844): 50 ids que `pos.js` requiere,
todos presentes; producto agregado al ticket con cantidad y subtotal; abrir caja con fondo
$20.00; cierre con conteo $40.50 → "cuadra exacto".

Pendiente de este frente: quitar la sección `view-pos` y `renderPos` de `admin.js` (código
duplicado que ya no se usa) y construir los demás paneles (bodega, logística, casos).

## El personal ya no tiene perfil de comprador (2026-12-03)

Problema reportado: al entrar con la cuenta de cajera, además de su panel aparecía el menú de
compra como si fuera clienta (carrito, "Mi cuenta", pedidos).

Causa: `cuenta.html` trataba a **cualquier** usuario con sesión como comprador. El rol existía en
`ts_profiles` (`cliente`, `admin`, `cajero`, `vendedor`, `operador`, `transportista`, `contador`)
pero nadie lo consultaba al pintar la tienda.

Regla que se aplica ahora: **personal ≠ comprador**.

- `js/core.js` — `getRol()` y `esPersonal()` (rol cacheado, una sola consulta por página).
  `mountHeader()` tiene dos cabeceras: la de cliente (Tienda · Catálogo · Mi cuenta · Carrito) y
  la de personal (Panel · POS · Ver tienda · nombre + Salir), sin carrito.
- `js/account.js` — `render()` pregunta el rol antes de pintar. Si es personal, `pintarPersonal()`
  muestra "Cuenta de personal" y lleva al panel; nunca se muestra el cascarón de comprador.
- `js/storefront.js` y `js/product.js` — agregar al carrito queda bloqueado con el aviso
  "Tu cuenta es de personal: no compra en la tienda".
- `js/cart-page.js` — el carrito muestra "Esta cuenta no compra".
- `js/checkout.js` — el pago expulsa al panel.
- `css/tienda.css` — en pantallas ≤640 px la cabecera de personal oculta el rol (el nombre manda).

Comprobado con la sesión real de `cajera@techstore.test` (rol `cajero`) contra el sitio local:
cabecera `TS | TechStore SV | Panel | POS | Ver tienda | ⚙️ Karla · Cajero | Salir`, **sin**
`.cart-link`; clic en "Agregar" → aviso y carrito vacío; `cuenta.html` con `#accountView` en
`display:none` desde el primer frame y destino final `admin.html`; `carrito.html` con
"Esta cuenta no compra"; `checkout.html` termina en `admin.html#pos`; `pos.html` carga con
26 productos y su nombre.

Regresión de cliente comprobada: poniendo el rol en `cliente` un momento (y restaurándolo a
`cajero` en la misma sesión), `cuenta.html` muestra Mis pedidos, Historial, Mis datos,
facturación y WhatsApp, y la cabecera vuelve a tener carrito. Sin sesión, la cabecera de
visitante sigue igual.

Pendiente de este frente: lo mismo para el carrito abierto (el stock en vivo de `cart.js` no
consulta rol), y decidir si un operador puede, además, ser cliente con una segunda cuenta.

## Dominio propio: compratelosv.com (2026-12-07)

La tienda dejó de depender de `github.io`. Dominio comprado en **Cloudflare** y conectado a
GitHub Pages.

| Pieza | Estado |
|---|---|
| DNS (zona `d10ca5a995ce267d294dbce9c836bcd9`) | 4 registros `A` + 4 `AAAA` al apex (IPs de GitHub Pages) y `CNAME www → compratelosv.github.io`, todos **sin proxy** (nube gris) |
| `CNAME` en el repo | archivo `CNAME` con `compratelosv.com`; lo arrastra `tools/publicar.py` al espejar |
| Certificado | aprobado por GitHub; `https_enforced = true` en Pages |
| Comprobado | `https://compratelosv.com/` y `https://www.compratelosv.com/` → 200; las **26 páginas** del sitio responden 200; `/techstore/` sigue desviando |
| API de Cloudflare | token **`compratelosv-dns`** (Zona · DNS · Editar + Zona · Zona · Leer, caducidad 30 días) guardado como `CLOUDFLARE_API_TOKEN` en el `.env` del perfil |

Pendientes de este frente:

- **`http://` todavía no redirige a `https://`** aunque Pages lo tenga activado (servía 200 al último control). Revisar en 24 h; si sigue, se resuelve con una regla en Cloudflare.
- **Supabase Auth**: `site_url` y la lista de redirecciones siguen apuntando al dominio viejo. El código ya usa `location.origin`, así que funciona, pero los correos de confirmación pueden volver al dominio anterior. Se arregla en *Authentication → URL Configuration* (el token de Supabase guardado no tiene permiso `auth_config_write`).
- **Meta**: el dominio habilita la verificación por dominio (`facebook-domain-verification`), pero la restricción de la cuenta sigue pidiendo verificación de empresa con documentos.


## WhatsApp Cloud API — OPERATIVO (2026-12-08)

| Dato | Valor |
|---|---|
| Número del negocio | +503 6689 9129 (`Compratelosv`) |
| **Phone Number ID** | `1503927299471029` ← el que va en el panel |
| **Paid/Messaging account ID** | `2719248751879514` ← el que acepta llamadas de API |
| WABA "de presencia" | `1682220533389523` ⚠️ NO usar para API: devuelve `100/2388339` |
| App | `compratelosv` — `1181053614479803` |
| Token | usuario del sistema `Employee` `61597208606917`, permanente |
| Verify token webhook | `compratelosv-wa-2026` |
| Webhook | `https://hnpjkaiylibjnrqgfiku.supabase.co/functions/v1/wa-webhook` |

**Trampa documentada**: la cuenta creada en Business Settings expone DOS activos con el mismo nombre.
El `selected_asset_id` de la URL de presencia NO funciona con Graph API. Las llamadas van contra el
**Messaging account ID**. Además, guardar el webhook en la consola NO suscribe la cuenta: hay que
ejecutar `POST /{messaging_account_id}/subscribed_apps`. Sin eso, la interfaz dice "verificado"
pero Meta nunca llama al endpoint.

Verificado hoy con evidencia:
- envío por API → `HTTP 200`, `wamid.HBgLNTAzNzY1Mjc4MDkVAgARGBIwQzhCQjk3MDUyRDlDQzJGMEMA`
- entrada real del cliente → `POST /wa-webhook 200` y fila en `ts_wa_inbox` (`50376527809`, "prueba 3")

Plantillas creadas (categoría UTILITY, idioma es), en revisión:
`pedido_confirmado` `1646315343053533` · `pedido_listo` `1161552373534760` ·
`recordatorio_entrega` `3303799429811395` · `documento_pedido` `1134982892644571`

Pendiente: aprobación de plantillas; publicar la app para uso con clientes finales;
prueba de mensaje iniciado por la empresa (valida facturación).


## Avisos de pedido por WhatsApp — AUTOMÁTICOS (2026-12-08)

Flujo vivo, probado con el pedido `TEC-001079` (18:15, mensaje recibido por el cliente):

| Evento | Disparador | Plantilla | Respaldo texto libre |
|---|---|---|---|
| Compra creada | trigger `trg_wa_order` (after insert en `ts_orders`) | `pedido_confirmado` | sí |
| Pedido `listo` | mismo trigger (after update of status) | `pedido_listo` | sí |
| Víspera de entrega | `pg_cron` `wa-avisos-entrega` 13:00 UTC (7 a.m. SV) | `recordatorio_entrega` | sí |
| Día de entrega | mismo cron | `entrega_hoy` | sí |

Piezas:
- Edge Function `wa-avisos` (v2) — protegida por cabecera `x-wa-secret` (`ts_secrets.wa_secret`).
  Normaliza el teléfono a `503XXXXXXXX`, toma la cita de `ts_delivery_slots.slot_date`, no avisa
  pedidos cancelados y registra todo en `ts_outbound_messages`.
- `ts_wa_aviso(order_id, evento)` → `net.http_post` a `ts_secrets.wa_fn_url`.
- `ts_wa_recordatorios()` — recorre las citas de mañana y de hoy, con guardia anti-duplicado
  (no reenvía si ya hay fila del mismo `template` ese día).
- **Plan B**: si Meta devuelve `132001` (plantilla no aprobada), se envía el mismo aviso como texto
  libre. Solo llega dentro de la ventana de 24 h desde el último mensaje del cliente; no sustituye
  a la plantilla para avisos diferidos.

Pendiente: aprobación de las 5 plantillas en Meta (`pendiente` a las 18:15). Cuando pasen a
`APPROVED`, el plan B deja de usarse solo, sin tocar código.


## Documentos del pedido: TICKET vs FACTURA (requisito del CEO, 2026-12-08)

Regla del negocio, textual: el **TICKET** de compra es el documento interno que maneja la tienda;
las **facturas de consumidor final y CCF, con valor fiscal**, se entregan o envían por WhatsApp
cuando se completa la entrega final del producto.

| Documento | Cuándo se envía | Valor fiscal | Estado |
|---|---|---|---|
| **TICKET** (PDF) | junto con el agradecimiento, al crear el pedido | no | ✅ implementado y enviado |
| **Factura consumidor final / CCF** | al confirmar la entrega (`status = entregado`) | sí | ⏳ diseñado, no implementado |

Implementación del ticket: `wa-avisos` evento `ticket` → `pdf-lib` arma el PDF → se guarda en el
bucket privado `ts-documentos` (`tickets/{code}.pdf`) → URL firmada de 1 h → se envía como documento
de WhatsApp. El trigger lo dispara junto al agradecimiento.

### Advertencia fiscal (pendiente de definir con el contador)

En El Salvador el DTE debe transmitirse al Ministerio de Hacienda dentro de las 24 h siguientes a la
emisión, y el cliente tiene derecho a recibirlo al momento de la compra. Por eso se recomienda:
**emitir el DTE al pagar y guardarlo; enviar el PDF por WhatsApp al confirmar la entrega.** Así se
cumple el plazo de Hacienda y también la regla de entrega al final. Enviarlo recién al entregar
(cuando la entrega puede tardar días) arriesga el plazo legal.

Falta para implementarlo:
1. Tabla de correlativos (numeración consecutiva sin saltos) y control de contingencia.
2. Datos fiscales en `ts_secrets` (NIT, NRC, resolución, giro, dirección) — nunca en el repo público.
3. Generador del PDF con desglose de IVA (13 %) y número de control.
4. Plantilla con cabecera DOCUMENTO para poder enviarlo fuera de la ventana de 24 h.

### Decisión (2026-12-08): opción C — comprobante numerado interno

El CEO no cuenta con certificado de firma electrónica ni ambiente de pruebas del MH, así que la
transmisión directa de DTE queda descartada por ahora. Se implementó:

- `ts_facturas` (RLS activo, sin acceso anon/authenticated) + secuencias `ts_factura_cf_seq` y
  `ts_factura_ccf_seq`: numeración consecutiva `CF-00000001`, `CCF-00000001`.
- `ts_emitir_factura(order, tipo, cliente, documento)` — idempotente por pedido+tipo, desglosa IVA
  13 % desde precios con IVA incluido (base = total / 1.13).
- Edge Function `wa-factura`: arma el PDF, lo guarda en `comprobantes/{numero}.pdf` y lo envía por
  WhatsApp al confirmarse la entrega.
- El PDF declara en rojo: "Documento interno · NO es DTE ni comprobante autorizado por Hacienda".

Verificado con `TEC-001079`: `CF-00000001`, base $30.97 + IVA $4.03 = $35.00, enviado al cliente.

Pendiente para completar el membrete: razón social, giro y dirección del emisor (se cargan en
`ts_secrets` como `fiscal_nombre`, `fiscal_giro`, `fiscal_direccion`; NIT, NRC y resolución ya están).

### Datos fiscales del cliente — NIT homologado con DUI (2026-12-18)

Por el art. 4 inc. 2 de la LRCECF (Decreto Legislativo No. 94, 2024), el NIT de una persona
natural salvadoreña mayor de edad se homologa con su DUI (9 dígitos). Corrección aplicada:

- **Backend**: `ts_update_my_fiscal` ahora acepta NIT de **9 dígitos** (DUI, se guarda `00000000-0`)
  o **14 dígitos** (empresa/extranjero, `0614-000000-000-0`). Migración
  `supabase/migrations/20261218_nit_homologado_dui.sql` aplicada y verificada en la base.
- **Checkout**: se **quitó el campo DUI** (redundante). Queda un solo campo "NIT o DUI" obligatorio
  para CCF, con validación 9/14 dígitos y precarga desde el perfil (`nit || dui`).
- **Perfil** (`cuenta.html`): el NIT indica que la persona natural pone su DUI.
- Recordatorio legal: la persona natural solo está obligada a dar DUI en compras > $25,000 o para
  deducir gastos de renta; en el resto, el NIT homologado alcanza.

### Chat interno — membresía y borrado por persona (2026-12-08)

- `ts_conversation_members` suma `hidden_at` y `cleared_at`: borrar es **por persona**, nunca global.
  `ts_chat_borrar(conv)` marca ambas; la conversación sale de la lista y el historial previo deja de
  mostrarse para ese usuario. Si entra un mensaje nuevo, reaparece mostrando solo lo nuevo.
- Membresía automática: el personal (`admin`, `operador`) entra a **todos** los hilos de pedido; el
  `operador` ve Bodega y Ventas; el transportista solo Transporte y sus pedidos; el cliente, los suyos.
  `ts_chat_open_order` agrega al personal al crear el hilo, así no vuelve a quedar nadie afuera.
- Backfill aplicado: el admin pasó de ver 1 hilo de pedido a los 8; el operador de 1 canal a 2 + pedidos.
- UI: botón 🗑️ en la cabecera del hilo (`chat.html` + `js/chat.js`), con confirmación que aclara que el
  borrado es solo para quien lo hace.

Probado con sesiones reales por rol: admin 14 conversaciones, operador 11 (Bodega, Ventas + 8 pedidos),
cliente 3. Borrado en TEC-001070 verificado: desaparece, y al escribir el cliente reaparece con 1 mensaje
nuevo y el contador en 1. Los intentos de abrir un canal ajeno siguen bloqueados con `42501`.

## Portal de Transporte (2026-12-08)

**URL:** https://compratelosv.com/transporte/ · entrada por `staff.html` (redirige según rol).

**Qué hace**
- **Mi ruta / Pendientes / Entregadas** con contadores; cada parada muestra cliente, dirección, franja, estado y **saldo real a cobrar** (total menos pagos aprobados).
- **Parada:** teléfono con botones Llamar / WhatsApp / Mapa / Chat; qué lleva; bultos con estado de escaneo; código manual si la cámara no lee el QR.
- **Acciones fijas (sin configuración):** Salí hacia el cliente (`en_ruta`), Escanear bulto, Entregar (recibió, DUI, conformidad, foto, nota), Cobrar contra entrega, No estaba → reagendar.
- **Entrega:** exige **firma del cliente** (canvas con puntero; sin trazo no deja registrar) y quién recibió. Sube firma y foto al bucket `ts_entregas`, y registra todo en **una sola llamada** a `ts_courier_deliver_full(order, recibió, dui, conformidad, nota, foto, firma)` (SECURITY DEFINER: valida sesión, que el pedido sea suyo y que esté `listo`/`en_ruta`, y escribe prueba + estado en la misma transacción).
- **Cobro:** registra `ts_payments` efectivo `aprobado` y exige que el monto coincida con el saldo.
- **Reagendar:** valida cupo, mueve la reserva entre franjas y deja motivo + evento en el pedido.

**Funciones nuevas (SECURITY DEFINER, validan que el pedido sea del transportista)**
`ts_courier_route(scope)` (lista con saldo/franja) · `ts_courier_stop(order)` (detalle completo) · `ts_courier_collect(order, monto, nota)` · `ts_courier_reschedule(order, franja, motivo)` · `ts_courier_slots()`.

**Pruebas ejecutadas (con la cuenta real `repartidor@techstore.test`)**
- Ruta: 2 paradas hoy, 10 entregadas; tarjetas con estado y "Pagado" cuando corresponde.
- Salir → `en_ruta` (evento y toast); escanear bulto → queda "escaneado"; formulario de entrega valida receptor y abre con todos sus campos; reagendar lista 40 franjas con cupo.
- Cobro 40.50 OK y **rechaza** monto distinto; reagenda OK (probadas en transacción y revertidas).
- Cliente y vendedor **no** pueden abrir la parada (`42501`).

**Pendientes**
- El aviso al cliente al reagendar todavía no sale por WhatsApp (falta plantilla aprobada); queda registrado en el pedido.
- El botón "Salí" no envía mensaje al cliente (las 5 plantillas siguen en revisión).
- Falta el portal de Ventas/Caja, Bodega y Gerencia.

**Afinado 2026-12-09 (pedido del dueño)**
1. **Registrar entrega ya no se traba:** formulario reordenado (receptor → firma → conformidad → "Foto, documento o nota" plegado) con **pie fijo** (Registrar/Cancelar siempre visibles) y `<details>` para lo opcional. Canvas de firma a la vista en 390×844 sin scroll; botón también visible con el bloque extra abierto. Registro en 1 s y toast "Entrega registrada ✓". Probado de punta a punta y los pedidos de prueba (TEC-QA01/QA02) se borraron con sus archivos.
2. **Tema claro/oscuro** con el botón ◐ de la cabecera; persiste en `localStorage['ts_tema']` y arranca según `prefers-color-scheme`. Contraste corregido: botón verde con texto blanco, pista de firma y textos secundarios.
3. **Mapa = punto elegido en el checkout**, no la dirección del cliente: bloque "PUNTO DE ENTREGA ELEGIDO POR EL CLIENTE" con nombre, dirección del punto, mapa con marcador y "Cómo llegar". Sale de `ts_courier_stop()->pickup_point`.
4. **Botón "Salir"** visible (rojo, arriba a la derecha) con confirmación; se quitó la flecha ← que confundía porque el login redirige de vuelta al portal.
5. **Login del personal con identidad TechStore** (índigo #4f46e5, monograma TS blanco/índigo), sin rastro del tema rojo/negro anterior.

**La vista "Mis entregas" del panel se retiró (2026-12-09)**
`admin.html#entregas` ya no existe: la sección, su entrada de menú y sus listeners se eliminaron del panel, y el hash viejo cae en `#pedidos`. Si alguien con rol `transportista` o `repartidor` abre `admin.html`, se le redirige a `transporte/`. Las solicitudes posteriores del cliente se gestionan como entrega nueva desde administración.

## Crons y trabajos automáticos (2026-12-09)

**Dentro de Supabase (corren solos, sin PC encendida)** — 1 trabajo `pg_cron`:
`wa-avisos-entrega` · `0 13 * * *` (7:00 AM hora El Salvador) → `public.ts_wa_recordatorios()`.
Corrió 2026-12-09 13:00 UTC con `succeeded`. Es el que manda los avisos de entrega del día.

**En Hermes (agente)** — 15 trabajos, todos **en pausa** desde 2026-12-09 10:28. No envían nada mientras estén pausados:
- Tienda (6): reagendas vencidas (4:00), contingencias vencidas (4:15), avisos · tarde (12:00), vencimiento de confirmaciones (cada 10 min), cierre de inasistencias (cada 15 min), vigilante de verificación Meta (cada 30 min).
- Trading (7): btc-monitor, news-monitor, news-analysis, ip-monitor, official-monitor, macro-monitor, bluewallet-monitor, price-alert.
- El aviso de la mañana (7:00) **no** debe reactivarse en Hermes: duplicaría el mensaje del cron de la base.

**No existe**: GitHub Actions con `schedule` ni tareas de Windows Task Scheduler.

Las cinco tareas de la tienda ya están escritas como funciones SQL, así que pueden pasar a `pg_cron` cuando se quiera que corran 24/7 sin depender de la PC:
`ts_expire_reagendas()`, `ts_expire_incidents()`, `ts_send_day_confirmations()`, `ts_expire_confirmations()`, `ts_expire_no_show_windows()`.

## Limpieza 2026-12-09 — nota de las tablas recreadas

Cuatro tablas se habían borrado por estar vacías, pero **funciones vivas las usaban**; se recrearon vacías con su DDL, RLS y permisos antes de cerrar la limpieza:
`ts_shipments`, `ts_shipment_events`, `ts_damaged_stock`, `ts_notifications`.
Comprobado después: `ts_admin_incidents` responde, `ts_my_order_tracking` y `ts_courier_orders` compilan y devuelven sus mensajes de permiso.

## Referencia Meta MCP importada (2026-12-09)

De `meta/agentic-tools` (GitHub, MIT) se importó a la skill de Hermes **`meta-devtools-mcp`**
el conocimiento de diagnóstico (token, errores, webhooks, App Review) + el script
`scripts/debug_token_probe.py`. Hermes **no** es cliente soportado por los MCP de Meta
(`mcp.facebook.com/devtools`, `.../whatsapp_business_tools`, `.../ads`): solo Claude/ChatGPT/Codex/Cursor.

Hallazgos clave para la tienda:
- **Las plantillas son facturables**: sin método de pago en la WABA, Meta las acepta (200) pero
  NO las entrega. El método se configura en Billing Hub.
- Subcódigos `190`: 463=sesión expirada, 467=token inválido, sin subcódigo=inválido/revocado.
- Campos webhook `whatsapp_business_account`: `messages`, `message_template_status_update`,
  `account_update`, `phone_number_name_update` (no `message_statuses`).

## Recuperación de contraseña del personal (2026-12-09)

"Olvidé mi contraseña" en `staff.html` + `reset.html`:
- Backend: tabla `ts_password_resets` + funciones `ts_request_password_reset(p_email)` y
  `ts_confirm_password_reset(p_email, p_code, p_password)` (SECURITY DEFINER, anti-enumeración).
- Edge Function `wa-code` (verify_jwt=false, cabecera `x-wa-secret`) envía el código por WhatsApp.
- Flujo: correo → código de 6 dígitos por WhatsApp al teléfono verificado → contraseña nueva.
- Respaldo por correo: `sb.auth.resetPasswordForEmail` → `reset.html` (detectSessionInUrl activo).

**Pendiente de config para que ambos canales entreguen de verdad:**
1. **WhatsApp**: el texto libre solo entra en la ventana de 24 h tras el último mensaje del cliente
   (error Meta 131047 "Re-engagement message"). Para que el código llegue SIEMPRE: (a) crear una
   plantilla de **autenticación** (categoría AUTHENTICATION, botón "copiar código") y (b) configurar
   **método de pago** en la WABA (Billing Hub) — sin pago, Meta acepta la plantilla pero NO la entrega.
2. **Correo**: configurar SMTP en Supabase Auth + añadir `https://compratelosv.com/reset.html` a las
   URL de redirección permitidas.

**Notas:**
- Solo `admin` (70224455) y `transportista` (76004521) tienen teléfono verificado; los demás no
  reciben el código por WhatsApp (caen al correo de respaldo).
- Se corrigió `ROLES` en `staff.html`: tenía `manager`/`superadmin` (no existen en el enum
  `ts_staff_role`) y faltaban `operador`/`contador`/`community_manager`.
- **Recuperación cliente — enlace roto corregido (2026-12-09):** el enlace iba a `auth.html` viejo (404).
  Causa: Supabase Site URL era `https://compratelosv.github.io/auth.html`. Fix: `account.js` redirectTo→
  `/cuenta.html`; Supabase URL Configuration Site URL→`https://compratelosv.com/` + Redirect URLs
  `cuenta.html`/`reset.html`; `404.html` rehecho con la paleta de la tienda (antes tenía la brutalista vieja).
  **✅ VERIFICADO end-to-end por el usuario:** correo llega → enlace cae en `cuenta.html` → formulario → contraseña cambiada.
- **Confirmación de correo (2026-12-09):** el enlace caía en `index.html?confirmado=1` (tienda, sin manejo).
  Ahora `emailRedirectTo`→`cuenta.html?confirmado=1` y `cuenta.html` muestra "¡Cuenta confirmada! + Finalizar
  y entrar a la tienda"; la pestaña original del registro también detecta la confirmación (onAuthStateChange + session sync).
  Nota: el link del correo abre pestaña nueva (inevitable), pero ambas pestañas muestran la pantalla de confirmación.

## Correo del dominio (@compratelosv.com) — OPERATIVO ✅ (2026-12-09)

Proveedor: **Zoho Mail** — plan **Lite $1/usuario/mes**. El "Forever Free" NO está en su región, así que Zoho dio **trial de 15 días** (~vence 2026-12-24). **Decisión 2026-12-09: usar el trial y comprar Mail Lite antes del vencimiento** (si vence sin pagar: correo desactivado y datos borrados a los 30 días).
Buzón: **`ventas@compratelosv.com`** creado y verificado ("Todos los registros verificados").

DNS en **Cloudflare** (NS `maisie`/`melnicoff.ns.cloudflare.com`), configurado vía API:
- MX `mx.zoho.com`(10)/`mx2`(20)/`mx3`(50)
- SPF TXT `v=spf1 include:zohomail.com ~all`
- DKIM TXT `zmail._domainkey` (`v=DKIM1; k=rsa; p=…`)
- TXT verificación `zoho-verification=zb72189107.zmverify.zoho.com`
(Todos confirmados en vivo por DNS-over-HTTPS de Cloudflare.)

- **SMTP de Supabase Auth — CONFIGURADO Y VERIFICADO (2026-12-09):** host `smtp.zoho.com:465`,
  user `ventas@compratelosv.com`, App Password de Zoho. Disparé un `/auth/v1/recover` real: Supabase
  conectó, autenticó y envió **sin errores** (logs de Auth limpios, sin 535 ni error de conexión).
  Falta solo prueba en bandeja real (mi test fue a admin@techstore.test, ficticio).

## Requisitos pendientes — Registro con teléfono OBLIGATORIO + ayuda IA (observación 2026-12-09)

**Principio:** el teléfono verificado es el canal de comunicaciones integrales con el cliente. **Sin teléfono verificado NO se completa el registro.**

**1) Verificación obligatoria en el registro**
- Estado actual (`js/account.js`, signup ~256-310): `sb.auth.signUp(...)` crea la cuenta PRIMERO y el teléfono es
  opcional (`phone: telPendiente || null`). La verificación (`ts_request_phone_code`/`ts_confirm_phone_code`) es
  posterior y NO bloquea; sin teléfono la cuenta igual se crea.
- Requerido: no crear/activar la cuenta hasta tener el teléfono VERIFICADO. Bloquear el registro sin verificación.
- Reto técnico: `ts_request_phone_code`/`ts_confirm_phone_code` usan `auth.uid()` (exigen sesión). Para verificar
  ANTES del signUp: (a) verificación de teléfono pre-registro con token temporal (RPC anónimo nuevo), o
  (b) flujo en 2 fases: recolectar correo+teléfono → verificar por WhatsApp → recién ahí `signUp`.

**2) Mecanismo de ayuda (atención al cliente)**
- Botón "Ayuda / No puedo verificar → Contactar a un agente" dentro del paso de verificación.
- **Agente IA parametrizado específicamente** para esa labor: ayudar al cliente a validar su número (corregir,
  reenviar código, otro canal, verificación asistida). Herramienta de atención al cliente a DESARROLLAR (no existe hoy).
  Hoy solo el admin puede marcar `phone_verified` a mano en el panel (`js/admin.js`).

**Estado:** OBSERVACIÓN para ejecutar LUEGO (el usuario está probando el re-registro de activateporlaconvivencia@gmail.com).

## Clientes fríos — OTP por plantilla (2026-12-10)

- **Método de pago VERIFICADO** en la WABA `2719248751879514` "Compratelosv" (Visa ****1085,
  cuenta APPROVED + business verification verified). Desbloquea la entrega de plantillas.
- **Plantilla creada por API**: `otp_verificacion` (AUTHENTICATION, es) — id `2350526762154950`.
  Al crearla quedó **PENDING** (revisión de Meta, de minutos a horas).
- **`wa-code` v2 desplegado**: acepta `{to, codigo, template, texto, texto_fallback}`. Intenta la
  **plantilla** (sirve para fríos); si falla (132001 mientras PENDING u otra), cae al **texto libre**
  (solo dentro de 24 h). Probado: plantilla → 132001 (PENDING), respaldo texto → "enviado" ✅.
- **`ts_request_phone_code`** ahora pasa `codigo+template:'otp_verificacion'+texto_fallback`.
  Migración: `supabase/migrations/20261210_otp_template.sql`.
- **Pendiente**: que Meta apruebe `otp_verificacion`. Al aprobar, los clientes fríos reciben el OTP
  automáticamente sin más cambios. WABA id revelado por la UI de facturación (2719248751879514).

## Corrección: verificación WhatsApp (2026-12-10)

- **Bug corregido:** había **dos elementos con `id="vPhone"`** (un `<b>` de "Mis datos" y el
  `<input>` del formulario). `getElementById('vPhone')` devolvía el `<b>` (sin `.value`) →
  `TypeError: Cannot read properties of undefined (reading 'trim')` y el botón "Enviar código"
  no hacía nada. Se renombró el `<b>` a `vPhoneDisplay` (HTML + `setTxt`). Verificado: 1 solo
  `id="vPhone"` (el input) y el envío funciona.

## Teléfono real + Sistema de referidos (2026-12-10)

- **Verificación de teléfono ahora REAL:** `ts_request_phone_code` envía el código por WhatsApp
  (`net.http_post` → `wa-code`) cuando `phone_mode='real'` (ya activado en `ts_settings.security`).
  ⚠️ Para clientes FRÍOS (sin mensaje previo en 24 h) Meta rechaza el texto libre (131047) hasta crear
  plantilla de autenticación + método de pago (pendiente manual).
- **Sistema de referidos IMPLEMENTADO** (antes: funciones inexistentes, código vacío):
  - `ts_gen_referral_code()`: código único 6 chars (sin O/0/I/1/L).
  - Trigger `ts_profiles_set_referral` (BEFORE INSERT): genera el código al crear el cliente.
  - Tabla `ts_referrals` (referrer_id, referred_id único, status pendiente/calificado) + RLS.
  - `ts_my_referral()`: devuelve `{code, exitosos, limite_anual:10, disponibles}` (para la tarjeta).
  - `ts_redeem_referral(p_code)`: registra el referido al registrarse con el código.
  - Trigger `ts_orders_referral_qualify`: al entregar el pedido del invitado → marca calificado y
    da cupón 10% (`ts_promos` kind='cupon', name 'Referido 10%') al que invitó.
  - Backfill: 4 perfiles `null` recibieron código; verificado 0 sin código, 0 duplicados.
  - Migración: `supabase/migrations/20261210_phone_real_referidos.sql`.

## Pendientes inmediatos (próxima sesión)

1. ~~Ventas/Caja~~ **HECHO (2026-12-14): caja completa en el POS** — cierre con arqueo por
   denominación + reporte de ventas del día (el panel ya tenía caja y ventas). Siguiente frente:
   **Bodega y Gerencia** (los paneles que faltan construir).
   → **Gerencia HECHO (2026-12-16):** vista `gerencia` (solo admin) — KPIs (ventas hoy/7d, caja
   abierta, pedidos en curso, incidencias abiertas, avisos), pipeline por estado, inventario (valor a
   precio/costo, margen, bajo stock ≤3) y avisos pendientes. Reusa RPCs existentes
   (`ts_sales_summary`, `ts_cash_current`, `ts_admin_alerts_list`, `ts_admin_incidents`), sin
   migraciones. Verificado E2E (Playwright, admin real) en móvil y escritorio, 0 errores de consola.
   Publicado (admin.html + js/admin.js).
   → **Bodega** queda como frente siguiente.
2. Los 12 pedidos dicen "Entregados" con fechas vacías: son datos de prueba, no un fallo.

**Regla de fichas cerradas (2026-12-09)**

Un pedido en estado `entregado`, `cancelado` o `devuelto` **no muestra ninguna opción editable** en el portal del transportista: nada de mapa, verificar código, escanear, cobrar, reagendar ni registrar entrega. La ficha queda como **constancia de la entrega** (sello "✓ Entrega cerrada", quién recibió, documento, fecha y hora, conforme/con observaciones, cobro, nota, firma y foto si existen, artículos y bultos) con un único botón "Volver a la lista". Si no hay prueba digital guardada, se avisa explícitamente en vez de dejar huecos.
Cualquier solicitud posterior del cliente se gestiona desde administración como **proceso de entrega nuevo**: eso genera otra ficha para el transportista; la anterior no se edita.
Verificado en móvil (390×844): TEC-001080 (con firma, naturalWidth 900) y un clon sin firma; cero controles operativos en ambos.

---

## Contra-entrega bodega → transportista + aviso `en_camino` (2026-12-10)

El **flujo de escaneo ya existía** (`ts_courier_scan` + portal `transporte/`): el transportista escanea bulto por bulto; si un pedido lleva más de un bulto debe escanear el QR de cada etiqueta; al completar todos los bultos de un pedido, el pedido pasa a `en_ruta` y queda un evento en `ts_order_events`.

**Agregado en esta entrega:**
- **Aviso WhatsApp `en_camino`**: el disparador `ts_wa_order_aviso` ahora, al pasar a `en_ruta`, llama a `ts_wa_aviso(id,'en_camino')`. La Edge Function `wa-avisos` (v5) arma el mensaje con el **nombre del transportista** (`ts_orders.courier_id` → `ts_profiles.full_name`) y usa la plantilla Meta `en_camino` ({{1}}=nombre, {{2}}=código, {{3}}=transportista). Plantilla creada (id `1177457894768204`, **PENDING**); mientras, cae a texto libre.
- **Ficha / constancia de entrega**: página imprimible `ficha-entrega.html` + `js/ficha-entrega.js` → RPC `ts_handover_sheet(p_date, p_courier)` (staff): fecha, transportista, pedidos, bultos verificados por escaneo (fase `carga`) con hora, totales y firmas "Entregó (bodega) / Recibió (transportista)". Accesible desde el panel: botón **"Ficha de entrega"** en el cajón de asignar repartidor.
- Migración: `supabase/migrations/20261210_en_camino_ficha.sql`.
- **Registro de quién de bodega entrega**: tabla `ts_handovers` (courier, fecha, `bodega_by`) + RPC `ts_handover_register(courier, fecha)` (staff). La ficha muestra "Entregó (bodega): <nombre>" y tiene el botón **"Registrar entrega (bodega)"** (graba el usuario del personal logueado). Migración: `supabase/migrations/20261210_handover_bodega.sql`.

**Verificado (2026-12-10):** pedido de prueba → `en_ruta` → fila en `ts_outbound_messages` con cuerpo "Aviso: pedido en camino con el transportista · pedido TEST-ENC" (texto, plantilla en revisión). Ficha y JS responden 200 y el RPC devuelve datos.

## Feed de Instagram en la tienda — EN DESARROLLO (2026-12-10)

Objetivo: mostrar las últimas fotos de Instagram (cuenta Business/Creator) en la portada.

**Piezas construidas:**
- Edge Function **`ig-feed`** (v1, `verify_jwt=false`, ACTIVE): lee `ig_access_token` (ts_secrets) + `ig_account_id` (ts_settings.social.instagram.api) y devuelve las últimas 9 publicaciones con **caché de 1 h** en la tabla `ts_ig_media`. Respuesta pública solo con `media_url/thumbnail_url/permalink/caption`. Caso "sin configurar" verificado (devuelve `ok:false,status:sin_configurar`).
- Migración `supabase/migrations/20261210_ig_feed.sql`: tabla `ts_ig_media` (RLS, sin políticas — solo service role).
- Helper `tools/meta_ig_setup.py`: intercambia token corto → larga duración (60 días) y localiza el ID de la cuenta de Instagram Business vinculada a la página.
- Tienda: sección `#igSection` en `index.html` + `mountInstagram()` en `js/storefront.js` + estilos `.ig-grid` en `css/tienda.css`. Oculta la sección si no hay feed.
- Panel (`js/admin.js`): la tarjeta de Instagram ahora pide **Token de acceso (larga duración)** y **ID de la cuenta (business)**, y muestra qué falta ("Falta: token, ID de cuenta").

**Estado de credenciales (App `compratelosv`):**
- App ID `1181053614479803` (se limpió un client token que estaba pegado en el campo `app_id`).
- `meta_secret` guardado (App Secret).
- **Faltan**: `ig_access_token` y `ig_account_id` — los genera Leonel con su login de Meta.

**Pasos manuales que faltan (solo Leonel, con su cuenta de Meta):**
1. `developers.facebook.com` → App `compratelosv` → asegurar el producto **Instagram Graph API** (o "Instagram").
2. **Graph API Explorer** → app `compratelosv` → permisos `instagram_basic`, `pages_show_list`, `pages_read_engagement` → generar token (usuario).
3. Correr `python tools/meta_ig_setup.py <APP_ID> <APP_SECRET> <TOKEN_CORTO>` → devuelve el token de 60 días y el ID de la cuenta.
4. Pegar ambos en Panel → Configuración → Redes y APIs → Instagram → Guardar.

**Pendiente técnico:** el token de larga duración vence a los 60 días (Meta no lo renueva solo); para permanencia real hay que pasar a un **System User** de Business Manager (token permanente). El código ya es agnóstico al token.

---

## Caja completa en el POS + cache-busting (2026-12-14)

**Caja en el mostrador terminada.** El panel (`admin.html`) ya tenía caja con arqueo y reporte
de ventas; lo que faltaba era completar la caja en la **página POS** (`pos.html`), donde opera
el cajero desde el teléfono:

- **Arqueo por denominación en el cierre.** El cierre de caja del POS pedía un solo número de
  efectivo; ahora cuenta por denominación (billetes $100→$1 y monedas, la misma lista que el
  panel), muestra el total contado y la **diferencia en vivo** (cuadra / sobrante / faltante) y
  envía `p_breakdown` a `ts_cash_close` (la base ya lo guardaba en `counted_breakdown`).
- **Reporte de ventas del día.** Botón **Reporte** en la barra del POS → modal con ingresos de
  hoy, pedidos, ticket promedio, unidades y desglose por forma de pago. Reusa
  `ts_sales_summary(p_days=1)`.
- Archivos: `js/pos-page.js`, `pos.html`, `css/pos.css`.

**Cache-busting corregido.** `pos.html`, `rastreo.html`, `reemplazo.html` y `sticker-repl.html`
tenían referencias con `?v=1` literal, que `tools/stamp_assets.py` no versionaba (su regex solo
toca hashes de 6+ hex). Resultado: un visitante con el JS viejo en caché podía no ver el cambio.
Se quitó el `?v=1` y ahora todos llevan hash de contenido real (`pos-page.js?v=2971100e`, etc.).
Verificado en vivo contra `https://compratelosv.com/`.

**Redirect del cajero corregido (mismo día).** `staff.html` mandaba al rol `cajero` a
`admin.html#pos` (POS incrustado viejo, sin arqueo ni reporte); ahora entra directo a `pos.html`
(una línea: `if (role === 'cajero') return 'pos.html'`). Verificado en vivo. Queda como
observación: el rol `vendedor` sigue cayendo en `admin.html` (vista `#pos` vieja) — si se quiere
igual al cajero, es el mismo cambio de una línea.

**Nota:** quedó commiteado `docs/SEGURIDAD-AUDITORIA.md` (plan de auditoría, sin secretos, hecho
por una sesión anterior) que estaba sin commitear; se espeja al sitio público como el resto de `docs/`.

---

## Simulación empresarial continua (2026-12-15)

Proyecto nuevo: someter la empresa virtual (TechStore SV) a operaciones prolongadas y escenarios
realistas para descubrir problemas funcionales, tecnológicos, administrativos, operativos y de
comunicación. Ver skill `business-simulation`.

**Clave de arquitectura (confirmada por Leo):** los "empleados" **no son agentes de Hermes**, son
las 6 cuentas de staff reales en `ts_profiles` (admin, operador, cajero, vendedor, transportista,
contador) + 8 clientes. La simulación se autentica como cada rol (credenciales del `.env`) y opera
con sus permisos reales (RLS/RPC). NO se crean empleados nuevos ni una empresa nueva.

**Estado:** Fase 1 (fundación) terminada y validada. Skill `business-simulation` creada con
`references/{empleados,clientes,config}.json` + `scripts/auth.py` (login por rol + sonda de solo
lectura).

**Hallazgo real (ciclo 0):** 4 de 6 empleados no autentican — `admin` y `transportista` con
contraseña desactualizada en `.env`; `cajero` y `contador` sin credenciales. Solo `operador` y
`vendedor` operan. RLS de `ts_secrets` correcta (ningún staff la ve). Quedó registrado como
`REQ-SIM-001` (requisición de acceso, **pendiente de autorización humana** — no se resetearon
contraseñas).

**Pendiente:** decidir el reset de credenciales (autorización de Leo) → luego `scripts/ciclo.py`,
tabla `ts_requisiciones` (el sistema viejo fue retirado 2026-12-09), `ts_sim_*` de registro y los
10 informes.

---

## Trazabilidad del ciclo de producto — cierre de 3 huecos (2026-12-17)

Al mapear el ciclo de vida del producto (adquisición → ingreso → venta → extracción → embalaje →
entrega → devolución → avería) se detectaron 3 huecos de trazabilidad. Cerrados:

1. **Ubicación física en bodega.** Nueva tabla `ts_storage_locations` (código, nombre, zona) con
   RLS (staff lee, manager/admin escribe) + columna `ts_products.location_id` (FK, `on delete set
   null`). Seed con A1, A2, B1. En el panel: selector "Ubicación en bodega" en el editor de producto
   y badge 📍 en la lista de inventario. `loadLocations()` en ambos `Promise.all` de init/refresh.

2. **Estado de pedido `devuelto`.** Nuevo valor del enum `ts_order_status` (tras `reembolsado`).
   `ts_set_order_status` ampliado: pagado/en_preparacion/listo/en_ruta/entregado → `devuelto`, y
   devuelto → reembolsado. Al marcar devuelto se reingresa stock con motivo `devolucion` y se graba
   `returned_at` (columna nueva en `ts_orders`). Todas las listas de "pedido cerrado" ahora incluyen
   `devuelto`. Frontend: label en `STATUS_LABEL`, pestaña "Devueltos", orden de grupos, botón
   "Devolver" en el detalle del pedido entregado, y "Reembolsar" disponible desde `devuelto`.

3. **Motivo `averia`.** Nuevo valor del enum `ts_movement_reason` (tras `devolucion`). La
   sustitución por contingencia en `ts_incident_resolve` descuenta ahora con motivo `averia` en vez
   de `ajuste`, dejando rastro distinguible del descuento por daño.

Migraciones locales: `supabase/migrations/20261217_ubicacion_bodega.sql` y
`20261217_estado_devuelto_y_averia.sql` (ambas aplicadas y verificadas en la base).
Frontend verificado con `node --check` (core.js y admin.js limpios).

Pendiente menor: en la vista de reagendas, el filtro de "cerradas" (`entregado`/`cancelado`) aún no
incluye `devuelto`; caso poco frecuente, se cierra cuando se toque esa pantalla.

## Tiempo real en el portal de transporte (2026-12-17)

**Problema:** el portal del transportista (`/transporte/`) no recibía los cambios de las fichas de
entrega en tiempo real; solo se actualizaba al cambiar de pestaña o al cerrar una parada.

**Causa raíz (doble):**
1. `transporte/portal.js` no se suscribía a Supabase Realtime (solo `admin.js` lo hacía).
2. Aunque se suscribiera, no habría recibido nada: la política `ts_orders_read` cubre
   `user_id = auth.uid() OR ts_is_manager() OR ts_is_cashier()`, **no al transportista**. Realtime
   filtra los eventos por RLS, así que un rol que no puede `select` la fila no recibe su evento
   (aunque el canal diga `SUBSCRIBED`). El portal "funcionaba" con recarga manual porque sus RPCs
   (`ts_courier_route`, `ts_courier_stop`) son SECURITY DEFINER, pero esas RPCs no habilitan Realtime.

**Solución:**
- Migración `supabase/migrations/20261217_realtime_transporte.sql`: política
  `ts_orders_courier_read` (`for select to authenticated using (courier_id = auth.uid() and ts_is_courier())`).
  El transportista puede leer SOLO los pedidos que le están asignados.
- `transporte/portal.js`: suscripción al canal `transporte-vivo` sobre `ts_orders` (evento `*`),
  con debounce de 600 ms → `cargar()` + refresco de la parada abierta (si no hay modal encima),
  reintento con backoff, re-sync al volver a la pestaña (`visibilitychange`) y `__rtTransporte()` de diagnóstico.
- Indicador de conexión en vivo (punto `#rtDot` en la cabecera) + bump de `portal.js`/`portal.css` a `?v=9`.

**Verificado:**
- Política aplicada y correcta: `ts_orders_courier_read` = `((courier_id = auth.uid()) AND ts_is_courier())`.
- Simulación RLS con claims reales: el transportista (`repartidor@techstore.test`) ve sus 2 pedidos
  (antes de la política veía **0**); un cliente sigue viendo solo lo suyo y `ts_is_courier()` le da `false`.
- `ts_orders` confirmada en `supabase_realtime`.
- Publicado y servido en vivo: `transporte/index.html`, `portal.js` y `portal.css` en 200 con `?v=9`.

**Pendiente de confirmar en vivo:** el repintado real en el teléfono del repartidor (dejar el portal
abierto y ver que un cambio aparece sin recargar). El mecanismo es el mismo que `admin.js` (ya probado
en producción); falta la prueba con una sesión de transportista autenticada, que requiere resetear la
contraseña del staff (pendiente de autorización — no se tocó).

## Gating del escaneo de bultos por estado (2026-12-17)

**Regla de negocio:** la opción de escanear/ingresar el código de bulto (retiro de bodega) debe aparecer
SOLO cuando el pedido está `listo` o `en_ruta`. El disparador es el cambio `en_preparacion → listo`.

**Problema:** en `transporte/portal.js`, la ficha del pedido (`pintarParada`) mostraba el bloque "Bultos"
con el campo "Validar código" siempre que el pedido tuviera bultos, **sin mirar el estado**. Así, un
pedido todavía en `en_preparacion` (con bultos ya cargados en el sistema) le ofrecía al transportista
validar el código antes de que bodega lo diera por listo.

**Solución:** en `pintarParada` se añadió `const operativo = ['listo','en_ruta'].includes(o.status)` y se
condicionó el bloque "Bultos" a `operativo`; cuando no está operativo se muestra el aviso "Este pedido aún
no está listo para entrega…". Los botones grandes (`pintarAcciones`) ya estaban correctos (solo muestran
escanear/entregar en `listo`/`en_ruta`). Combinado con el realtime del cambio anterior, el paso a `listo`
hace aparecer el escaneo sin recargar.

**Verificado:** `node --check` OK; publicado (`portal.js?v=10`, 200); en producción `operativo` x3,
aviso x1 y condicional `operativo && o.packages` x1.

## Flujo secuencial bodega → cliente (2026-12-17)

**Regla:** el transportista no debe ver «Salí hacia el cliente» antes de escanear el bulto de retiro.
Orden obligatorio: escanear bulto (retiro) → «Salí» → «Entregar» con un **segundo escaneo** de la
etiqueta + foto de prueba.

**Problema:** `ts_courier_scan` auto-promovía a `en_ruta` al escanear el último bulto de carga, lo que
hacía redundante el botón «Salí» (y `ts_courier_set_status` fallaba porque el pedido ya no estaba `listo`).
Además el modal «Confirmar entrega» no tenía escaneo de etiqueta ni foto visible.

**Solución (backend + frontend):**
- `ts_courier_scan`: ya **no** cambia el estado; solo registra el bulto en la fase que corresponda
  (`carga` si `listo`, `entrega` si `en_ruta`). La salida a ruta la hace `ts_courier_set_status`.
- `ts_courier_deliver_full`: exige que el escaneo de la fase `entrega` esté completo antes de marcar
  `entregado` (falla con «Faltan bultos por escanear al entregar»).
- `ts_courier_stop`: `packages[].scanned` ahora es por fase `carga`, y devuelve `scan_carga` + `scan_entrega`.
- `portal.js`: `pintarAcciones` muestra en `listo` solo «Escanear bulto»; al completar la carga aparece
  «Salí hacia el cliente»; en `en_ruta` aparece «Entregar». «No estaba» y «Cobrar» solo aparecen tras
  recoger el bulto (carga completa) o en `en_ruta`. El campo manual de código de bulto es solo fallback
  cuando la cámara no puede leer el QR; al completar el escaneo se muestra «Retiro completado» y se
  ocultan campo y botón manuales. El modal de entrega pide escanear la etiqueta (cámara o manual) +
  foto de prueba obligatoria, además de firma y quién recibe.

**Verificado:** `node --check` OK; funciones SQL aplicadas y comprobadas
(`scan_aun_autopromueve=false`, `deliver_valida_escaneo_entrega=true`, `stop_devuelve_scan_carga/entrega=true`);
publicado `portal.js?v=11` / `portal.css?v=10` / `index.html` (200); en producción marcadores
`abrirModalEntrega`, `pintarScanEntrega`, `cargaCompleta`, `scan_carga`, `scan_entrega` y `btnScanEntrega` presentes.

**Pendiente:** prueba punta a punta con la sesión real del transportista (bloqueada por credencial de
prueba desactualizada); la lógica se validó por SQL y revisión de código.
