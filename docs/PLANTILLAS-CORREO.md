# Plantillas de correo · TechStore SV

Cómo aplicarlas: Supabase → **Authentication** → **Emails** → **Templates**.
Elegís la plantilla en la lista, pegás el **Asunto** y el **Mensaje**, y guardás.

Cada plantilla trae dos bloques: el asunto (texto plano) y el cuerpo (HTML).
No borres las variables entre llaves dobles: son las que hacen funcionar los enlaces.

---

## 1 · Confirm signup — confirmar cuenta

**Asunto**

```
Confirmá tu cuenta en TechStore SV
```

**Mensaje**

```html
<div style="font-family:-apple-system,Segoe UI,Roboto,Arial,sans-serif;max-width:520px;margin:0 auto;padding:24px;color:#111">
  <h2 style="margin:0 0 12px;font-size:20px">Falta un paso para activar tu cuenta</h2>
  <p style="margin:0 0 16px;font-size:15px;line-height:1.6">
    Gracias por registrarte en TechStore SV. Tocá el botón para confirmar tu correo y empezar a comprar.
  </p>
  <p style="margin:0 0 22px">
    <a href="{{ .ConfirmationURL }}" style="display:inline-block;background:#111;color:#fff;text-decoration:none;padding:13px 22px;border-radius:9px;font-weight:700;font-size:15px">Confirmar mi cuenta</a>
  </p>
  <p style="margin:0 0 6px;font-size:13px;color:#666">Si el botón no abre, copiá este enlace en tu navegador:</p>
  <p style="margin:0 0 22px;font-size:12px;color:#666;word-break:break-all">{{ .ConfirmationURL }}</p>
  <p style="margin:0;font-size:13px;color:#666;border-top:1px solid #eee;padding-top:14px">
    Si no creaste esta cuenta, ignorá este correo.
  </p>
</div>
```

---

## 2 · Reset password — recuperar contraseña

**Asunto**

```
Elegí tu nueva contraseña — TechStore SV
```

**Mensaje**

```html
<div style="font-family:-apple-system,Segoe UI,Roboto,Arial,sans-serif;max-width:520px;margin:0 auto;padding:24px;color:#111">
  <h2 style="margin:0 0 12px;font-size:20px">Elegí tu nueva contraseña</h2>
  <p style="margin:0 0 16px;font-size:15px;line-height:1.6">
    Recibimos un pedido para cambiar la contraseña de tu cuenta en TechStore SV.
  </p>
  <p style="margin:0 0 22px">
    <a href="{{ .ConfirmationURL }}" style="display:inline-block;background:#111;color:#fff;text-decoration:none;padding:13px 22px;border-radius:9px;font-weight:700;font-size:15px">Elegir mi nueva contraseña</a>
  </p>
  <p style="margin:0 0 22px;font-size:13px;color:#666">
    El enlace vence en una hora y solo se puede usar una vez.
  </p>
  <p style="margin:0;font-size:13px;color:#666;border-top:1px solid #eee;padding-top:14px">
    Si no pediste este cambio, ignorá este correo: tu contraseña sigue igual.
  </p>
</div>
```

---

## 3 · Magic Link — entrar sin contraseña

**Asunto**

```
Tu enlace para entrar a TechStore SV
```

**Mensaje**

```html
<div style="font-family:-apple-system,Segoe UI,Roboto,Arial,sans-serif;max-width:520px;margin:0 auto;padding:24px;color:#111">
  <h2 style="margin:0 0 12px;font-size:20px">Tu enlace de acceso</h2>
  <p style="margin:0 0 16px;font-size:15px;line-height:1.6">
    Tocá el botón para entrar a tu cuenta sin escribir contraseña.
  </p>
  <p style="margin:0 0 22px">
    <a href="{{ .ConfirmationURL }}" style="display:inline-block;background:#111;color:#fff;text-decoration:none;padding:13px 22px;border-radius:9px;font-weight:700;font-size:15px">Entrar a mi cuenta</a>
  </p>
  <p style="margin:0 0 22px;font-size:13px;color:#666">
    El enlace vence pronto y solo se puede usar una vez.
  </p>
  <p style="margin:0;font-size:13px;color:#666;border-top:1px solid #eee;padding-top:14px">
    Si no pediste entrar, ignorá este correo.
  </p>
</div>
```

---

## 4 · Change Email Address — cambiar correo

**Asunto**

```
Confirmá tu nuevo correo — TechStore SV
```

**Mensaje**

```html
<div style="font-family:-apple-system,Segoe UI,Roboto,Arial,sans-serif;max-width:520px;margin:0 auto;padding:24px;color:#111">
  <h2 style="margin:0 0 12px;font-size:20px">Confirmá tu nuevo correo</h2>
  <p style="margin:0 0 16px;font-size:15px;line-height:1.6">
    Pediste cambiar el correo de tu cuenta de <b>{{ .Email }}</b> a <b>{{ .NewEmail }}</b>.
    Confirmá desde esta dirección para terminar el cambio.
  </p>
  <p style="margin:0 0 22px">
    <a href="{{ .ConfirmationURL }}" style="display:inline-block;background:#111;color:#fff;text-decoration:none;padding:13px 22px;border-radius:9px;font-weight:700;font-size:15px">Confirmar el cambio</a>
  </p>
  <p style="margin:0;font-size:13px;color:#666;border-top:1px solid #eee;padding-top:14px">
    Si no pediste este cambio, ignorá este correo: tu cuenta sigue con el correo anterior.
  </p>
</div>
```

---

## 5 · Invite user — invitar a alguien del equipo

**Asunto**

```
Te invitaron a TechStore SV
```

**Mensaje**

```html
<div style="font-family:-apple-system,Segoe UI,Roboto,Arial,sans-serif;max-width:520px;margin:0 auto;padding:24px;color:#111">
  <h2 style="margin:0 0 12px;font-size:20px">Te invitaron a TechStore SV</h2>
  <p style="margin:0 0 16px;font-size:15px;line-height:1.6">
    Crearon una cuenta para vos en la tienda. Tocá el botón para elegir tu contraseña y entrar.
  </p>
  <p style="margin:0 0 22px">
    <a href="{{ .ConfirmationURL }}" style="display:inline-block;background:#111;color:#fff;text-decoration:none;padding:13px 22px;border-radius:9px;font-weight:700;font-size:15px">Aceptar la invitación</a>
  </p>
  <p style="margin:0;font-size:13px;color:#666;border-top:1px solid #eee;padding-top:14px">
    Si no esperabas esta invitación, ignorá este correo.
  </p>
</div>
```

---

## 6 · Reauthentication — código de seguridad

**Asunto**

```
Tu código de seguridad — TechStore SV
```

**Mensaje**

```html
<div style="font-family:-apple-system,Segoe UI,Roboto,Arial,sans-serif;max-width:520px;margin:0 auto;padding:24px;color:#111">
  <h2 style="margin:0 0 12px;font-size:20px">Tu código de seguridad</h2>
  <p style="margin:0 0 14px;font-size:15px;line-height:1.6">
    Escribí este código para confirmar que sos vos:
  </p>
  <p style="margin:0 0 20px;font-size:30px;font-weight:800;letter-spacing:6px;font-family:monospace">{{ .Token }}</p>
  <p style="margin:0;font-size:13px;color:#666;border-top:1px solid #eee;padding-top:14px">
    El código vence en pocos minutos. Si no lo pediste, cambiá tu contraseña.
  </p>
</div>
```

---

## Notas

- **El nombre del remitente** se configura aparte, en Authentication → Emails → SMTP Settings (*Sender name*). Ya está como `TechStore SV`.
- **El asunto no admite HTML**, solo texto. Los cuerpos sí.
- Si querés que un correo llegue a la bandeja de entrada y no a spam, lo que falta no es la plantilla: es un **dominio propio verificado** con SPF, DKIM y DMARC. Con remitente `@gmail.com` los filtros de Gmail seguirán desconfiando.
- Las plantillas se guardan por proyecto. Si algún día recreás el proyecto de Supabase, hay que volver a pegarlas.
