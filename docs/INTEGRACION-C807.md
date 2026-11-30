# Integración C807 (Xpress) — análisis y diseño

> Documento de análisis. **Estado: NO implementado.** Escrito el 2026-11-30 a partir de
> la documentación oficial `https://sites.google.com/c807.com/apidoc/xpress` y de pruebas
> reales contra `app.c807.com`.

## 1. Qué expone la API (verificado en la documentación)

| # | Método | Endpoint | Para qué sirve |
|---|---|---|---|
| 1 | GET | `/guia.php/catalogo/departamento` | departamentos permitidos (id, nombre, código) |
| 2 | GET | `/guia.php/catalogo/municipio?departamento=N` | municipios por departamento |
| 3 | GET | `/guia.php/catalogo/tipo_documento` | documentos a liquidar (factura, garantía) |
| 4 | GET | `/guia.php/catalogo/agencia` | agencias de retiro (dirección, lat/lon, horario) |
| 5 | POST | `/guia.php/api/set_registro` | **crear guías** + solicitud de recolección |
| 6 | PUT | `/guia.php/api/actualizar/{guia}` | corregir una guía **antes** de confirmar |
| 7 | PUT | `/guia.php/api/confirmar` | confirmar la recolección |
| 8 | GET | `/guia.php/api/get_historia/{guia}` | historial de estados + pruebas de entrega (POD) |
| 9 | POST | `/guia.php/api/get_pdf` | etiquetas en **PDF** o **ZPL** |
| 10 | GET | `/guia.php/reporte/guias` | reporte por guía, orden, solicitud o rango de fechas |
| 11 | POST | *(webhook, se configura en el portal)* | notificación de cambio de estado en tiempo real |
| 12 | * | `/admin.php/api/sede/...` | sedes (requiere sesión de portal; no se necesita) |

### Servicios disponibles

| Código | Significado |
|---|---|
| `SER` | Servicio Entrega Regular |
| `CCE` | **Cobro contra entrega (COD)** |
| `SEC` | Servicio envío por cobrar |
| `NRML` / `PLUS` | tipo de entrega: normal / plus |

### Estados (`codigo` del historial y del webhook)

| Código | Estatus | Uso en TechStore |
|---|---|---|
| 10 | Ingresado al sistema | `guia_creada` |
| 11 | Asignado en vehículo | `en_ruta` |
| 14 | En ruta a destino | `en_ruta` |
| 15 | Llegó a su destino (con POD) | **`entregado`** |
| 16 | Problemas en la gestión | `incidencia` + razón |

### Razones de incidencia (100–134)

Las relevantes para la tienda: `109` cerrado casa/negocio · `110` devolución ·
`111` no tiene efectivo · `112` cliente rechaza envío · `115` dirección
incompleta/no contesta · `118` zona difícil acceso · `120` número equivocado ·
`121` envío dañado · `125` robo · `128` zona roja · `131` mal tiempo.

## 2. Hallazgos de las pruebas reales

### 2.1 Autenticación: encontrada (no está en la página de Xpress)

La página de **Xpress** no la documenta; la de **Courier** sí, y es la misma plataforma:

```
1) POST https://app.c807.com/admin.php/sesion/get_token
   Authorization: Basic base64(usuario:clave)
   -> { "access_token": "...", "token_type": "bearer" }
   El token caduca a las 24 h; vencido, la API responde 401.

2) Todas las demás llamadas:
   Authorization: Bearer <access_token>
```

Comprobado contra el servidor: si se omiten las credenciales responde
`{"errores":[{"codigo":1,"mensaje":"Faltan credenciales"}]}`; con Basic pero
credenciales inválidas responde `{"errores":[{"codigo":2,"mensaje":"Acceso denegado"}]}`.
El mecanismo es el correcto — el problema son las credenciales.

### 2.2 Estado de las credenciales (2026-11-30)

Las credenciales del **portal** (`app.c807.com`) son rechazadas por la API con
*código 2 — Acceso denegado*. El usuario entregado tiene forma `test@pruebasprod`,
sin dominio completo. Ninguno de los 9 esquemas alternativos (Bearer con la clave,
X-Api-Key, query string, etc.) devuelve 200.

**Qué pedir al ejecutivo de ventas:**

1. Si las credenciales de `guia.php` son las mismas del portal o son **credenciales
   de API** aparte.
2. Si la cuenta debe habilitarse para la API desde el portal (permisos de usuario).
3. El usuario exacto (¿correo completo con dominio?).
4. El número de **sede** asignado y los servicios contratados (`SER`, `CCE`, `PLUS`).

## 3. Huecos de la API que condicionan el diseño

| Hueco | Consecuencia |
|---|---|
| **No hay endpoint de cancelación/anulación** | anular una guía es manual, en el portal |
| **No documenta autenticación** | no se puede ni leer catálogos hoy |
| **No hay cotización de precio** | el costo se conoce recién con la factura/liquidación |
| **Peso obligatorio por paquete** | `ts_products` no tiene peso ni dimensiones |
| **Municipio es un id numérico** | hoy guardamos `ship_city`/`ship_department` como texto libre |
| **Webhook sin firma criptográfica** | solo un header personalizado que definimos nosotros (`x-token`), que es débil |
| **Sin sandbox documentado** | las guías se crean reales; el flag `provisional: true` deja la guía "en espera" y sirve para probar sin confirmar |

## 4. Diseño de integración propuesto

### Modelo: reparto propio + C807 en paralelo

El sistema ya tiene reparto propio (ruta mié/sáb, franjas horarias, escaneo de
bultos, acta de entrega). C807 **no lo reemplaza**: cubre lo que queda fuera de
esa ruta (nacional, urgente, retiro en agencia).

```
Pedido
 ├─ retiro en tienda        → flujo actual (pickup_token)
 ├─ reparto propio          → flujo actual (courier_id, slot_id, acta)
 └─ envío C807              → NUEVO (guía + tracking + POD)
```

### Tablas nuevas

```sql
ts_shipments              -- una fila por guía
  order_id, carrier ('propio'|'c807'), guia, solicitud, tracking_url,
  status_code, status_label, reason_code, eta_min, eta_max,
  label_path, pod jsonb, raw jsonb, created_at, last_event_at

ts_shipment_events        -- historial (idempotente)
  shipment_id, codigo, estatus, fecha, observaciones, lat, lon, pod jsonb
  unique (shipment_id, codigo, fecha)

ts_c807_departments       -- caché del catálogo
ts_c807_municipalities    -- caché del catálogo (con departments.id)
```

### Cambios en tablas existentes

| Tabla | Cambio | Por qué |
|---|---|---|
| `ts_orders` | `delivery_method` (`retiro`\|`propio`\|`c807`) | separar el canal logístico |
| `ts_orders` | `ship_dept_id`, `ship_muni_id` (int) | ids del catálogo C807 |
| `ts_products` | `weight_lb`, `length_cm`, `width_cm`, `height_cm` | la guía exige peso |
| `ts_orders` | `requires_cod`, `cod_amount` | cobro contra entrega |

### Edge Functions

| Función | Auth | Responsabilidad |
|---|---|---|
| `c807-create` | JWT de staff | recalcula peso/total, crea guía (`orden` = código del pedido), confirma, guarda `ts_shipments`, descarga la etiqueta |
| `c807-webhook` | header `x-token` + guía existente en la base | mapea 15 → entregado (con POD), 16 → incidencia; idempotente |
| `c807-sync` | cron 30 min | `get_historia` de guías sin evento final (respaldo del webhook) |

Regla de oro: **el webhook no confirma por sí solo un estado arbitrario.**
Solo actúa sobre una guía que ya existe en `ts_shipments`, y solo con códigos
conocidos. Un `x-token` filtrado no alcanza para marcar pedidos entregados.

`orden` (máx. 25 caracteres) se envía con el **código del pedido** (`TEC-001234`):
es el vínculo de ida y vuelta entre C807 y TechStore.

### Interfaz

| Dónde | Qué |
|---|---|
| Admin → Pedido | botón "Generar guía C807", guía + link de rastreo, etiqueta PDF/ZPL, timeline de estados, incidencia con razón |
| Checkout | método de entrega con costo por zona; municipio como **lista cerrada** |
| Público | `rastreo.html?code=TEC-001234` con timeline y POD |
| Admin → Reportes | guías por estado y por fecha (`reporte/guias`) |

## 5. Dos problemas abiertos que esto resuelve

1. **Tope de $1.000 en Wompi** → el servicio `CCE` (cobro contra entrega) permite
   vender el laptop de $1,499 cobrando en la puerta, sin partir el pago.
2. **Departamento en texto libre** → el catálogo C807 obliga a usar ids cerrados,
   lo que además habilita reportes de envío por zona.

## 6. Fases y esfuerzo

| Fase | Contenido | Esfuerzo | Bloqueada por |
|---|---|---|---|
| 0 | Credenciales y método de auth de C807 | — | **ejecutivo de ventas** |
| 1 | Peso, catálogos, `delivery_method`, municipios por lista | 1 día | nada |
| 2 | Tablas + `c807-create` + `c807-webhook` + `c807-sync` | 2–3 días | fase 0 |
| 3 | Pantallas de admin + etiqueta | 1–2 días | fase 2 |
| 4 | Página pública de rastreo + avisos | 1 día | fase 2 |
| 5 | CCE, seguro y conciliación de liquidación | 1–2 días | decisión comercial |

## 7. Riesgos

| Riesgo | Mitigación |
|---|---|
| Webhook sin firma | `x-token` largo + validar guía existente + códigos permitidos + idempotencia |
| Guías de prueba son reales | usar `provisional: true` y no confirmar |
| Error de dirección mal mapeada | guardar ids del catálogo, no texto; validar antes de enviar |
| Recolección no confirmada | `PUT /confirmar` en la misma función, y verificar la respuesta |
| Costo desconocido hasta la factura | conciliación mensual con `reporte/guias` + liquidación |

## Anexo · Campos exactos de `set_registro`

Contrato literal extraído de la página oficial, para no improvisar al construir el payload.

**Solicitud (nivel superior)**

| Campo | Tipo | Obligatorio | Nota |
|---|---|---|---|
| `recolecta_fecha` | string `Y-m-d H:i` | sí | cuándo pasa el courier a recoger |
| `recolecta_comentario` | string(1000) | no | instrucciones de recolección |
| `tipo_entrega` | `NRML` \| `PLUS` | sí | habilitados según negociación |
| `sede` | int | no | por defecto la del usuario de API |
| `provisional` | bool | no | `true` = la guía queda en espera (**sirve para probar**) |
| `direccion_alterna` | bool | no | si `true`, la recolección es en otra dirección |
| `municipio_id` | int | si `direccion_alterna` | catálogo permitido |
| `direccion` | string | si `direccion_alterna` | dirección de recolección |
| `remitente` | JSON | si `direccion_alterna` | `{ nombre, correo, telefono }` |
| `guias` | JSON[] | sí | ver abajo |

**Cada elemento de `guias[]`**

| Campo | Tipo | Obligatorio | Nota |
|---|---|---|---|
| `orden` | string(25) | no | **usar `ts_orders.code`** |
| `identificacion` | string(75) | no | NIT/RUC del destinatario |
| `nombre` | string(75) | **sí** | destinatario |
| `agencia_destino` | int | no | retiro en agencia |
| `direccion` | string(250) | **sí** | |
| `telefono` | string(25) | **sí** | |
| `correo` | string(75) | **sí** | |
| `tipo_servicio` | `SER`\|`CCE`\|`SEC` | sí | |
| `servicio_personalizado` | string | no | código habilitado a la cuenta |
| `monto_cce` | decimal | si `CCE` | monto a cobrar en la puerta |
| `departamento_id` | int | **sí** | catálogo |
| `municipio_id` | int | **sí** | catálogo |
| `contacto` | string(75) | no | |
| `referencia` | string(500) | no | |
| `indicaciones` | string(500) | no | |
| `liquidacion_documentos` | bool | no | activa `documento[]` |
| `seguro` | bool | no | |
| `seguro_valor_producto` | decimal | si `seguro` | |
| `detalle` | JSON[] | sí | paquetes |
| `documento` | JSON[] | si `liquidacion_documentos` | |
| `latitud` / `longitud` | decimal | no | |

**`detalle[]` (un paquete por bulto)**

| Campo | Tipo | Obligatorio |
|---|---|---|
| `peso` | decimal | **sí** |
| `contenido` | string(500) | **sí** |
| `unidad_medida` | `LB` \| `KG` | **sí** |
| `peso_adicional` | decimal | no |
| `codigo` | string(25) | no (para distinguir bultos) |

**`documento[]`**: `tipo_id` (int, catálogo), `numero` (string 75), `observaciones` (string 250).

**Ejemplo mínimo válido** (una guía, un paquete, sin recolección alterna):

```json
{
  "recolecta_fecha": "2026-12-02 09:00",
  "tipo_entrega": "NRML",
  "guias": [{
    "orden": "TEC-001234",
    "nombre": "Cliente Ejemplo",
    "direccion": "Col. Escalón, calle 3, #45",
    "telefono": "7777-1234",
    "correo": "cliente@ejemplo.com",
    "tipo_servicio": "SER",
    "departamento_id": 6,
    "municipio_id": 20,
    "detalle": [{ "peso": 3, "contenido": "Laptop", "unidad_medida": "LB" }]
  }]
}
```

> Ojo: `departamento_id` / `municipio_id` **no** son los ids de los 14 departamentos
> de la tienda; hay que tomarlos del catálogo de C807 con `get_token` válido.
