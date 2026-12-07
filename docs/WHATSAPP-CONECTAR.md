# Conectar WhatsApp (paso a paso)

Todo lo que hay que hacer en Meta está acá. **El panel ya tiene los campos**: no hay que
editar archivos ni tocar la base.

Panel: `admin.html` → **Configuración** → *Redes sociales y APIs* → tarjeta **WhatsApp Business**.

---

## Estado del trámite (7 de diciembre, 13:06)

- ✅ **Dominio `compratelosv.com` verificado en Meta.** La etiqueta
  `<meta name="facebook-domain-verification" content="pa69vt799lcgjxvaep88vgoc67wgtd">`
  está publicada en el `<head>` de `index.html` y **se queda ahí de forma permanente**: si se
  borra, Meta vuelve a marcar el dominio como *sin verificar*. En Business Settings →
  *Seguridad e idoneidad de la marca* → **Dominios** figura como **Verificado**.
- ✅ **Verificación de empresa ENVIADA** (pantalla "Información enviada"; respuesta estimada
  **2 días laborables**). Datos declarados: persona natural **PORTILLO GUTIERREZ, GUILLERMO
  LEONEL**, NIT `0614-180189-109-2`, nombre comercial **Compratelosv**, dirección
  `colonia jardines del volcan 2, pasaje 26 oriente casa 21, 01501 SANTA TECLA`, sitio
  `https://compratelosv.com`, método de conexión **verificación de dominio**, documento
  adjunto **documento fiscal (NIT)**.
- Claves del caso, aprendidas en el proceso:
  - El buscador de Meta **nunca** va a encontrar "Compratelosv" en registros: no es una
    empresa constituida. El nombre legal de la empresa es **el nombre de la persona** tal
    como aparece en el NIT; "Compratelosv" va solo en *nombre alternativo*.
  - **No homologar números**: en este caso el NIT (`0614-…`, 14 dígitos) y el DUI
    (`04042629-6`) son distintos. En el formulario va el número que muestra el papel subido.
  - El método de **correo** apunta a `@compratelosv.com`, que todavía no tiene buzón; por
    eso se usó el dominio en lugar de correo, SMS, llamada o WhatsApp.

### Mientras está en revisión

- **No** crear cuentas de WhatsApp Business nuevas ni reintentar el registro del número.
- **No** cambiar datos del negocio (nombre, dirección) hasta que responda la revisión.
- Revisar el correo de `compratelo.sv@gmail.com` por si piden un documento adicional
  (típicamente comprobante de domicilio: estado de cuenta bancario o recibo de servicios).
- Si rechazan, el correo trae el motivo; se corrige y se reenvía.

---

## Antes de empezar: estado real (2 de diciembre, 20:00)

Consultado contra Meta con las credenciales guardadas:

- ✅ **Phone Number ID ya está guardado**: `1406862759186011`.
- ❌ **El token venció** el 1 de diciembre a las 18:00 (hora del Pacífico). Meta responde
  error **190**: *Session has expired*.
- ⚠️ Faltan el **token del webhook** y el **App Secret** (nunca se cargaron).

O sea: para que WhatsApp funcione hoy falta **un solo dato tuyo: el token nuevo**. El resto
se completa acá.

## Antes de empezar: la cuenta correcta

Hay dos cuentas de WhatsApp Business en Meta. La de la tienda es:

| | Usar |
|---|---|
| **Compratelosv** · ID `1190718066744425` | ✅ esta |
| adonai portillo · ID `659512140301204` | ❌ no es de la tienda |

Entrar a <https://developers.facebook.com/apps> con la cuenta dueña de **Compratelosv**.

---

## Paso 1 · Sacar los tres datos

En la app de Meta → **WhatsApp → Configuración de la API**:

1. **Phone Number ID** — el número largo que aparece arriba del número de teléfono
   (no es el teléfono: es un ID de 15–16 dígitos). Se copia tal cual.
2. **Token de acceso** — el temporal dura 24 h y sirve para probar. Para que dure, hay que
   crear un **usuario del sistema** con permiso `whatsapp_business_messaging` y generar el
   token ahí (no caduca).
3. **Número de prueba** — Meta regala un número de prueba. En *Destinatarios* hay que
   agregar y verificar el celular de uno (llega un código por WhatsApp).

> ### El número propio `+503 6689 9129`
>
> **Estado 7 de diciembre: el portafolio empresarial está BLOQUEADO.**
> Meta devolvió **`#3441087`**: *"Tu porfolio empresarial está bloqueado, por lo que no puede
> añadir números de teléfono a ninguna de sus cuentas de WhatsApp"* (sesión
> `devx_onboarding_Aro1EVyOsoHa140rdfV3vkv`). No es el enfriamiento de código: es el
> **portafolio** el que quedó restringido, y mientras siga así **ningún** número se puede agregar,
> ni siquiera el de prueba.
>
> Y la cuenta de WhatsApp **`1138816945809193`** aparece como *Cuenta restringida*, con
> **Duración: Permanente** y estas tres limitaciones: no iniciar conversaciones, no responder
> mensajes y **no admitir números**. El propio aviso dice el motivo y la salida:
> *"Before you can begin messaging, you will need to verify your business."*
>
> **Ojo: hay dos cuentas de WhatsApp con el mismo nombre.** La de este aviso es
> `1138816945809193`; la que teníamos anotada como buena es `1190718066744425`. La restringida
> es la nueva, creada en los intentos del 7 de diciembre. No borrar ninguna hasta confirmar cuál
> tiene el número y el token.
>
> Camino de salida (el único que no agrava el bloqueo):
> 1. **Verificación de empresa** en *Security Center* (`business.facebook.com/settings/security_center`):
>    nombre legal exacto como está en el documento, dirección, teléfono y el documento que lo
>    pruebe. Es lo que levanta la restricción "permanente"; el reloj del código no aplica.
> 2. Si después de verificada la restricción sigue: **Business Support Home**
>    (`business.facebook.com/business-support-home`) → *Solicitar revisión*, con el código
>    `#3441087`.
> 3. **No crear portafolios nuevos** para saltarse el bloqueo: es justo lo que lo extiende, y un
>    portafolio nuevo arranca con capacidad para 2 números y sin verificación.
> 4. Activar **doble paso (2FA)** en la cuenta y en el portafolio.
> 5. Cuando levanten la restricción: **un solo intento, por SMS** (nunca por llamada; la llamada
>    de Meta no entra a las prepago salvadoreñas).
>
> Historial del bloqueo: `#344101` (21:44 del 2 de diciembre) → varios reintentos por llamada el
> 7 de diciembre (reloj de 57 min) → escaló a `#3441087` a nivel de portafolio → cuenta
> `1138816945809193` restringida *de forma permanente* hasta verificar la empresa.
>
> Cuando pase, el alta son tres cosas seguidas en Meta → **WhatsApp → Números de teléfono**:
> 1. **Agregar el número** a la cuenta `Compratelosv` (`1190718066744425`), no a *adonai portillo*.
> 2. **Verificar** con el código que llega por SMS o llamada.
> 3. **PIN de 6 dígitos** para el doble paso (anotarlo: se pide en cada alta y para
>    desregistrar el número).
>
> Registrar el número **no** arregla los envíos: el que manda es el token, y el actual venció.
> El orden que funciona es: número verificado → token permanente → *Probar conexión*.

## Paso 2 · Pegarlos en el panel

En la tarjeta **WhatsApp Business**, guardar y darle a **Guardar**:

- Token de acceso → campo *Client Secret*
- Phone Number ID → campo *Phone Number ID (Meta)*
- Token del webhook → **lo inventás vos** (por ejemplo `techstore-2026`); el mismo texto va
  en Meta y acá. No es una contraseña que te dé Meta.
- App Secret → opcional, es para validar que los avisos vienen de Meta.

Los secretos quedan guardados en la base, no se vuelven a mostrar y no son legibles desde
el navegador.

## Paso 3 · Conectar el webhook (para recibir mensajes)

En Meta → **WhatsApp → Configuración → Webhook → Editar**:

- **URL de devolución de llamada**: la que muestra el panel (botón *Copiar*)
  ```
  https://hnpjkaiylibjnrqgfiku.supabase.co/functions/v1/wa-webhook
  ```
- **Token de verificación**: el mismo que escribiste en el panel.
- Después de verificar, **suscribir el campo `messages`**.

Si Meta dice "no se pudo verificar", es que el token del panel y el de Meta no son iguales
(o todavía no se guardó en el panel).

## Paso 4 · Primera prueba real (sin plantillas)

1. Desde tu celular, escribí al número de prueba: `hola`.
2. Abrí `wa.html` (menú 💬 WhatsApp del panel): el mensaje tiene que aparecer.
3. Contestá desde la bandeja. Meta deja responder **libremente hasta 24 h** después de que
   el cliente escribió; por eso esta prueba funciona sin plantillas.

## Paso 5 · Plantillas (para escribir fuera de esas 24 h)

En Meta → **WhatsApp → Plantillas de mensajes → Crear**. Categoría *Utilidad*, idioma
**Español (SV)**. Los nombres deben ser exactos:

| Nombre | Variables | Cuerpo |
|---|---|---|
| `pedido_confirmado` | 3 | `Hola {{1}}, recibimos tu pedido {{2}} por {{3}}. Te avisamos por acá cuando esté listo.` |
| `pedido_listo` | 2 | `Hola {{1}}, tu pedido {{2}} ya está listo.` |
| `recordatorio_entrega` | 3 | `Hola {{1}}, hoy es tu entrega del pedido {{2}}. Si no podés llegar, respondé REAGENDAR y te damos otra fecha.` |
| `documento_pedido` | 3 | `Hola {{1}}, acá está el documento de tu pedido {{2}}: {{3}}` |

Meta revisa cada plantilla (de minutos a un día). Cuando estén aprobadas, en la ficha del
pedido del panel aparecen los botones para enviarlas desde la bandeja.

---

## Qué está probado y qué no

- ✅ Bandeja (`wa.html`): lista, conversación, no leídos, marcas ✓/✓✓, envío y plantillas.
  Probada con datos simulados en computadora y en pantalla de teléfono.
- ✅ Panel: guarda los cuatro valores, muestra la URL del webhook y las plantillas que faltan.
- ✅ Webhook publicado y respondiendo: verificación con token correcto devuelve el reto,
  token equivocado 403, aviso sin firma 401, firma falsa 401, firma buena 200.
  **Ya valida la firma** `X-Hub-Signature-256` cuando el App Secret está guardado; si no lo
  está, acepta y lo anota en el registro (así no se rompe la puesta en marcha).
- ✅ Botón **Probar conexión** en el panel: consulta el número en Meta sin enviar mensajes y
  distingue token vencido, número sin registrar y número fuera de la lista de prueba.
- ⚠️ **Sin token válido todavía**: los envíos quedan registrados como `sin_configurar` o
  `error` en vez de salir.
