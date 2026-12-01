# WhatsApp Business por la API de Meta — pasos exactos

Guía verificada contra la documentación oficial de Meta (actualizada nov. 2026).
Se hace desde una computadora: el panel de Meta no funciona bien en el celular.

---

## Antes de empezar: dos decisiones

**1. Tu número va a dejar de funcionar en la app.**
Meta no permite el mismo número en la app de WhatsApp Business y en la API a la vez.
Una vez registrado, "no se puede usar con WhatsApp" — las llamadas y los SMS sí siguen.

Si querés guardar tus conversaciones: WhatsApp Business → Ajustes → Chats → Copia de
seguridad. Después, Ajustes → Cuenta → Eliminar mi cuenta.

**2. El número de prueba de Meta es gratis y no toca tu chip.**
Con él se puede probar todo el sistema hoy mismo. Solo entrega a números que vos
verifiques (hasta 5). Recomendado para arrancar.

---

## Paso 1 — Ser desarrollador

1. Entrar a `developers.facebook.com`
2. Botón **Comenzar** / **Registrarse como desarrollador**
3. Aceptar términos, verificar el teléfono o el correo de la cuenta de Facebook

---

## Paso 2 — Crear la app

1. Ir a `developers.facebook.com/apps`
2. **Crear app**
3. Nombre: `compratelosv` — Correo de contacto: el del negocio
4. Caso de uso: **Conectar con clientes a través de WhatsApp** (*Connect with customers
   through WhatsApp*) → **Siguiente**
5. Portafolio comercial: elegir el existente o **crear uno nuevo** (si no hay, se crea
   aquí: ahí vive la cuenta de WhatsApp Business)
6. Requisitos de publicación: **Siguiente** (normalmente vacío al inicio)
7. Revisar y **Crear app**

Queda en **Personalizar caso de uso → Conectar en WhatsApp → Inicio rápido**.

---

## Paso 3 — Conectar la cuenta de WhatsApp

1. **Empezar a usar la API** (*Start using the API*)
2. En **Configuración de la API**, conectar la app a una *cuenta de mensajería*:
   - Si no existe: **Crear una cuenta de WhatsApp Business**
   - Nombre del negocio: `compratelosv`, zona horaria: la de El Salvador
3. Anotar el **ID de la cuenta de mensajería** (WABA ID) — aparece en el panel

---

## Paso 4 — Probar con el número de prueba (gratis)

1. En **Configuración de la API**, sección *De* (*From*): viene un número de prueba de Meta
2. Copiar el **Phone Number ID** — es un número largo, **no** es el teléfono.
   Ejemplo del formato: `7794189252778687`
3. En *Para* (*To*): agregar y verificar **tu celular** (te llega un código)
4. Botón **Generar token de acceso**: da un token temporal de **24 horas**
5. **Enviar mensaje**: te debe llegar la plantilla `hello_world`

> Con ese token temporal + el Phone Number ID ya podés probar TechStore hoy.
> El token caduca en 24 h, así que sirve para validar, no para producción.

---

## Paso 5 — Token permanente (el de producción)

El token temporal caduca; el definitivo se genera con un *usuario del sistema*:

1. Ir a `business.facebook.com/latest/settings` (**Configuración del negocio**)
2. Menú lateral → **Usuarios del sistema** (*System users*)
3. Botón **Agregar** (arriba a la derecha) → nombre: `compratelosv-bot` → rol **Administrador**
4. Seleccionar el usuario creado → **Asignar activos** (*Assign assets*):
   - **Apps** → tu app `compratelosv` → activar **Administrar app** → *Control total*
   - **Cuentas de WhatsApp** → tu cuenta → activar **Administrar cuentas de WhatsApp
     Business** → *Control total*
   - **Asignar activos**
5. **Generar token** → elegir la app → marcar **estos tres permisos**:
   - `business_management`
   - `whatsapp_business_messaging`
   - `whatsapp_business_management`
6. **Generar** y copiar el token **en ese momento**: no se vuelve a mostrar.
   Empieza con `EAA...` y es largo.

---

## Paso 6 — Registrar TU número (cuando quieras dejar el de prueba)

1. En el celular: WhatsApp Business → **Ajustes → Cuenta → Eliminar mi cuenta**
   (antes: copia de seguridad si querés conservar los chats)
2. En Meta: **Configuración de la API** → *De* → **Agregar número de teléfono**
3. Datos:
   - Número: `+503` y tu número
   - **Nombre visible**: `Compratelosv` (así lo ven los clientes; Meta lo revisa)
   - Categoría: *Compras y venta al por menor* / *Retail*
   - Descripción del negocio
4. Verificar por **SMS** o **llamada** con el código de 6 dígitos
5. **PIN de verificación en dos pasos**: 6 dígitos, **anotalo**. Sin ese PIN no se puede
   cambiar ni borrar el número después.
6. Esperar a que el estado del número sea **CONNECTED**

---

## Paso 7 — Crear las 4 plantillas

En `business.facebook.com/wa/manage/message-templates` → **Crear plantilla**.

Para las cuatro: **Categoría = Utilidad** (*Utility*), **Idioma = Español** (el genérico,
**no** "Español (México)").

### 7.1 `pedido_confirmado`
Cuerpo:
```
Hola {{1}}, recibimos tu pedido {{2}} por {{3}}. Te avisamos por acá cuando esté listo.
```
Ejemplos: `Cliente` · `TEC-001069` · `$45.00`

### 7.2 `pedido_listo`
Cuerpo:
```
Hola {{1}}, tu pedido {{2}} ya está listo. Te esperamos el día de la entrega en el punto acordado.
```
Ejemplos: `Cliente` · `TEC-001069`

### 7.3 `recordatorio_entrega`
Cuerpo:
```
Hola {{1}}, hoy es la entrega de tu pedido {{2}}. Te esperamos de {{3}} en el punto acordado. Si no podés llegar, respondé REAGENDAR.
```
Ejemplos: `Cliente` · `TEC-001069` · `2:00 p.m. a 2:30 p.m.`

### 7.4 `documento_pedido`
Cuerpo:
```
Hola {{1}}, acá está el documento de tu pedido {{2}}: {{3}}
```
Ejemplos: `Cliente` · `TEC-001069` · `https://compratelosv.github.io/documento.html`

La aprobación suele tardar entre minutos y 24 horas. Si rechazan una, el motivo aparece
en la misma pantalla.

---

## Paso 8 — Pegar las credenciales en el panel

1. Desde el celular: `compratelosv.github.io/admin.html` → **Configuración → Redes y APIs**
2. Tarjeta **WhatsApp Business**:
   - campo **Phone Number ID**: el número largo de Meta
   - campo **Client Secret** (es el token): el que empieza con `EAA...`
3. **Guardar redes**
4. Escribir tu número en *Probar envío a* → **Enviar prueba**

Si dice *"Falta el token o el Phone Number ID"*, no se guardaron.
Si dice *"Prueba enviada a 503..."* y el mensaje llega, la conexión está lista.

---

## Lo que falta del lado del sistema

- Enviar automáticamente al cambiar el estado del pedido (hoy se envía a pedido).
- Bandeja para **leer y contestar** los mensajes que lleguen: sin ella, las respuestas de
  los clientes quedan guardadas en la base pero no hay dónde verlas.
- Avisos de entregado/leído (webhook de estados).
