# Proceso de contingencias · diseño completo

> Documento de diseño. **Nada de esto está implementado todavía.** Sirve para revisar y
> aprobar antes de tocar el sistema.

---

## 0. Regla que ordena todo

Un solo nombre por cosa. Hoy "contingencia" y "reagenda" se pisan; aquí quedan separadas:

| Concepto | Qué es | Dónde vive |
|---|---|---|
| **Incidencia** | Un daño en un producto, reportado en ruta | Panel › Incidencias |
| **Caso** | La incidencia + lo que eligió el cliente + cómo se cerró | Panel › Incidencias (ficha) |
| **Reagenda** | Solo el cambio de fecha de una entrega | Panel › Reagendas |
| **Reempleo** | Devolver al inventario una pieza con daño leve | Panel › Incidencias › resoluciones |

Una incidencia puede terminar en una reagenda. Una reagenda nunca es una incidencia.

---

## 1. Los actores y lo que cada uno hace

| Actor | Qué hace | Qué NO hace |
|---|---|---|
| **Transportista** | Reporta el daño con foto y nivel | No negocia, no promete nada |
| **Sistema** | Calcula las opciones según stock y tipo de producto | No decide por la gente |
| **Administrador (CEO)** | Aprueba los casos con consecuencia de dinero o compra | No revisa lo que ya se resuelve solo |
| **Cliente** | Elige entre las opciones ofrecidas | No crea opciones nuevas |
| **Vendedor** | Da seguimiento en el chat | No aprueba gastos |

---

## 2. Los siete estados del caso

```
   ┌──────────┐   falla algo
   │ reportado│──────────────► necesita_datos ──┐
   └────┬─────┘                                │
        │ (nivel leve/moderado y stock claro)   │
        │ o CEO autoriza                       │
        ▼                                      │
   ┌────────────┐                              │
   │ autorizado │◄─────────────────────────────┘
   └─────┬──────┘
         │ se envía oferta al cliente
         ▼
   ┌────────────┐   no responde en 24 h
   │ notificado │──────────────► vence (elegir conservadora)
   └─────┬──────┘
         │ cliente elige
         ▼
   ┌──────────┐
   │ decidido │
   └────┬─────┘
        │ se entrega / se reembolsa / se reutiliza
        ▼
   ┌──────────┐
   │ resuelto │
   └──────────┘

   (anulado = el transporte se equivocó y se retira el reporte, con motivo)
```

| Estado | Quién lo saca | Qué falta para avanzar |
|---|---|---|
| `reportado` | Transportista | Que el sistema calcule y el CEO autorice si toca |
| `necesita_datos` | Administrador o transportista | Faltaba foto, nivel, o el producto no tiene tipo definido |
| `autorizado` | Administrador o sistema | Enviar el ofrecimiento al cliente |
| `notificado` | Sistema | Que el cliente responda antes del plazo |
| `decidido` | Cliente (en el chat) | Ejecutar la consecuencia |
| `resuelto` | Sistema o vendedor | — (se cierra) |
| `anulado` | Administrador | — (se cerró sin efecto) |

---

## 3. Ficha del transportista — el informe

**Punto de entrada:** su ficha de entrega, botón "Reportar daño".

### Estructura del formulario

```
Productos del pedido
  ☐ Audífono Bluetooth  ×1     ← toca un producto y se abre su bloque
  ☐ Cable USB-C        ×2

  ┌ bloque por producto marcado ─────────────────────┐
  │ Producto: Audífono Bluetooth                     │
  │ Nivel:  ○ Leve  ○ Moderado  ○ Grave  ○ No funciona│
  │ Qué pasó: [_____________________________]        │
  │ Foto:    [📷 Tomar foto]  (obligatoria)          │
  └──────────────────────────────────────────────────┘
```

### Reglas del formulario

1. **Un bloque por producto marcado**, cada uno con su propio nivel, descripción y foto.
2. **Foto obligatoria** en `grave` y `no_funcional`. En leve/moderado, recomendada pero no bloquea.
3. **Descripción mínima de 10 caracteres** por producto.
4. El transportista **no ve precios ni opciones**. No negocia.
5. Antes de enviar, un resumen: *"Vas a reportar 2 productos con daño del pedido TEC-001054. Esto avisa al administrador."*

### Lo que queda registrado

Por cada producto: quién, cuándo, qué pedido, qué producto, nivel, descripción, foto.
Todo en `ts_incidents` + un evento en la cronología del pedido.

---

## 4. Lo que calcula el sistema

Al recibir el informe, por **cada producto afectado**:

```
¿El producto tiene stock disponible (descontando lo comprometido)?
├── SÍ  → ofrecer: [Quédatelo con descuento] [Sustitución]
└── NO  → ¿Está marcado como CÍCLICO?
    ├── SÍ → ofrecer: [Quédatelo con descuento] [Esperá la reposición]
    └── NO → pieza única → ofrecer solo: [Reembolso + cupón]

Después, la regla de monto:
¿el valor de la sustitución supera $75?
├── SÍ → requiere aprobación del CEO (estado necesita_datos)
└── NO → sigue solo
```

### Tabla de opciones según nivel

| Nivel | Descuento por quedárselo | Sustitución | Reembolso |
|---|---|---|---|
| Leve | 10% | Sí | Sí |
| Moderado | 20% | Sí | Sí |
| Grave | 30% | Sí | Sí |
| No funciona | — (no se ofrece quedárselo) | Sí | Sí |

El techo del descuento es tu regla de cupones: **máximo 20% por compra normal**, pero aquí es
una compensación, no un cupón de campaña, así que el 30% en grave es una excepción que debés
aprobar vos.

---

## 5. Lo que ve el cliente

### 5.1 Aviso por WhatsApp

> **TechStore SV**
> Hola Jason. Hubo un inconveniente con tu pedido TEC-001054.
> Cuéntame qué preferís: https://compratelosv.github.io/techstore/caso.html?t=XXXX
> Tenés hasta el miércoles 3 de diciembre para elegir.

### 5.2 Su caso en Mi cuenta

Una tarjeta por caso, con: producto, foto del daño, lo que pasó, y **las opciones como botones**.
Nada de menús desplegables: opciones grandes, tocables, una por línea.

```
┌ Tu pedido TEC-001054 ────────────────────────┐
│ 📷 [foto del daño]                           │
│ Audífono Bluetooth                           │
│ Golpe visible en la carcasa (moderado)       │
│                                              │
│ ¿Qué preferís?                               │
│ ┌──────────────────────────────────────────┐ │
│ │ Quedármelo y recibir 20% de descuento     │ │
│ │ Devolvemos $7.00 a tu tarjeta             │ │
│ └──────────────────────────────────────────┘ │
│ ┌──────────────────────────────────────────┐ │
│ │ Cambiarlo por uno nuevo                   │ │
│ │ Entregamos el miércoles 3 o el sábado 6   │ │
│ └──────────────────────────────────────────┘ │
│ ┌──────────────────────────────────────────┐ │
│ │ Devolverme el dinero completo             │ │
│ │ $35.00 + cupón del 20% para tu próxima    │ │
│ └──────────────────────────────────────────┘ │
│                                              │
│ [ Escribir al equipo ]                       │
└──────────────────────────────────────────────┘
```

### 5.3 El chat

Un hilo por caso, no por cliente. El cliente escribe ahí; vos y el vendedor contestan.
La decisión puede tomarse con el botón o escribiéndola; si la escribe, el sistema se la
propone al vendedor para confirmarla en un toque.

---

## 6. Las cuatro resoluciones

| Elección | Qué pasa exactamente |
|---|---|
| **Quedárselo con descuento** | Se calcula el monto, se registra, y la devolución o el cupón sale según la regla que definas. La pieza se marca como vendida con daño. |
| **Sustitución** | Se **reserva la unidad en el acto** (no se puede vender), se abre la reagenda a los 2 próximos días de entrega, y la pieza dañada vuelve a bodega como *dañada*, no disponible. |
| **Esperar reposición** | Queda en lista de espera. Cuando entra stock, se avisa al cliente por WhatsApp y se prepara la entrega. |
| **Reembolso** | Se devuelve el total y se emite el cupón del 20%, con tope del valor del producto dañado. |

### Estado de la pieza dañada

Toda pieza con daño sale del inventario vendible y entra en un estado propio:

- `leve` → puede volver al inventario como **segunda** si el daño es solo estético
- `moderado`, `grave`, `no_funcional` → **no vuelve** al inventario

---

## 7. Mensajes (texto exacto)

### Al transportista

- Reporte enviado: *"Reporte registrado. El administrador lo va a revisar."*
- Falta algo: *"Falta la foto del daño. Sin foto no podemos ofrecerle opciones al cliente."*

### Al administrador (campanita)

- Nuevo: *"Daño reportado · Audífono Bluetooth · grave · TEC-001054 · Carlos Reparto"*
- Requiere tu aprobación: *"Necesita tu visto bueno: sustitución de $89.00 supera el tope"*
- Cliente eligió: *"Jason eligió sustitución · TEC-001054 · entregar el 3 o 6 de diciembre"*
- Sin respuesta: *"Jason no respondió en 24 h · se aplicó el reembolso"*

### Al cliente

- Oferta: lo de §5.1
- Recordatorio a las 12 h: *"Te queda medio día para elegir qué hacer con tu Audífono Bluetooth."*
- Cierre: *"Listo. Te devolvemos $7.00. Gracias por avisar."*

---

## 8. Ficha del administrador — el panel

Una sola pantalla, `Incidencias`, con tres columnas de estado:

```
RECIÉN REPORTADAS        EN ESPERA DEL CLIENTE     CERRADAS
(requieren mi mirada)    (yo solo vigilo)          (histórico)

Audífono · grave         Cable USB · moderado      ...
TEC-001054               TEC-001050
[CARLOS REPARTO]         [esperando 6 h de 24]
  ¿Aprobás la sustitución?
  [Aprobar] [Cambiar nivel] [Anular]
```

Cada ficha abre el caso completo: productos, fotos, nivel, cálculo de opciones,
conversación, y botones de resolución.

### Lo que te pide aprobación

| Caso | ¿Aprobás? |
|---|---|
| Hay stock y es sustitución bajo $75 | No |
| Cíclico, el cliente espera reposición | No |
| Descuento por quedárselo | No |
| Pieza única, reembolso + cupón | No |
| **Pieza única que sí se podría reponer** | **Sí** |
| **Comprar antes de tiempo** | **Sí** |
| **Sustitución sobre $75** | **Sí** |
| **Cliente reclama o pide otra cosa** | **Sí** |
| **Nivel grave sin foto clara** | **Sí** (validar) |

---

## 9. Los ciclos del caso

### Ciclo feliz — hay stock

1. Transportista reporta daño moderado con foto (minuto 0)
2. Sistema calcula: hay stock, sustitución de $35 → no requiere aprobación
3. Se envía WhatsApp al cliente (minuto 1)
4. Cliente elige sustitución en Mi cuenta (minuto 20)
5. Se reserva la unidad y se abre la reagenda a los 2 próximos días
6. Campanita al admin: *"cliente eligió sustitución"*
7. Se entrega el nuevo, acta firmada, caso cerrado

### Ciclo de pieza única

1. Reporte (gravedad grave, con foto)
2. Sistema: sin stock y no cíclico → solo reembolso
3. Llega a aprobación **sí**, pero solo para ratificar el nivel
4. Si aprobás: oferta de reembolso + cupón
5. Cliente elige, se reembolsa, se cierra

### Ciclo con compra pendiente

1. Reporte de producto cíclico sin stock
2. Sistema: se ofrece "esperá reposición"
3. Cliente acepta → queda **en lista de espera**
4. Cuando entra stock: aviso al cliente y se prepara la entrega
5. Si nunca entra: a los 30 días, pasa a reembolso automático y aviso

### Ciclo que necesita tu visto bueno

1. Reporte grave, sustitución de $120 (sobre el tope)
2. Estado `necesita_datos` y campanita
3. Vos aprobás o proponés otra cosa desde el chat
4. El caso sigue solo

### Ciclo donde el cliente no responde

1. Oferta enviada, estado `notificado`
2. A las 12 h, recordatorio
3. A las 24 h, el sistema aplica la opción conservadora (reembolso) y avisa
4. Queda registrado que venció

### Ciclo donde el transportista se equivocó

1. Reporte marcado como grave
2. Vos revisás la foto y es un raspón
3. Corregís el nivel a `leve` → se recalcula el descuento
4. Todo queda en la cronología: quién cambió qué y por qué

---

## 10. Lo que queda registrado siempre

Por cada caso, en la cronología del pedido:

- quién reportó, cuándo, qué producto, nivel, descripción, foto
- qué calculó el sistema y por qué
- si alguien aprobó o cambió algo, con motivo
- qué se le ofreció al cliente y cuándo vence
- qué eligió el cliente, cuándo y por qué canal
- cómo se resolvió y quién lo cerró

Nada de esto se puede editar sin dejar rastro. Es la base de cualquier reclamo posterior.

---

## 11. Lo que hay que construir

| # | Pieza | Dónde | Estado |
|---|---|---|---|
| 1 | Campos de producto: `kind` (único/cíclico) y `restock_days` | Base de datos + ficha de inventario | ❌ |
| 2 | Motivos de incidencia ampliados | Base de datos | ❌ |
| 3 | Estados del caso nuevos (`vence`, `esperando_stock`) | Base de datos | ❌ |
| 4 | Cálculo de opciones completo | Función en base | ⚠️ parcial |
| 5 | Reserva de unidad al aceptar sustitución | Función en base | ✅ existe |
| 6 | Lista de espera de reposición + aviso al entrar stock | Base + disparador | ❌ |
| 7 | Formulario del transportista por producto con foto obligatoria | `js/admin.js` | ⚠️ parcial |
| 8 | Panel Incidencias con tres columnas | `js/admin.js` + `admin.html` | ⚠️ existe básico |
| 9 | Tarjeta del caso en Mi cuenta con botones de opción | `cuenta.html` + `js/account.js` | ⚠️ existe básico |
| 10 | Chat por caso (cliente ↔ equipo) | Base + panel + cuenta | ❌ |
| 11 | Mensajes de WhatsApp con enlace al caso | Plantillas | ❌ |
| 12 | Barrido de vencimiento a las 24 h | Cron | ❌ |
| 13 | Vuelta de pieza dañada a inventario (leve) | Función en base | ❌ |

---

## 13. Estado de implementación

**Ciclo completo construido y probado** contra el proyecto real. Los datos de prueba se
borraron; quedan solo los casos históricos.

### Tabla de compensación final

| Nivel | Compensación | Liquidación | Opciones ofrecidas |
|---|---|---|---|
| leve | 5% | -30% | quedárselo · sustituir · reembolso |
| moderado | 10% | -50% | quedárselo · sustituir · reembolso |
| grave | 20% | -50% | quedárselo · sustituir · reembolso |
| no_funcional | — | -50% | sustituir · reembolso |

Tope de sustitución sin aprobación: **$20**. La base del cálculo es **lo que el cliente pagó**
(`unit_price` del pedido), nunca el precio actual: el precio de liquidación no debe rebajar
la compensación (ese fue un bug real).

### RPC del ciclo

| Función | Para qué |
|---|---|
| `ts_incident_report(item, sev, desc, foto, unidades)` | Transportista reporta; mueve unidades a averías; calcula |
| `ts_incident_options(id)` | Motor: opciones, monto, si requiere aprobación y por qué |
| `ts_incident_approve(id, ok, motivo, nivel)` | Aprobación del CEO, corrección de nivel o anulación |
| `ts_incident_offer(id)` | Marca notificado y fija vencimiento |
| `ts_incident_decide(id, acción, pago)` | El cliente elige; exige forma de pago si es descuento |
| `ts_incident_execute(id)` | Compensa, reserva unidad, deja en espera o reembolsa |
| `ts_mark_cash_paid(id)` | Confirma el efectivo entregado en mano |
| `ts_admin_incidents(scope)` | Panel: `aprobacion` / `abiertos` / `efectivo` / `cerrados` |
| `ts_my_incidents()` | Los casos del cliente autenticado |
| `ts_incident_chat(id, texto)` | Hilo por caso: lee y escribe según quién llama |

### Errores que costó (no repetirlos)

- `select into` + `found` no detecta duplicados como se espera: usar `v_id` y comprobar
  `v_id is null`.
- Un `CASE` que devuelve `'texto'` en columna enum revienta: castear
  `('valor')::ts_incident_status`.
- `alter type ... add value` no se puede usar en la misma transacción que lo escribe.
- El índice UNIQUE viejo sobre `order_item_id` impide un segundo reporte: hay que
  **actualizar** el caso abierto, no insertar.
- El panel tenía **dos secciones `view-incidents`** y dos módulos que las pintaban.
  Se borró la duplicada; el vigente es `js/incidents.js`.
- El vendedor necesitaba permiso explícito para entrar a Incidencias.

---

## 12. Decisiones confirmadas

| # | Pregunta | Decidido |
|---|---|---|
| 1 | Cómo recibe el descuento | **El cliente elige**: efectivo (lo lleva el transportista) o transferencia (la hace el admin a mano). El sistema **solo registra y avisa**; nunca transfiere. Si elige **cupón**, se emite automático al instante. |
| 2 | Compensación por daño grave | **15% o 20% máximo**. Leve 5%, moderado 10%, grave 20%. |
| 3 | Tope de sustitución sin aprobación | **$20** |
| 4 | Plazo del cliente | **Hasta el siguiente día de reparto completo** (no horas) |
| 5 | Reposición que nunca llega | **A los 30 días → reembolso automático** + **cupón de disculpa del 20%** en productos seleccionados. No acumulable con otras promos. Si lleva varios productos, aplica al de **menor precio**. |

### Regla del descuento en efectivo

El transportista **debe salir con efectivo disponible** en su jornada. Cuando el cliente
elige efectivo, el sistema avisa de inmediato y el admin resuelve: se lo da al repartidor
o se transfiere. El sistema **no ejecuta ningún pago**; registra la elección, quién la
entregó y cuándo, y hasta que eso se marca, el caso queda en `decidido`, no en `resuelto`.

| # | Pregunta | Decidido |
|---|---|---|
| 6 | ¿El transportista escribe en el chat? | **No**. Reporta y espera. |
| 7 | ¿Quién contesta al cliente? | **Cualquiera con acceso al panel de incidencias** |
| 8 | Aviso de reposición | El sistema **avisa y prepara**. **La entrega la agenda el cliente** en su perfil: elige uno de los 2 próximos miércoles/sábados tras su fecha de entrega. Si el aviso cae justo en día de entrega, se le muestran los 2 siguientes. |
| 9 | Pieza con daño leve | Va a un **inventario de averías**, se publica en la tienda **con etiqueta de liquidación**. Hay que marcar **cuántas unidades** del stock están dañadas (1 o varias), y solo esas quedan en liquidación. |
| 10 | ¿El cliente ve la foto del daño? | **No**. Solo ve las opciones. |

### Inventario de averías

Requiere separar el stock en dos cubos por producto:

- **stock normal** — disponible a precio de lista
- **stock averiado** — mismo producto, unidades con daño, solo se venden en liquidación

Una unidad averiada **nunca** se reserva para una sustitución, y una normal nunca se
publica en liquidación. La etiqueta de liquidación es por unidad, no por producto.

| # | Pregunta | Decidido |
|---|---|---|
| 11 | Cómo recibe el efectivo | **El transportista se lo entrega en mano al entregar el producto dañado.** El sistema prepara el monto exacto y se lo muestra en su ficha. Hasta que no marca "entregado el efectivo", el caso no se cierra. |
| 12 | Cómo se marcan las unidades averiadas | **Automático con el mismo reporte**: la cantidad que reporta el transportista pasa sola del stock normal al averiado. Sin paso manual. |
| 13 | Precio de liquidación | **Automático por gravedad**: leve **-30%**, moderado/grave **-50%**. |

### Regla de compensación en efectivo (completa)

```
cliente eligió "quedármelo + efectivo"
   │
   ├─ sistema calcula el monto (5/10/20% según gravedad)
   ├─ se lo muestra al transportista en la ficha:
   │      "Entregale $7.00 en efectivo al cliente"
   ├─ el transportista entrega el producto dañado
   ├─ marca "efectivo entregado" (con hora y su usuario)
   └─ el caso pasa a resuelto
```

Si no marca, el caso queda abierto y aparece en la campanita como pendiente de pago.



