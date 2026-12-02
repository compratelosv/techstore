# WhatsApp — probar con el número de prueba de Meta

Ruta corta: de cero a un mensaje real en tu celular, sin tocar el chip y sin pagar nada.
Todo desde la computadora (el panel de Meta no funciona bien en el teléfono).

El número de prueba es de Meta, no es el tuyo. Solo entrega a números que vos verifiques,
hasta 5. Sirve para validar que todo funciona.

---

## 1. Cuenta de desarrollador

1. `developers.facebook.com` → **Comenzar**
2. Aceptar los términos
3. Verificar con el teléfono o el correo de tu Facebook

Si ya estás registrado, salta al paso 2.

---

## 2. Crear la app

1. `developers.facebook.com/apps` → **Crear app**
2. Nombre de la app: `compratelosv`
3. Correo de contacto: el del negocio
4. Caso de uso: **Conectar con clientes a través de WhatsApp**
   (*Connect with customers through WhatsApp*) → **Siguiente**
5. Portafolio comercial: el que tengas, o **crear uno nuevo**
   → ahí vive la cuenta de WhatsApp Business, usá el nombre del negocio
6. Requisitos de publicación → **Siguiente**
7. **Crear app**

---

## 3. Conectar la cuenta de WhatsApp

1. Te deja en **Inicio rápido**. Botón **Empezar a usar la API**
   (*Start using the API*)
2. En **Configuración de la API** → conectar una cuenta de mensajería
3. **Crear una cuenta de WhatsApp Business**:
   - Nombre: `compratelosv`
   - Zona horaria: la de El Salvador

---

## 4. Sacar los dos datos

En la misma pantalla **Configuración de la API**:

**A) El Phone Number ID**
En la sección **De** (*From*) hay un número de prueba. Al lado aparece un número largo,
tipo `7794189252778687`. **Ese** es el que se copia — no el teléfono.

**B) Tu celular como destinatario**
En **Para** (*To*) → **Administrar los números de teléfono** → agregar tu número
con `+503`. Te llega un código por WhatsApp o SMS y lo confirmás ahí mismo.

**C) El token**
Botón **Generar token de acceso** (*Generate access token*).
Sale un texto largo que empieza con `EAA...`. Copialo.

> Ese token **dura 24 horas**. Sirve para probar hoy; mañana hay que generar otro.
> El definitivo se saca con un usuario del sistema (está en el instructivo largo).

---

## 5. Abrir la conversación (importante)

Antes de mandar nada desde el sistema:

1. En tu celular, abrí WhatsApp
2. Escribile **hola** al número de prueba de Meta que aparece en la pantalla
   (el que figura en *De*, con su código de país)

Esto abre la **ventana de 24 horas**. Sin ella, la API rechaza los mensajes libres:
es la regla de Meta para evitar spam, y es el error más común del primer intento.

---

## 6. Pegar en el panel

Desde tu celular:

1. `compratelosv.github.io/admin.html`
2. **Configuración → Redes y APIs**
3. Tarjeta **WhatsApp Business**:
   - **Phone Number ID**: el número largo del paso 4A
   - **Client Secret**: el token `EAA...` del paso 4C
4. **Guardar redes**
5. En *Probar envío a*, escribí tu número → **Enviar prueba**

Debe aparecer *"Prueba enviada a 503..."* y llegarte el mensaje.

---

## Si algo falla

El panel ahora traduce los errores de Meta:

| Lo que dice | Qué significa |
|---|---|
| Falta el token o el Phone Number ID | No se guardaron; volvé al paso 6 y guardá de nuevo |
| El token es inválido o ya caducó | Pasaron 24 h: generá otro token |
| El destinatario debe escribirte primero | Falta el paso 5: escribile "hola" al número de prueba |
| El número de destino no está en la lista de pruebas | Agregá y verificá tu número en *Para* |
| Número o Phone Number ID incorrecto | Copiaste el teléfono en vez del ID largo |

---

## Si el envío falla con "Account not registered" (133010)

El número de prueba existe pero no está **registrado** para la API. Se resuelve una sola vez
con una llamada al endpoint de registro y un PIN de 6 dígitos:

```
POST https://graph.facebook.com/v25.0/<PHONE_NUMBER_ID>/register
{ "messaging_product": "whatsapp", "pin": "<6 dígitos>" }
```

Respuesta esperada: `{"success": true}`. El número pasa a **CONNECTED** y ya envía.

**PIN usado en TechStore (número de prueba): `246810`** — anotarlo: hace falta para cambiar
el PIN o borrar el número.

---

## Cuando ya funcione

Lo siguiente es el token permanente y, si querés, registrar tu chip para que los mensajes
salgan desde tu número. Eso está en `docs/WHATSAPP-PASOS.md`, pasos 5 y 6.
