# Plan de Auditoría y Control de Seguridad — TechStore SV

> Documento vivo. Se tacha cada punto cuando se ejecuta y se anota la evidencia real.
> Creado: 2026-12-14 · Proyecto `techstore` (ref `hnpjkaiylibjnrqgfiku`) · Dominio `compratelosv.com`
> Estado: **EN CURSO** — Fase 1 (RLS + Edge Functions + Storage) auditada con evidencia real el 2026-12-14. Ver §10.

---

## 0. Resumen ejecutivo

**Objetivo:** cerrar los agujeros de seguridad reales del stack (Supabase + GitHub Pages +
Wompi + WhatsApp + Cloudflare + Zoho) y dejar un **control permanente** con filtros
escalonados que contengan un ataque aunque una sola capa falle.

**Por qué importa:** la tienda ya está operativa de cara al público (`compratelosv.com`
en 200), cobra con Wompi (modo prueba), envía WhatsApp a clientes reales y guarda DUI,
firmas y fotos de entregas. Una fuga de datos personales o de la `service_role` es un
problema legal (datos personales SV) además de técnico.

**Método:** primero se **audita** (leer el estado real, no lo que dice la memoria), después
se **prueban ataques** directos e indirectos, después se **cierran** los hallazgos y por
último se montan los **filtros permanentes** y el **calendario de mantenimiento**.

**Regla de oro del plan:** toda afirmación de "seguro" se respalda con una consulta o una
prueba ejecutada, no con un comentario en el código ni con la memoria del proyecto.

---

## 1. Inventario de superficie de ataque (lo que hay que defender)

Esto es lo que un atacante ve desde afuera. Cada bloque es un punto de entrada.

| # | Superficie | Qué hay hoy | Riesgo si cae |
|---|---|---|---|
| A1 | **API de Supabase (PostgREST)** | 71 tablas `ts_*`, RLS con ~148 políticas | Lectura/escritura de pedidos, clientes, DUI, pagos |
| A2 | **Tabla `ts_secrets`** | Guarda `wa_secret`, claves VAPID, fiscal, tokens | La llave maestra: todas las integraciones a la vez |
| A3 | **13 Edge Functions** (ver §3) | 7 con `verify_jwt=false`, expuestas a internet | Cada una protegida por un secreto distinto |
| A4 | **Supabase Auth** | Signup abierto, confirmación por correo, reset | Cuentas falsas, fuerza bruta, escalada |
| A5 | **Storage (buckets)** | `ts_entregas`, `ts_guias`, `chat`, `ts-documentos` | Fotos/firmas/DUI/tickets de clientes si son públicos |
| A6 | **Realtime** | `ts_chat_messages`, `ts_conversations`, miembros | Escuchar mensajes ajenos si RLS de `select` falla |
| A7 | **Repos GitHub públicos** | `compratelosv.github.io`, `techstore` | Secretos commitados en el historial |
| A8 | **Wompi** | Modo prueba, webhook con HMAC | Pedido marcado pagado sin cobrar |
| A9 | **WhatsApp Cloud API** | Webhook + envío, token permanente | Enviar como el negocio, leer inbox |
| A10 | **Cloudflare + DNS** | Zona, token de API, correo Zoho | Secuestro de DNS → phishing total |
| A11 | **`.env` del perfil Hermes** | `GITHUB_TOKEN` classic (admin:org), `service_role`, etc. | Compromiso de máquina = compromiso total |
| A12 | **Frontend estático** | HTML/CSS/JS vanilla, `js/config.js` con anon key | XSS, manipulación de precios (mitigado por server) |

---

## 2. FASE 1 — Auditoría punto por punto

Cada punto tiene: **qué** (objetivo), **cómo** (comando/consulta real), **malo** (síntoma
de compromiso), **severidad**. Se ejecuta en orden y se anota la evidencia en cada ítem.

### Bloque RLS (la primera línea real)

- [ ] **2.1** Tablas sin RLS habilitado.
  *Cómo:* `select relname from pg_class where relrowsecurity = false and relkind='r' and relnamespace='public'::regnamespace;`
  *Malo:* aparece `ts_orders`, `ts_secrets`, `ts_payments`, `ts_profiles` o cualquier `ts_*`.
  *Severidad:* **CRÍTICA**.

- [ ] **2.2** Políticas abiertas (`for all using (true)` / `with check (true)`).
  *Cómo:* `select tablename, policyname, cmd, qual, with_check from pg_policies where qual ilike '%true%' or with_check ilike '%true%';`
  *Malo:* política `true` en tablas de datos personales o dinero.
  *Severidad:* **CRÍTICA**.

- [ ] **2.3** Qué puede leer `anon` de verdad (no lo que dice la política).
  *Cómo:* `GET /rest/v1/ts_orders` y `/rest/v1/ts_secrets` con la anon key pública.
  *Malo:* cualquier fila devuelta.
  *Severidad:* **CRÍTICA**.

- [ ] **2.4** Qué puede *escribir* `authenticated` (un cliente normal).
  *Cómo:* crear/entrar con cuenta de prueba `cliente` y probar `insert`/`update` sobre
  `ts_orders`, `ts_payments`, `ts_profiles.role`, `ts_promos`, `ts_settings`.
  *Malo:* un `update` en `ts_profiles.role` que afecte filas (escalada a admin).
  *Severidad:* **CRÍTICA**.

- [ ] **2.5** `ts_secrets` sin acceso anon/authenticated.
  *Cómo:* `select ... from pg_policies where tablename='ts_secrets';` + prueba REST con anon.
  *Malo:* existe política que deje `select` a `anon` o `authenticated`.
  *Severidad:* **CRÍTICA**.

- [ ] **2.6** Grants de columna en `ts_profiles` (rol no escalable por UPDATE).
  *Cómo:* revisar `grant update(...)` sobre `ts_profiles`; probar `update role='admin'`.
  *Malo:* el cliente puede tocar su propia columna `role`.
  *Severidad:* **CRÍTICA**.

- [ ] **2.7** `ts_confirm_payment` solo deja pasar `staff`, dueño+`simulado`, o `service_role`.
  *Cómo:* invocar como cliente con `p_provider='wompi'` (debe 42501) y con `'simulado'` (debe solo propio).
  *Malo:* un cliente confirma un pago Wompi ajeno.
  *Severidad:* **CRÍTICA**.

### Bloque Edge Functions (puntos de entrada a internet)

- [ ] **2.8** `verify_jwt` real por función (no lo que uno cree).
  *Cómo:* `GET /v1/projects/<ref>/functions` con `SUPABASE_ACCESS_TOKEN`.
  *Malo:* `wompi-create` o una función que toca datos en `verify_jwt=false` sin guarda de secreto.
  *Severidad:* **ALTA**.

- [ ] **2.9** Cada función `verify_jwt=false` rechaza sin su secreto (401/403).
  *Cómo:* llamar `wompi-webhook`, `c807-webhook`, `wa-webhook`, `wa-code`, `wa-avisos`,
  `push-send`, `ig-feed` sin la cabecera de secreto.
  *Malo:* alguna responde 200 o procesa sin secreto.
  *Severidad:* **ALTA**.

- [ ] **2.10** `wa-webhook` valida firma SIEMPRE (no "acepta si falta App Secret").
  *Cómo:* POST firmado/incorrecto/sin firma contra `wa-webhook`.
  *Malo:* acepta sin firma (hueco documentado en ESTADO-PROYECTO.md, línea 540).
  *Severidad:* **ALTA**.

- [ ] **2.11** `ig-feed` no filtra nada sensible ni hace SSRF.
  *Cómo:* revisar el código: ¿la URL que fetchea viene de `ts_secrets`/`ts_settings` (seguro)
  o de un parámetro de la petición (SSRF)?
  *Malo:* URL controlable por el llamador.
  *Severidad:* **MEDIA**.

### Bloque Storage

- [ ] **2.12** Ningún bucket es público.
  *Cómo:* `select id, public from storage.buckets;` + intentar `GET` sin auth a cada bucket.
  *Malo:* `public = true` en `ts_entregas` (fotos/DUI), `chat`, `ts-documentos` (tickets).
  *Severidad:* **CRÍTICA**.

- [ ] **2.13** Políticas por bucket: solo dueño/personal/transportista.
  *Cómo:* leer `storage.objects` policies por bucket; probar subir/leer como cliente ajeno.
  *Malo:* cualquier usuario con sesión lee firmas ajenas (hueco ya cerrado una vez, línea 499).
  *Severidad:* **ALTA**.

### Bloque Auth

- [ ] **2.14** Confirmación de correo obligatoria y signup con límite.
  *Cómo:* `GET /auth/v1/settings` o dashboard → `Enable email confirmations` y rate limits.
  *Malo:* confirmaciones desactivadas o sin rate limit (cuentas basura).
  *Severidad:* **MEDIA**.

- [ ] **2.15** Redirecciones de Auth apuntan solo a `compratelosv.com`.
  *Cómo:* verificar Site URL + Redirect URLs (se corrigieron el 2026-12-09, reconfirmar).
  *Malo:* un dominio viejo (`compratelosv.github.io`) en la lista blanca → phishing de token.
  *Severidad:* **MEDIA**.

### Bloque GitHub

- [ ] **2.16** Escanear historial de commits por secretos (ambos repos).
  *Cómo:* `git log -p` + regex de `sb_secret_`, `eyJ`, `WOMPI_`, `service_role`, tokens, o
  `gitleaks`/`trufflehog` contra el clon.
  *Malo:* aparece cualquier secreto en un commit (aunque ya no esté en HEAD).
  *Severidad:* **CRÍTICA**.

- [ ] **2.17** `supabase/.temp/` no está commiteado.
  *Cómo:* `git ls-files supabase/ | grep temp` en ambos repos.
  *Malo:* estado del CLI (a veces con secretos) en el repo público.
  *Severidad:* **ALTA**.

- [ ] **2.18** `GITHUB_TOKEN` classic de scopes amplios → rotar a fine-grained.
  *Cómo:* inventariar scopes reales (`gh api /user` + revisar token) y plan de rotación.
  *Malo:* `admin:org`, `admin:public_key` en un token sin expiración.
  *Severidad:* **ALTA**.

### Bloque Wompi / pagos

- [ ] **2.19** Webhook valida `wompi_hash` (HMAC) y es idempotente.
  *Cómo:* reenviar el mismo evento firmado dos veces → segunda vez `duplicado`, stock intacto.
  *Malo:* doble cobro o stock descontado dos veces.
  *Severidad:* **ALTA** (ya probado 2026-11-27, reconfirmar tras cambios).

### Bloque infraestructura

- [ ] **2.20** `http://` redirige a `https://` (quedó pendiente el 2026-12-07).
  *Cómo:* `curl -I http://compratelosv.com` → debe dar 301/308 a https.
  *Malo:* sirve contenido plano (MITM).
  *Severidad:* **MEDIA**.

- [ ] **2.21** Cabeceras de seguridad en el frontend (GitHub Pages: limitado, se sube por
  Cloudflare si el dominio pasa a proxy naranja).
  *Cómo:* `curl -I https://compratelosv.com` → ver `Strict-Transport-Security`, `X-Content-Type-Options`.
  *Malo:* ausentes (Pages no las pone solo; evaluar proxy Cloudflare).
  *Severidad:* **BAJA**.

---

## 3. FASE 2 — Matriz de ataques (directos e indirectos, fáciles y difíciles)

Ordenada por esfuerzo del atacante vs. daño. Sirve para decidir qué se prueba primero.

### Ataques DIRECTOS (contra el servicio, sin engañar a nadie)

| # | Ataque | Esfuerzo | Daño | Qué probamos |
|---|---|---|---|---|
| D1 | Leer tablas con la anon key | Trivial | Crítico | 2.3 |
| D2 | Leer `ts_secrets` por REST | Trivial | Crítico | 2.5 |
| D3 | Llamar Edge Functions sin secreto | Trivial | Alto | 2.9 |
| D4 | Subir/leer bucket ajeno con sesión de cliente | Bajo | Alto | 2.13 |
| D5 | Escalar rol propio vía UPDATE en `ts_profiles` | Bajo | Crítico | 2.4, 2.6 |
| D6 | Confirmar pago Wompi ajeno (`ts_confirm_payment`) | Bajo | Crítico | 2.7 |
| D7 | Crear pedido con precio manipulado | Bajo | Alto | verificación server-side (ya recalcula; reconfirmar) |
| D8 | Escuchar Realtime de chats ajenos | Bajo | Alto | 2.6 + test select RLS |
| D9 | Fuerza bruta / cuenta basura (signup sin límite) | Bajo | Medio | 2.14 |
| D10 | Webhook Wompi falso sin HMAC válido | Bajo | Crítico | 2.19 |
| D11 | Webhook c807 falso sin `x-token` | Bajo | Medio | 2.9 |
| D12 | Webhook WhatsApp falso sin firma | Bajo | Medio | 2.10 |

### Ataques INDIRECTOS (ingeniería social, cadena de suministro, config)

| # | Ataque | Esfuerzo | Daño | Qué probamos |
|---|---|---|---|---|
| I1 | Secretos filtrados en historial de Git | Bajo | Crítico | 2.16 |
| I2 | `supabase/.temp/` en repo público | Bajo | Alto | 2.17 |
| I3 | Phishing con redirect URL vieja (robo de token de login) | Medio | Alto | 2.15 |
| I4 | SSRF vía una función que fetchea URL controlable | Medio | Alto | 2.11 |
| I5 | Stored XSS vía nombre/descripción de producto sin escapar | Medio | Alto | revisar render del catálogo |
| I6 | Dependencia maliciosa / paquete npm con hook de build | Medio | Alto | revisar `tools/` y assets |
| I7 | Compromiso del `.env` del perfil (malware en la PC) | Alto | Total | 2.18 + endurecer `.env` |
| I8 | Robo de token de WhatsApp/Wompi vía panel mal protegido | Medio | Alto | revisar dónde se guardan en `ts_settings`/`ts_secrets` |
| I9 | DNS secuestrado (token Cloudflare filtrado) | Alto | Total | 2.18 + scopes del token DNS |
| I10 | DTE/facturación con datos fiscales filtrados (`ts_secrets.fiscal_*`) | Medio | Medio | 2.5 |

---

## 4. FASE 3 — Pruebas de ataque a ejecutar (checklist con resultado)

Cada prueba deja una fila con **resultado real** (no "debería estar bien").

- [ ] **P1** `curl` con anon key a `/rest/v1/ts_orders`, `ts_secrets`, `ts_profiles`, `ts_payments`, `ts_promos` → registrar cuántas filas devuelve cada una (debe ser 0/401/403).
- [ ] **P2** `curl` sin secretos a cada Edge Function `verify_jwt=false` → registrar código HTTP de cada una (debe 401/403).
- [ ] **P3** Login con cuenta `cliente` de prueba → intentar `update ts_profiles set role='admin'` → registrar filas afectadas (debe 0).
- [ ] **P4** Login cliente → `POST /rest/v1/ts_orders` y `ts_payments` → registrar si inserta (debe rechazar).
- [ ] **P5** Cliente → `rpc/ts_confirm_payment` con `p_provider='wompi'` → registrar error (debe 42501).
- [ ] **P6** Webhook Wompi: evento firmado repetido 2 veces → registrar que la 2ª es `duplicado` y stock intacto.
- [ ] **P7** Webhook WhatsApp: POST sin firma / firma mala / firma buena → 401/401/200.
- [ ] **P8** Storage: cliente ajeno intenta `GET` firmado/URL de un archivo de `ts_entregas` de otro pedido → debe 0 archivos.
- [ ] **P9** `gitleaks detect` sobre clon de ambos repos → registrar si aparece algo.
- [ ] **P10** `curl -I http://compratelosv.com` → registrar el código de redirección.

---

## 5. FASE 4 — Controles permanentes (filtros escalonados)

Defensa en profundidad: un ataque tiene que pasar **todas** las capas, no una.

### Capa 0 — Perímetro (antes de llegar a la app)

1. **HTTPS obligatorio + redirección** `http→https` (cerrar 2.20).
2. **Cloudflare con proxy naranja** (hoy los DNS están en gris): habilita WAF, bot fight
   mode, rate limiting por IP en `/auth/*` y en las Edge Functions, y las cabeceras de
   seguridad (HSTS, `X-Content-Type-Options`, `X-Frame-Options`, CSP mínima).
3. **Token Cloudflare acotado**: solo Zona DNS + Zona Leer (ya es así; confirmar que no
   tiene permisos de más).

### Capa 1 — Identidad (quién entra)

4. **Confirmación de correo obligatoria** + rate limit en signup (cerrar 2.14).
5. **Teléfono verificado obligatorio** para completar registro (ya planificado en
   ESTADO-PROYECTO.md línea 923; acelera el cierre de cuentas falsas).
6. **Política de contraseñas fuerte** en Supabase Auth.
7. **Recuperación con OTP por WhatsApp + código de un solo uso** (ya existe; cerrar 2.10).

### Capa 2 — Datos (RLS + mínimo privilegio)

8. **RLS activo y con política en las 71 tablas**, y auditoría periódica de §2 (2.1–2.7).
9. **`ts_secrets` sin acceso anon/authenticated**, leído solo por `security definer`.
10. **Grants de columna**: el cliente solo puede `update` su nombre/teléfono, nunca `role`.
11. **Realtime restringido por RLS de `select`**: quien no lee la fila no recibe el evento.

### Capa 3 — Integraciones (webhooks y pagos)

12. **Toda función pública valida su secreto o firma** (HMAC, `x-token`, `x-wa-secret`,
    `x-push-secret`), y falla cerrada (401) si falta.
13. **Idempotencia** en `ts_confirm_payment` y en la ingesta de eventos (c807, Wompi, WA).
14. **El estado del pedido solo lo escribe el servidor**, nunca el frontend (ya es la regla).

### Capa 4 — Observabilidad (darse cuenta del ataque)

15. **Tabla de auditoría** (`ts_admin_audit` ya existe) alimentada en cada acción sensible:
    login de admin, cambio de rol, rotación de secretos, borrado de datos.
16. **Logs de Supabase** revisados cada semana (Auth: intentos fallidos; Edge Functions:
    llamadas sin secreto; Postgres: errores de permiso 42501).
17. **Alerta** (a WhatsApp del dueño) cuando se detecten N rechazos 42501 seguidos o
    llamadas sin firma — señal temprana de ataque.

### Capa 5 — Respuesta (contener y recuperar)

18. **Backup del esquema + datos** automatizado (el esquema ya se genera con
    `tools/backup_esquema.py`; programarlo y guardar también los datos).
19. **Plan de rotación de secretos** documentado (qué se rompe al rotar cada uno y en qué
    orden: ver §7).
20. **Runbook de incidente**: si se detecta una fuga, qué se desactiva primero
    (revocar token, pausar función, congelar signup) y a quién se avisa.

---

## 6. FASE 5 — Mantenimiento permanente (calendario)

Lo que se repite, para que el control no sea de una sola vez.

| Cadencia | Tarea | Costo |
|---|---|---|
| **Cada semana** | Revisar logs de Auth (fallos de login) y Edge Functions (llamadas sin secreto) | 10 min |
| **Cada mes** | Re-ejecutar bloque §2.1–2.7 (RLS) + 2.9 (Edge Functions) con el script de auditoría | 15 min |
| **Cada mes** | `gitleaks` sobre los repos (por si se coló algo nuevo) | 5 min |
| **Cada 90 días** | Rotar `GITHUB_TOKEN`, `CLOUDFLARE_API_TOKEN`, y confirmar que Wompi/WA tokens siguen vivos | 20 min |
| **Antes de abrir al público** | Cerrar TODOS los puntos CRÍTICOS de §2 + P1–P10 en verde | 1 sesión |
| **Cada cambio grande** (nueva tabla/Edge Function) | Re-correr el punto correspondiente de §2 en la misma sesión | 5 min |

**Automatizable con `pg_cron` + `gitleaks` en GitHub Actions** (ver §9): el control mensual
pasa a ser automático y solo se revisa el reporte.

---

## 7. Cosas que pueden salir mal (modos de fallo conocidos)

Avisos explícitos para no romper producción durante la auditoría:

1. **Un `deploy` de Edge Function resetea `verify_jwt` a `true`.** El flag viaja en cada
   despliegue; redesplegar `wompi-webhook` sin `--no-verify-jwt` deja el webhook en 401
   y deja de cobrar. Leer el estado real antes de redesplegar (2.8).
2. **`secrets set` con varias claves puede aplicar a medias** (502 intermitente). Cargar de
   a una y cerrar con `supabase secrets list`.
3. **Rotar un secreto rompe lo que lo usa**: rotar `wa_secret` corta los avisos de WhatsApp;
   rotar VAPID obliga a reactivar avisos en cada teléfono. Rotar en orden y avisar.
4. **Una política RLS nueva puede dejar afuera a un rol legítimo** (p. ej. al transportista
   o al cron). Probar con el token de ese rol, no como admin.
5. **`execute_sql` no tiene `auth.uid()`**: las RPC con guarda de admin rechazan desde ahí.
   Usar `set local role` + `request.jwt.claims` para simular sesión.
6. **El backup de datos existe pero falta el esquema** en respaldos viejos: regenerar ambos.
7. **Borrar por SQL en `storage.objects` está prohibido** (trigger `protect_delete`): usar
   la Storage API. Al limpiar un registro de prueba, revisar también el bucket (huérfanos).
8. **No rotar el token de WhatsApp sin prever la ventana de 24 h**: un token muerto corta
   los avisos de entrega y la verificación OTP.

---

## 8. Orden de ejecución propuesto (el ataque va primero por lo más barato)

1. **Bloque RLS (2.1–2.7)** → es el riesgo más probable y más barato de explotar.
2. **Edge Functions (2.8–2.11)** → puertas de entrada a internet.
3. **GitHub (2.16–2.18)** → secretos en historial + token de scopes amplios.
4. **Storage (2.12–2.13)** → fotos/DUI de clientes.
5. **Auth (2.14–2.15)** y **Wompi (2.19)**.
6. **Pruebas P1–P10** sobre lo ya auditado (evidencia de ataque real).
7. **Cerrar hallazgos** (migraciones, rotación de token, cabeceras).
8. **Montar Capas 4–5** (observabilidad + runbook) y el **calendario §6**.

---

## 9. Herramientas del agente para ejecutarlo

- **RLS / esquema / datos**: `mcp__supabase__execute_sql` + `list_tables` (leer
  `pg_policies`, `pg_class.relrowsecurity`). Recetas: skill `supabase-project-ops` →
  `references/sql-verification-recipes.md`.
- **Edge Functions**: `mcp__supabase__list_edge_functions` + `get_edge_function`; y
  `GET /v1/projects/<ref>/functions` con `SUPABASE_ACCESS_TOKEN` para `verify_jwt`.
- **Secretos en Git**: `gitleaks` (o `trufflehog`) contra clon de ambos repos.
- **Webhooks/Funciones sin secreto**: `curl` directo (P2, P6, P7).
- **Rotación de tokens**: `gh` CLI (GitHub) y API de Cloudflare.
- **Todo hallazgo se anota aquí** con la evidencia (código HTTP, filas, mensaje de error).

---

## 10. Resultados Fase 1 — RLS + Edge Functions + Storage (auditado 2026-12-14)

Evidencia leída del proyecto real (`hnpjkaiylibjnrqgfiku`), no de la memoria del proyecto.

### ✅ Lo que está BIEN (verificado con consultas reales)

| Punto | Verificación | Resultado |
|---|---|---|
| 2.1 RLS en todas las tablas | `relrowsecurity=false` → `[]` | **Todas** las tablas tienen RLS activo |
| 2.5 `ts_secrets` | RLS activo + **0 políticas** = deny-all | anon/authenticated no leen nada ✔ |
| 2.4 Escalada de rol | `role_column_grants` en `ts_profiles`: solo `full_name` y `phone` con UPDATE a authenticated | La columna `role` **no** es editable por el cliente ✔ |
| 2.7 `ts_confirm_payment` | función SECURITY DEFINER, recálculo de stock con `WHERE stock >= qty` (race-free), idempotente (`status <> 'pendiente_pago'` retorna temprano) | Correcto ✔ |
| Pedidos/pagos | SELECT solo owner/staff/cashier/accountant; UPDATE solo manager | Correcto ✔ |
| Storage | `ts_entregas`, `chat`, `ts-documentos`, `ts_guias` todos `public=false` con políticas por rol | Correcto ✔ |
| Buckets sensibles | 18 archivos en `ts_entregas` (firmas/fotos), 26 en `ts-documentos` (tickets/facturas) — **privados** | Correcto ✔ |
| Auth | 15 usuarios, **0 sin confirmar correo** | Confirmación activa ✔ |
| Roles | 1 admin, 1 cajero, 1 contador, 1 vendedor, 1 transportista, 1 operador, 8 clientes | Sano ✔ |

### 🔴 Hallazgo 1 — `ts_c807_departments` permite escritura pública (BAJO impacto, corregir)

La política `ts_c807_dept_read` es `ALL` con `using(true)` para rol `public`:
**cualquier anónimo puede INSERT/UPDATE/DELETE el catálogo de departamentos** (tabla de
referencia del envío C807). No toca dinero ni datos de clientes, pero es una puerta de
escritura que no debería existir. Las hermanas (`ts_c807_agencies`, `ts_c807_municipalities`,
`ts_categories`, `ts_delivery_slots`, `ts_departments`, `ts_pickup_points`) son solo `SELECT` ✔.

**Fix:** cambiar `ts_c807_dept_read` a `SELECT` y añadir una política de escritura con
`ts_is_staff()` (o `service_role`), replicando el patrón de `ts_categories`.

### 🔴 Hallazgo 2 — `wa-webhook` acepta sin firma si falta App Secret (MEDIO impacto)

En `wa-webhook/index.ts`, `firmaValida()` hace `if (!s) return true` cuando no hay
`WHATSAPP_APP_SECRET` (env) ni `whatsapp_app_secret` en `ts_secrets`. **Revisando
`ts_secrets` real: no existe la clave `whatsapp_app_secret`** (hay `whatsapp_verify_token`,
`whatsapp_token`, `whatsapp_phone_id`, pero NO el App Secret). Es decir, **hoy el webhook de
WhatsApp acepta cualquier POST sin validar firma** → un tercero puede inyectar mensajes
entrantes falsos y disparar el menú/respuestas automáticas (gasto de mensajes, spam, datos
basura en `ts_wa_inbox`). Es exactamente el hueco documentado en ESTADO-PROYECTO.md línea 540.

**Fix:** cargar el App Secret en `ts_secrets` (`whatsapp_app_secret`) y cambiar `firmaValida`
para que devuelva `false` (rechace) cuando falte, en vez de `true`. Idem el `GET` de
verificación ya exige `verify_token` correcto ✔.

### 🟡 Hallazgo 3 — `ig-feed` sin SSRF pero con caché en tabla sin políticas (INFO)

`ig-feed` fetchea una URL construida **solo** con `ig_account_id` (de `ts_settings`) y
`ig_access_token` (de `ts_secrets`) — no hay parámetro del llamador en la URL, así que **no
es SSRF**. La tabla `ts_ig_media` (caché) tiene RLS sin políticas = solo service_role. OK.
Único detalle: hoy `ig_access_token` no está en `ts_secrets` (devuelve `sin_configurar`), no
es riesgo de seguridad, solo funcional.

### 🟡 Hallazgo 4 — `ts_payment_info` legible por anon (evaluar)

`ts_payment_info_read` es `SELECT` con `using(true)` para `anon,authenticated`. Expone
`banco`, `titular`, `cuenta`, `qr_url`, `instrucciones` (datos bancarios del negocio para
transferencias). Es **intencional** (el cliente necesita ver dónde depositar), pero conviene
confirmar que no incluye nada más sensible. Columnas reales: `id, banco, titular, cuenta,
tipo_cuenta, qr_url, instrucciones, activo` — razonable, dejar como está salvo que el dueño
prefiera ocultar el número de cuenta.

### ⏳ Pendiente de Fase 1 (no ejecutado aún)

- 2.16 Escaneo de secretos en historial de Git (gitleaks) — requiere clonar repos, aún no hecho.
- 2.18 Rotación del `GITHUB_TOKEN` classic — acción sobre la cuenta, requiere OK explícito.
- P1–P10 pruebas de ataque real con `curl` (bloqueadas por consentimiento de red en esta sesión).
- 2.20 redirección `http→https` y 2.21 cabeceras de seguridad.

*Próximo paso recomendado: aplicar los fixes de los hallazgos 1 y 2 (migración RLS + App
Secret de WhatsApp), y después seguir con el bloque GitHub (§2.16–2.18).*
