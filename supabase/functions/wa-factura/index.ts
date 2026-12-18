// supabase/functions/wa-factura/index.ts
// Genera y entrega el comprobante de venta (CF/CCF) de un pedido.
//
// IMPORTANTE: emite un comprobante NUMERADO INTERNAMENTE. No es un DTE y no se
// transmite al Ministerio de Hacienda: el PDF lo declara de forma visible.
// Cuando existan certificado y ambiente de Hacienda, se sustituye el PDF por el DTE.
//
// Entrada: { order_id: uuid, tipo?: 'CF' | 'CCF', cliente_documento?: string }
// Seguridad: cabecera x-wa-secret contra ts_secrets.wa_secret.
//
// Entrega por dos vías:
//   1) WhatsApp: plantilla 'comprobante_link' (nombre, pedido, enlace) con URL firmada de
//      30 días al PDF. Si aún está en revisión (132xxx) cae a 'documento_pedido' (aviso sin
//      enlace) y, si tampoco, a texto libre (solo dentro de la ventana de 24 h).
//   2) Correo: si el cliente tiene email (ts_orders.customer_email o perfil), PDF adjunto +
//      enlace por SMTP de Zoho (smtp.zoho.com:465) y, si falta, Gmail API / Resend.
import { createClient } from "https://esm.sh/@supabase/supabase-js@2";
import { PDFDocument, StandardFonts, rgb } from "https://esm.sh/pdf-lib@1.17.1";

const sb = createClient(Deno.env.get("SUPABASE_URL")!, Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!, {
  auth: { persistSession: false },
});

const json = (o: unknown, s = 200) =>
  new Response(JSON.stringify(o), { status: s, headers: { "Content-Type": "application/json" } });

async function secreto(clave: string): Promise<string | null> {
  const { data } = await sb.from("ts_secrets").select("value").eq("key", clave).maybeSingle();
  return data?.value ?? null;
}

const soles = (n: unknown) => `$${Number(n ?? 0).toFixed(2)}`;
const codigo = (o: any) => String(o.code ?? "");
const primerNombre = (n: string | null) => (n ?? "cliente").trim().split(/\s+/)[0] || "cliente";

// --- helpers base64 / RFC 2047 (para el MIME del correo) ---
const b64 = (bytes: Uint8Array | string) => {
  const u = typeof bytes === "string" ? new TextEncoder().encode(bytes) : bytes;
  let s = "";
  for (const b of u) s += String.fromCharCode(b);
  return btoa(s);
};
const b64url = (bytes: Uint8Array) => b64(bytes).replace(/\+/g, "-").replace(/\//g, "_").replace(/=+$/, "");
const headerWord = (t: string) => (/^[\x20-\x7E]*$/.test(t) ? t : `=?UTF-8?B?${b64(t)}?=`);
const clean = (v: unknown) => String(v ?? "").replace(/[\r\n]+/g, " ").trim();

function normalizar(tel: string | null): string | null {
  if (!tel) return null;
  const d = String(tel).replace(/\D/g, "");
  if (d.length === 8) return "503" + d;
  if (d.length === 11 && d.startsWith("503")) return d;
  if (d.length > 11) return d.slice(-11);
  return d.length >= 10 ? d : null;
}

async function construirPDF(o: any, f: any, items: any[], emisor: Record<string, string>): Promise<Uint8Array> {
  const pdf = await PDFDocument.create();
  const page = pdf.addPage([595, 842]);
  const bold = await pdf.embedFont(StandardFonts.HelveticaBold);
  const reg = await pdf.embedFont(StandardFonts.Helvetica);
  const negro = rgb(0.07, 0.07, 0.07);
  const gris = rgb(0.42, 0.42, 0.42);
  const rojo = rgb(0.75, 0.1, 0.1);

  page.drawText("COMPRATELOSV", { x: 48, y: 790, size: 20, font: bold, color: negro });
  page.drawText(
    f.tipo === "CCF" ? "COMPROBANTE DE CRÉDITO FISCAL" : "COMPROBANTE DE VENTA · CONSUMIDOR FINAL",
    { x: 48, y: 770, size: 11, font: bold, color: negro },
  );
  page.drawText("Documento interno · NO es DTE ni comprobante autorizado por Hacienda",
    { x: 48, y: 756, size: 8.5, font: reg, color: rojo });

  const d = f.emitida_at ? new Date(f.emitida_at) : new Date();
  const fecha = `${String(d.getDate()).padStart(2, "0")}/${String(d.getMonth() + 1).padStart(2, "0")}/${d.getFullYear()}`;

  page.drawLine({ start: { x: 48, y: 742 }, end: { x: 547, y: 742 }, thickness: 0.8, color: gris });
  page.drawText(`N° ${f.numero_completo}`, { x: 48, y: 722, size: 12, font: bold, color: negro });
  page.drawText(`Fecha: ${fecha}`, { x: 48, y: 706, size: 10, font: reg, color: negro });
  page.drawText(`Pedido: ${codigo(o)}`, { x: 290, y: 706, size: 10, font: reg, color: negro });

  page.drawText(`Cliente: ${String(f.cliente_nombre ?? "Consumidor final").slice(0, 55)}`,
    { x: 48, y: 688, size: 10, font: reg, color: negro });
  if (f.cliente_documento) page.drawText(`Documento: ${f.cliente_documento}`, { x: 290, y: 688, size: 10, font: reg, color: negro });

  // Datos del emisor (vienen de bóveda, no del repositorio).
  let ye = 664;
  for (const [k, v] of Object.entries(emisor)) {
    if (!v) continue;
    page.drawText(`${k}: ${v}`.slice(0, 95), { x: 48, y: ye, size: 8.5, font: reg, color: gris });
    ye -= 12;
  }

  let y = Math.min(ye - 10, 610);
  page.drawText("SKU", { x: 48, y, size: 8.5, font: bold, color: gris });
  page.drawText("PRODUCTO", { x: 130, y, size: 8.5, font: bold, color: gris });
  page.drawText("CANT", { x: 380, y, size: 8.5, font: bold, color: gris });
  page.drawText("P. UNIT", { x: 425, y, size: 8.5, font: bold, color: gris });
  page.drawText("TOTAL", { x: 495, y, size: 8.5, font: bold, color: gris });
  y -= 6;
  page.drawLine({ start: { x: 48, y }, end: { x: 547, y }, thickness: 0.5, color: gris });
  y -= 16;

  for (const it of items.slice(0, 20)) {
    page.drawText(String(it.sku ?? "").slice(0, 14), { x: 48, y, size: 9, font: reg, color: negro });
    page.drawText(String(it.name ?? "").slice(0, 44), { x: 130, y, size: 9, font: reg, color: negro });
    page.drawText(String(it.qty ?? 1), { x: 383, y, size: 9, font: reg, color: negro });
    page.drawText(soles(it.unit_price), { x: 425, y, size: 9, font: reg, color: negro });
    page.drawText(soles(it.line_total), { x: 495, y, size: 9, font: reg, color: negro });
    y -= 16;
  }

  y -= 8;
  page.drawLine({ start: { x: 330, y }, end: { x: 547, y }, thickness: 0.5, color: gris });
  y -= 16;
  page.drawText("Subtotal", { x: 380, y, size: 10, font: reg, color: negro });
  page.drawText(soles(f.base), { x: 495, y, size: 10, font: reg, color: negro });
  y -= 15;
  page.drawText("IVA 13%", { x: 380, y, size: 10, font: reg, color: negro });
  page.drawText(soles(f.iva), { x: 495, y, size: 10, font: reg, color: negro });
  y -= 18;
  page.drawText("TOTAL", { x: 380, y, size: 11.5, font: bold, color: negro });
  page.drawText(soles(f.total), { x: 495, y, size: 11.5, font: bold, color: negro });

  page.drawText("Este comprobante se emitió de forma local para respaldo del cliente.",
    { x: 48, y: 92, size: 8.5, font: bold, color: negro });
  page.drawText("No constituye Documento Tributario Electrónico (DTE) ni ha sido transmitido al Ministerio de Hacienda.",
    { x: 48, y: 79, size: 8.5, font: reg, color: rojo });
  page.drawText("Ante cualquier duda sobre tu compra, escribinos por WhatsApp.",
    { x: 48, y: 66, size: 8.5, font: reg, color: gris });

  return await pdf.save();
}

// --- Correo: Gmail API (preferido) y Resend (respaldo) ---
async function gmailAccessToken(): Promise<string | null> {
  const id = Deno.env.get("GMAIL_CLIENT_ID");
  const secret = Deno.env.get("GMAIL_CLIENT_SECRET");
  const refresh = Deno.env.get("GMAIL_REFRESH_TOKEN");
  if (!id || !secret || !refresh) return null;
  const res = await fetch("https://oauth2.googleapis.com/token", {
    method: "POST",
    headers: { "Content-Type": "application/x-www-form-urlencoded" },
    body: new URLSearchParams({
      client_id: id, client_secret: secret, refresh_token: refresh, grant_type: "refresh_token",
    }),
  });
  const data = await res.json();
  if (!res.ok) throw new Error(`Gmail OAuth: ${data.error_description || data.error || res.status}`);
  return data.access_token as string;
}

function emailMime(opts: {
  fromEmail: string; fromName: string; toEmail: string; asunto: string;
  texto: string; html: string; pdfBytes: Uint8Array; filename: string;
}): string {
  const boundary = `ts-${Date.now()}`;
  const altBoundary = `alt-${Date.now()}`;
  const headers = [
    `From: ${headerWord(opts.fromName)} <${opts.fromEmail}>`,
    `To: <${opts.toEmail}>`,
    `Subject: ${headerWord(opts.asunto)}`,
    "MIME-Version: 1.0",
    `Content-Type: multipart/mixed; boundary="${boundary}"`,
  ].join("\r\n");

  const alt = [
    `--${boundary}`,
    `Content-Type: multipart/alternative; boundary="${altBoundary}"`,
    "",
    `--${altBoundary}`,
    'Content-Type: text/plain; charset="UTF-8"',
    "Content-Transfer-Encoding: base64",
    "",
    b64(opts.texto),
    `--${altBoundary}`,
    'Content-Type: text/html; charset="UTF-8"',
    "Content-Transfer-Encoding: base64",
    "",
    b64(opts.html),
    `--${altBoundary}--`,
  ].join("\r\n");

  const adj = [
    `--${boundary}`,
    `Content-Type: application/pdf; name="${opts.filename}"`,
    `Content-Disposition: attachment; filename="${opts.filename}"`,
    "Content-Transfer-Encoding: base64",
    "",
    b64(opts.pdfBytes),
    `--${boundary}--`,
    "",
  ].join("\r\n");

  return `${headers}\r\n\r\n${alt}\r\n${adj}`;
}

type EmailResult = { ok: true; transport: string; messageId: string } | { ok: false; motivo: string };

async function enviarEmail(opts: {
  toEmail: string; asunto: string; texto: string; html: string;
  pdfBytes: Uint8Array; filename: string;
}): Promise<EmailResult> {
  const fromName = "Compratelosv";

  // 0) SMTP de Zoho (transporte de la tienda @compratelosv.com)
  const zoho = await smtpZoho(opts).catch((e) => ({ ok: false as const, motivo: e instanceof Error ? e.message : String(e) }));
  if (zoho.ok) return zoho;

  // 1) Gmail API
  const token = await gmailAccessToken().catch(() => null);
  if (token) {
    const fromEmail = Deno.env.get("GMAIL_FROM") || "me";
    const mime = emailMime({ fromEmail, fromName, ...opts });
    const res = await fetch("https://gmail.googleapis.com/gmail/v1/users/me/messages/send", {
      method: "POST",
      headers: { Authorization: `Bearer ${token}`, "Content-Type": "application/json" },
      body: JSON.stringify({ raw: b64url(new TextEncoder().encode(mime)) }),
    });
    const data = await res.json();
    if (!res.ok) throw new Error(`Gmail API: ${data?.error?.message || res.status}`);
    return { ok: true, transport: "gmail_api", messageId: data.id as string };
  }

  // 2) Resend
  const key = Deno.env.get("RESEND_API_KEY");
  if (key) {
    const from = Deno.env.get("MAIL_FROM");
    if (!from) return { ok: false, motivo: "falta MAIL_FROM (remitente verificado en Resend)" };
    const res = await fetch("https://api.resend.com/emails", {
      method: "POST",
      headers: { Authorization: `Bearer ${key}`, "Content-Type": "application/json" },
      body: JSON.stringify({
        from: `${fromName} <${from}>`,
        to: [opts.toEmail],
        subject: opts.asunto,
        html: opts.html,
        attachments: [{ filename: opts.filename, content: b64(opts.pdfBytes) }],
      }),
    });
    const data = await res.json();
    if (!res.ok) throw new Error(`Resend: ${data?.message || res.status}`);
    return { ok: true, transport: "resend", messageId: data.id as string };
  }

  return { ok: false, motivo: `sin transporte de correo (Zoho: ${zoho.motivo}; Gmail y Resend sin configurar)` };
}

// --- SMTP de Zoho (smtp.zoho.com:465, TLS implícito, AUTH LOGIN) ---
async function smtpZoho(opts: {
  toEmail: string; asunto: string; texto: string; html: string;
  pdfBytes: Uint8Array; filename: string;
}): Promise<EmailResult> {
  const host = Deno.env.get("SMTP_HOST") || "smtp.zoho.com";
  const port = Number(Deno.env.get("SMTP_PORT") || 465);
  const user = Deno.env.get("SMTP_USER") || (await secreto("smtp_user")) || "ventas@compratelosv.com";
  const pass = Deno.env.get("SMTP_PASS") || (await secreto("smtp_password"));
  const from = Deno.env.get("SMTP_FROM") || user;
  if (!pass) return { ok: false, motivo: "falta contraseña SMTP (smtp_password)" };

  const mime = emailMime({
    fromEmail: from, fromName: "Compratelosv", toEmail: opts.toEmail,
    asunto: opts.asunto, texto: opts.texto, html: opts.html,
    pdfBytes: opts.pdfBytes, filename: opts.filename,
  });

  try {
    const conn = await Deno.connectTls({ hostname: host, port });
    const dec = new TextDecoder();
    let buf = "";
    const readLine = async (): Promise<string> => {
      const chunk = new Uint8Array(2048);
      while (!buf.includes("\n")) {
        const n = await conn.read(chunk);
        if (n === null) break;
        buf += dec.decode(chunk.subarray(0, n));
      }
      const i = buf.indexOf("\n");
      const line = i < 0 ? buf : buf.slice(0, i).replace(/\r$/, "");
      buf = i < 0 ? "" : buf.slice(i + 1);
      return line;
    };
    // lee una respuesta SMTP completa (salta las líneas intermedias del multi-línea)
    const response = async (): Promise<string> => {
      let line = await readLine();
      while (/^\d{3}-/.test(line)) line = await readLine();
      return line;
    };
    const write = (s: string) => conn.write(new TextEncoder().encode(s));
    const cmd = async (c: string, codes: number[]): Promise<string> => {
      await write(c + "\r\n");
      const line = await response();
      const code = Number(line.slice(0, 3));
      if (!codes.includes(code)) throw new Error(`SMTP ${line.trim().slice(0, 160)}`);
      return line;
    };

    await response(); // banner 220
    await cmd("EHLO compratelosv.com", [250]);
    await cmd("AUTH LOGIN", [334]);
    await write(b64(user) + "\r\n");
    await response(); // 334
    await write(b64(pass) + "\r\n");
    const auth = await response();
    if (!auth.startsWith("235")) throw new Error(`SMTP auth: ${auth.trim().slice(0, 160)}`);
    await cmd(`MAIL FROM:<${from}>`, [250]);
    await cmd(`RCPT TO:<${opts.toEmail}>`, [250, 251]);
    await cmd("DATA", [354]);
    const dotStuffed = mime.replace(/(^|\r\n)\./g, "$1..");
    await write(dotStuffed + "\r\n.\r\n");
    const done = await response();
    if (!done.startsWith("250")) throw new Error(`SMTP data: ${done.trim().slice(0, 160)}`);
    try { await write("QUIT\r\n"); } catch { /* noop */ }
    conn.close();
    return { ok: true, transport: "zoho_smtp", messageId: "" };
  } catch (e) {
    return { ok: false, motivo: e instanceof Error ? e.message : String(e) };
  }
}

Deno.serve(async (req) => {
  if (req.method !== "POST") return json({ error: "method not allowed" }, 405);

  const esperado = await secreto("wa_secret");
  if (!esperado || req.headers.get("x-wa-secret") !== esperado) return json({ error: "no autorizado" }, 401);

  let body: any;
  try { body = await req.json(); } catch { return json({ error: "json inválido" }, 400); }
  const { order_id, tipo = "CF", cliente_documento = null } = body ?? {};
  if (!order_id) return json({ error: "falta order_id" }, 400);

  const { data: o, error } = await sb.from("ts_orders")
    .select("id,code,status,total,customer_name,customer_phone,customer_email,user_id")
    .eq("id", order_id).maybeSingle();
  if (error || !o) return json({ error: "pedido no encontrado" }, 404);

  // Teléfono para WhatsApp y correo para el respaldo por email.
  let tel = normalizar(o.customer_phone);
  let email = String(o.customer_email ?? "").trim();
  if (o.user_id) {
    const { data: p } = await sb.from("ts_profiles").select("phone,email").eq("id", o.user_id).maybeSingle();
    tel = tel || normalizar(p?.phone ?? null);
    email = email || String(p?.email ?? "").trim();
  }
  const emailValido = /^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email) ? email : "";

  // Emisión idempotente: si ya existe, devuelve la misma numeración.
  const { data: fac, error: ef } = await sb.rpc("ts_emitir_factura", {
    p_order: order_id, p_tipo: tipo, p_cliente: null, p_doc: cliente_documento,
  });
  if (ef || !fac) return json({ error: "no se pudo emitir el comprobante", detalle: ef?.message ?? null }, 500);

  const emisor = {
    "Razón social": (await secreto("fiscal_nombre")) ?? "",
    "NIT": (await secreto("fiscal_nit")) ?? "",
    "NRC": (await secreto("fiscal_nrc")) ?? "",
    "Giro": (await secreto("fiscal_giro")) ?? "",
    "Dirección": (await secreto("fiscal_direccion")) ?? "",
    "Resolución": (await secreto("fiscal_resolucion")) ?? "",
  };

  const { data: items } = await sb.from("ts_order_items")
    .select("sku,name,unit_price,qty,line_total").eq("order_id", order_id);

  const pdfBytes = await construirPDF(o, fac, items ?? [], emisor);
  const ruta = `comprobantes/${fac.numero_completo}.pdf`;
  const filename = `Comprobante-${fac.numero_completo}.pdf`;

  const up = await sb.storage.from("ts-documentos").upload(ruta, pdfBytes, {
    contentType: "application/pdf", upsert: true,
  });
  if (up.error) return json({ error: "no se pudo subir el PDF", detalle: up.error.message }, 500);

  // Enlace firmado de 30 días: lo descargable que dura, no el adjunto (131047).
  const firmada = await sb.storage.from("ts-documentos").createSignedUrl(ruta, 30 * 86400);
  if (firmada.error || !firmada.data?.signedUrl) return json({ error: "no se pudo firmar la URL" }, 500);
  const link = firmada.data.signedUrl;

  // ---------- 1) WhatsApp: comprobante_link (enlace) → documento_pedido (aviso) → texto libre ----------
  const tok = (await secreto("whatsapp_token")) ?? "";
  const pn = (await secreto("whatsapp_phone_id")) ?? "";
  const lang = (await secreto("whatsapp_lang")) ?? "es";
  const nombre = primerNombre(o.customer_name);

  let waOk = false;
  let via = "";
  let waPlantilla: string | null = null;
  let waError: string | null = null;
  let waId: string | null = null;

  if (tok && pn && tel) {
    const enviar = async (payload: unknown) => {
      const r = await fetch(`https://graph.facebook.com/v20.0/${pn}/messages`, {
        method: "POST",
        headers: { Authorization: `Bearer ${tok}`, "Content-Type": "application/json" },
        body: JSON.stringify(payload),
      });
      const j = await r.json().catch(() => ({}));
      if (r.ok) return { ok: true, id: j?.messages?.[0]?.id as string };
      return { ok: false, code: j?.error?.code as number, error: `${j?.error?.code ?? r.status} ${j?.error?.message ?? ""}`.slice(0, 200) };
    };

    const esErrorPlantilla = (c: number | undefined) =>
      c === 132001 || c === 132000 || c === 132005 || c === 131047;

    // 1) comprobante_link (3 vars: nombre, pedido, enlace) — enlace clicable cuando esté aprobada
    const r1 = await enviar({
      messaging_product: "whatsapp", to: tel, type: "template",
      template: {
        name: "comprobante_link", language: { code: lang },
        components: [{ type: "body", parameters: [
          { type: "text", text: nombre },
          { type: "text", text: codigo(o) },
          { type: "text", text: link },
        ] }],
      },
    });
    if (r1.ok) {
      waOk = true; waId = r1.id ?? null; via = "plantilla"; waPlantilla = "comprobante_link";
    } else if (esErrorPlantilla(r1.code)) {
      // 2) documento_pedido (2 vars: nombre, pedido) — aviso sin enlace
      const r2 = await enviar({
        messaging_product: "whatsapp", to: tel, type: "template",
        template: {
          name: "documento_pedido", language: { code: lang },
          components: [{ type: "body", parameters: [
            { type: "text", text: nombre },
            { type: "text", text: codigo(o) },
          ] }],
        },
      });
      if (r2.ok) {
        waOk = true; waId = r2.id ?? null; via = "plantilla"; waPlantilla = "documento_pedido";
      } else {
        // 3) texto libre (solo dentro de la ventana de 24 h)
        const alt = await enviar({
          messaging_product: "whatsapp", to: tel, type: "text",
          text: { body: `Hola ${nombre}, acá está el comprobante de tu pedido ${codigo(o)}:\n${link}`, preview_url: true },
        });
        via = "texto libre";
        if (alt.ok) {
          waOk = true; waId = alt.id ?? null; waError = null;
        } else {
          waError = `${r1.error} | documento: ${r2.error} | texto: ${alt.error}`;
        }
      }
    } else {
      waError = r1.error ?? null;
    }

    await sb.from("ts_outbound_messages").insert({
      channel: "whatsapp", order_id: o.id, template: waPlantilla,
      template_lang: waPlantilla ? lang : null, phone: tel,
      body: `Comprobante de venta ${fac.numero_completo} (enlace) · pedido ${codigo(o)}`,
      status: waOk ? "enviado" : "error", provider_id: waOk ? waId : null,
      sent_at: waOk ? new Date().toISOString() : null, error: waError,
    });
  } else {
    waError = !tel ? "el pedido no tiene teléfono válido" : "faltan credenciales de WhatsApp";
  }

  // ---------- 2) Correo: PDF adjunto + enlace, si el cliente tiene email ----------
  let emailOk = false;
  let emailTransport: string | null = null;
  let emailMotivo: string | null = null;

  if (emailValido) {
    const asunto = `Comprobante de venta ${fac.numero_completo} · pedido ${codigo(o)}`;
    const texto = `Hola ${nombre}, adjuntamos el comprobante de venta ${fac.numero_completo} de tu pedido ${codigo(o)}.\n\n` +
      `También podés descargarlo desde este enlace:\n${link}\n\nGracias por comprar en Compratelosv.`;
    const html = `<div style="font-family:-apple-system,Segoe UI,Roboto,Arial,sans-serif;max-width:520px;margin:0 auto;padding:24px;color:#111">` +
      `<h2 style="margin:0 0 12px;font-size:20px">Comprobante de venta ${fac.numero_completo}</h2>` +
      `<p style="margin:0 0 12px;font-size:15px;line-height:1.6">Hola ${nombre}, adjuntamos el comprobante de tu pedido <b>${codigo(o)}</b> por <b>$${Number(fac.total ?? 0).toFixed(2)}</b>.</p>` +
      `<p style="margin:0 0 22px"><a href="${link}" style="display:inline-block;background:#111;color:#fff;text-decoration:none;padding:13px 22px;border-radius:9px;font-weight:700;font-size:15px">Descargar comprobante (PDF)</a></p>` +
      `<p style="margin:0;font-size:13px;color:#666;border-top:1px solid #eee;padding-top:14px">Si el botón no abre, copiá este enlace en tu navegador:<br><span style="word-break:break-all">${link}</span></p>` +
      `</div>`;

    const er = await enviarEmail({ toEmail: emailValido, asunto, texto, html, pdfBytes, filename })
      .catch((e) => ({ ok: false as const, motivo: e instanceof Error ? e.message : String(e) }));
    emailOk = er.ok;
    emailTransport = er.ok ? er.transport : null;
    emailMotivo = er.ok ? null : er.motivo;

    await sb.from("ts_outbound_messages").insert({
      channel: "email", order_id: o.id, template: null, phone: emailValido,
      body: `Comprobante de venta ${fac.numero_completo} (PDF adjunto) · pedido ${codigo(o)}`,
      status: emailOk ? "enviado" : "error", provider_id: emailOk ? (er as any).messageId : null,
      sent_at: emailOk ? new Date().toISOString() : null, error: emailMotivo,
    });
  }

  return json({
    enviado: waOk, via, comprobante: fac.numero_completo, tipo: fac.tipo,
    base: fac.base, iva: fac.iva, total: fac.total, telefono: tel, link,
    email: emailValido || null, email_enviado: emailOk, email_transport: emailTransport,
    email_motivo: emailMotivo, error: waError,
  });
});
