// supabase/functions/wa-avisos/index.ts
// Avisos de WhatsApp del ciclo del pedido + TICKET de compra en PDF.
//
// Entrada: { order_id: uuid, evento: 'compra' | 'listo' | 'recordatorio' | 'entrega' | 'entregado' | 'en_camino' | 'ticket' }
// Seguridad: cabecera x-wa-secret contra ts_secrets.wa_secret.
//
// - Los avisos usan plantilla aprobada; si Meta todavía no la aprobó (132001)
//   caen a texto libre (solo válido dentro de la ventana de 24 h).
// - 'ticket' arma un PDF interno (sin valor fiscal), lo guarda en el bucket
//   privado ts-documentos y lo envía como enlace firmado en plantilla (el adjunto
//   directo lo rechaza Meta con 131047 fuera de la ventana de 24 h).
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

const primerNombre = (n: string | null) => (n ?? "cliente").trim().split(/\s+/)[0] || "cliente";
const codigo = (o: any) => String(o.code ?? "");
const dinero = (o: any) => Number(o.total ?? 0).toFixed(2);
const soles = (n: unknown) => `$${Number(n ?? 0).toFixed(2)}`;

const EVENTOS: Record<string, { plantilla: string; variables: (o: any) => string[]; texto: (o: any) => string; resumen: string }> = {
  compra: {
    plantilla: "pedido_confirmado",
    resumen: "Confirmación de compra al cliente",
    variables: (o) => [primerNombre(o.customer_name), codigo(o), dinero(o)],
    texto: (o) => `¡Gracias por tu compra, ${primerNombre(o.customer_name)}! 🛍️\n\nPedido *${codigo(o)}* por $${dinero(o)}.\nTe avisamos por acá cuando esté listo para entrega.`,
  },
  listo: {
    plantilla: "pedido_listo",
    resumen: "Aviso de pedido listo para entrega",
    variables: (o) => [primerNombre(o.customer_name), codigo(o)],
    texto: (o) => `Hola ${primerNombre(o.customer_name)}, tu pedido *${codigo(o)}* ya está listo 📦\nCoordinemos la entrega por este chat.`,
  },
  recordatorio: {
    plantilla: "recordatorio_entrega",
    resumen: "Recordatorio de entrega (día previo)",
    variables: (o) => [primerNombre(o.customer_name), codigo(o)],
    texto: (o) => `Hola ${primerNombre(o.customer_name)}, te recordamos la entrega de tu pedido *${codigo(o)}* para mañana.\nSi necesitás cambiarla, respondé este mensaje.`,
  },
  entrega: {
    plantilla: "entrega_hoy",
    resumen: "Aviso del día de entrega",
    variables: (o) => [primerNombre(o.customer_name), codigo(o)],
    texto: (o) => `Hola ${primerNombre(o.customer_name)}, hoy entregamos tu pedido *${codigo(o)}* 🚚\nTe avisamos cuando el repartidor salga.`,
  },
  entregado: {
    plantilla: "pedido_entregado_resena",
    resumen: "Entrega confirmada por el transportista",
    variables: (o) => [primerNombre(o.customer_name), codigo(o)],
    texto: (o) => `Hola ${primerNombre(o.customer_name)}, confirmamos la entrega de tu pedido *${codigo(o)}* por $${dinero(o)}. ¡Gracias por comprar en Compratelosv! Si querés contarnos cómo te fue, respondé este mensaje.`,
  },
  en_camino: {
    plantilla: "en_camino",
    resumen: "Aviso: pedido en camino con el transportista",
    variables: (o) => [primerNombre(o.customer_name), codigo(o), o.courier_name || "el repartidor"],
    texto: (o) => `Hola ${primerNombre(o.customer_name)}, tu pedido *${codigo(o)}* ya va en camino 🚚\nLo lleva ${o.courier_name || "el repartidor"}. Gracias por comprar en Compratelosv.`,
  },
};

function normalizar(tel: string | null): string | null {
  if (!tel) return null;
  const d = String(tel).replace(/\D/g, "");
  if (d.length === 8) return "503" + d;
  if (d.length === 11 && d.startsWith("503")) return d;
  if (d.length > 11) return d.slice(-11);
  return d.length >= 10 ? d : null;
}

async function credenciales(): Promise<{ tok: string; pn: string } | null> {
  const tok = (await secreto("whatsapp_token")) ?? "";
  const pn = (await secreto("whatsapp_phone_id")) ?? "";
  return tok && pn ? { tok, pn } : null;
}

async function enviar(cuerpo: unknown, c: { tok: string; pn: string }) {
  const r = await fetch(`https://graph.facebook.com/v20.0/${c.pn}/messages`, {
    method: "POST",
    headers: { Authorization: `Bearer ${c.tok}`, "Content-Type": "application/json" },
    body: JSON.stringify(cuerpo),
  });
  const j = await r.json().catch(() => ({}));
  if (r.ok) return { ok: true as const, id: j?.messages?.[0]?.id as string };
  return { ok: false as const, code: j?.error?.code as number, error: `${j?.error?.code ?? r.status} ${j?.error?.message ?? ""}`.slice(0, 200) };
}

// ---------- TICKET (documento interno, sin valor fiscal) ----------
async function construirTicket(o: any, items: any[]): Promise<Uint8Array> {
  const pdf = await PDFDocument.create();
  const page = pdf.addPage([595, 842]);
  const bold = await pdf.embedFont(StandardFonts.HelveticaBold);
  const reg = await pdf.embedFont(StandardFonts.Helvetica);
  const negro = rgb(0.07, 0.07, 0.07);
  const gris = rgb(0.42, 0.42, 0.42);

  page.drawText("COMPRATELOSV", { x: 48, y: 790, size: 20, font: bold, color: negro });
  page.drawText("TICKET DE COMPRA · documento interno, sin valor fiscal", { x: 48, y: 772, size: 8.5, font: reg, color: gris });
  page.drawText("compratelosv.com", { x: 48, y: 760, size: 8.5, font: reg, color: gris });

  const f = (d: Date) =>
    `${String(d.getDate()).padStart(2, "0")}/${String(d.getMonth() + 1).padStart(2, "0")}/${d.getFullYear()}`;
  const fecha = o.created_at ? f(new Date(o.created_at)) : f(new Date());
  const nombre = (o.customer_name || "Cliente") as string;
  const dir = [o.ship_line1, o.ship_city, o.ship_department].filter(Boolean).join(", ");

  page.drawLine({ start: { x: 48, y: 744 }, end: { x: 547, y: 744 }, thickness: 0.8, color: gris });
  page.drawText(`Pedido: ${codigo(o)}`, { x: 48, y: 724, size: 11, font: bold, color: negro });
  page.drawText(`Fecha: ${fecha}`, { x: 48, y: 708, size: 10, font: reg, color: negro });
  page.drawText(`Cliente: ${nombre}`.slice(0, 55), { x: 290, y: 708, size: 10, font: reg, color: negro });
  if (o.customer_phone) page.drawText(`Tel.: ${o.customer_phone}`, { x: 290, y: 692, size: 10, font: reg, color: negro });
  if (dir) page.drawText(`Entrega: ${dir}`.slice(0, 70), { x: 48, y: 692, size: 9, font: reg, color: negro });

  let y = 660;
  page.drawText("SKU", { x: 48, y, size: 8.5, font: bold, color: gris });
  page.drawText("PRODUCTO", { x: 130, y, size: 8.5, font: bold, color: gris });
  page.drawText("CANT", { x: 380, y, size: 8.5, font: bold, color: gris });
  page.drawText("P. UNIT", { x: 425, y, size: 8.5, font: bold, color: gris });
  page.drawText("TOTAL", { x: 495, y, size: 8.5, font: bold, color: gris });
  y -= 6;
  page.drawLine({ start: { x: 48, y }, end: { x: 547, y }, thickness: 0.5, color: gris });
  y -= 16;

  for (const it of items.slice(0, 22)) {
    page.drawText(String(it.sku ?? "").slice(0, 14), { x: 48, y, size: 9, font: reg, color: negro });
    page.drawText(String(it.name ?? "").slice(0, 44), { x: 130, y, size: 9, font: reg, color: negro });
    page.drawText(String(it.qty ?? 1), { x: 383, y, size: 9, font: reg, color: negro });
    page.drawText(soles(it.unit_price), { x: 425, y, size: 9, font: reg, color: negro });
    page.drawText(soles(it.line_total), { x: 495, y, size: 9, font: reg, color: negro });
    y -= 16;
  }
  if (items.length > 22) {
    page.drawText(`(+${items.length - 22} productos más)`, { x: 130, y, size: 8, font: reg, color: gris });
    y -= 14;
  }

  y -= 8;
  page.drawLine({ start: { x: 300, y }, end: { x: 547, y }, thickness: 0.5, color: gris });
  y -= 16;
  page.drawText("Subtotal", { x: 380, y, size: 10, font: reg, color: negro });
  page.drawText(soles(o.subtotal), { x: 495, y, size: 10, font: reg, color: negro });
  y -= 15;
  page.drawText("Envío", { x: 380, y, size: 10, font: reg, color: negro });
  page.drawText(soles(o.shipping_cost), { x: 495, y, size: 10, font: reg, color: negro });
  y -= 18;
  page.drawText("TOTAL", { x: 380, y, size: 11.5, font: bold, color: negro });
  page.drawText(soles(o.total), { x: 495, y, size: 11.5, font: bold, color: negro });

  page.drawText("Este ticket no es factura ni comprobante fiscal.", { x: 48, y: 92, size: 8.5, font: bold, color: negro });
  page.drawText("La factura de consumidor final o CCF se emite al confirmar la entrega.", { x: 48, y: 79, size: 8.5, font: reg, color: gris });
  page.drawText("Conservá este ticket para cualquier consulta sobre tu pedido.", { x: 48, y: 66, size: 8.5, font: reg, color: gris });

  return await pdf.save();
}

async function enviarTicket(o: any, c: { tok: string; pn: string }, tel: string) {
  const { data: items } = await sb.from("ts_order_items")
    .select("sku,name,unit_price,qty,line_total").eq("order_id", o.id);

  const pdfBytes = await construirTicket(o, items ?? []);
  const ruta = `tickets/${codigo(o)}.pdf`;

  const up = await sb.storage.from("ts-documentos").upload(ruta, pdfBytes, {
    contentType: "application/pdf", upsert: true,
  });
  if (up.error) { console.error("no se pudo subir el ticket", up.error.message); return { ok: false as const, error: up.error.message }; }

  const firmada = await sb.storage.from("ts-documentos").createSignedUrl(ruta, 30 * 86400);
  if (firmada.error || !firmada.data?.signedUrl) return { ok: false as const, error: "no se pudo firmar la URL" };
  const link = firmada.data.signedUrl;

  // Enlace firmado en plantilla 'comprobante_link' (el adjunto directo lo rebota Meta con 131047).
  const nombre = primerNombre(o.customer_name);
  const esErrorPlantilla = (code: number | undefined) =>
    code === 132001 || code === 132000 || code === 132005 || code === 131047;

  let res = await enviar({
    messaging_product: "whatsapp", to: tel, type: "template",
    template: {
      name: "comprobante_link", language: { code: "es" },
      components: [{ type: "body", parameters: [
        { type: "text", text: nombre },
        { type: "text", text: codigo(o) },
        { type: "text", text: link },
      ] }],
    },
  }, c);

  let via = "plantilla";
  let plantillaUsada: string | null = "comprobante_link";

  if (!res.ok && esErrorPlantilla(res.code)) {
    // fallback 1: documento_pedido (2 vars, aviso sin enlace)
    const r2 = await enviar({
      messaging_product: "whatsapp", to: tel, type: "template",
      template: {
        name: "documento_pedido", language: { code: "es" },
        components: [{ type: "body", parameters: [
          { type: "text", text: nombre },
          { type: "text", text: codigo(o) },
        ] }],
      },
    }, c);
    if (r2.ok) {
      res = r2;
      plantillaUsada = "documento_pedido";
    } else {
      // fallback 2: texto libre (solo dentro de la ventana de 24 h)
      const alt = await enviar({
        messaging_product: "whatsapp", to: tel, type: "text",
        text: { body: `Hola ${nombre}, acá está el ticket de tu pedido ${codigo(o)}:\n${link}`, preview_url: true },
      }, c);
      via = "texto libre";
      plantillaUsada = null;
      res = alt.ok ? alt : { ...alt, error: `${res.error} | documento: ${r2.error} | texto: ${alt.error}` };
    }
  }

  await sb.from("ts_outbound_messages").insert({
    channel: "whatsapp", order_id: o.id, template: plantillaUsada, template_lang: plantillaUsada ? "es" : null,
    phone: tel,
    body: `Ticket de compra (enlace) · pedido ${codigo(o)}`,
    status: res.ok ? "enviado" : "error", provider_id: res.ok ? res.id : null,
    sent_at: res.ok ? new Date().toISOString() : null, error: res.ok ? null : res.error,
  });

  return res;
}

// ---------- CONFIRMACIÓN DE LLEGADA (botones interactivos) ----------
// Mensaje interactivo con dos botones (solo uno seleccionable). Fuera de la
// ventana de 24 h Meta exige plantilla interactiva aprobada; si la rechaza,
// cae a texto libre numerado (1 = confirmo, 2 = reagendar) que el webhook
// también entiende.
async function enviarConfirmacion(o: any, c: { tok: string; pn: string }, tel: string) {
  const nombre = primerNombre(o.customer_name);
  const cod = codigo(o);
  const esErrorPlantilla = (code: number | undefined) =>
    code === 132001 || code === 132000 || code === 132005 || code === 131047;

  let res = await enviar({
    messaging_product: "whatsapp", to: tel, type: "interactive",
    interactive: {
      type: "button",
      body: { text: `Hola ${nombre}, hoy entregamos tu pedido *${cod}* 📦\nTocá una opción para confirmar tu asistencia.` },
      action: {
        buttons: [
          { type: "reply", reply: { id: `conf_${o.id}`, title: "Confirmo que llegaré" } },
          { type: "reply", reply: { id: `reag_${o.id}`, title: "Quiero reagendar" } },
        ],
      },
    },
  }, c);

  let via = "interactivo";

  if (!res.ok && esErrorPlantilla(res.code)) {
    const alt = await enviar({
      messaging_product: "whatsapp", to: tel, type: "text",
      text: { preview_url: false, body: `Hola ${nombre}, hoy entregamos tu pedido *${cod}* 📦\n\nRespondé:\n1️⃣ Confirmo que sí llegaré\n2️⃣ No podré asistir, quiero reagendar` },
    }, c);
    via = "texto libre";
    res = alt.ok ? alt : { ...alt, error: `${res.error} | texto: ${alt.error}` };
  }

  // 'template' se usa aquí como marcador interno para el dedupe del cron.
  await sb.from("ts_outbound_messages").insert({
    channel: "whatsapp", order_id: o.id, template: "confirmacion", template_lang: null,
    phone: tel, body: `Confirmación de asistencia · pedido ${cod}`,
    status: res.ok ? "enviado" : "error", provider_id: res.ok ? res.id : null,
    sent_at: res.ok ? new Date().toISOString() : null, error: res.ok ? null : res.error,
  });

  return { res, via };
}

Deno.serve(async (req) => {
  if (req.method !== "POST") return json({ error: "method not allowed" }, 405);

  const esperado = await secreto("wa_secret");
  if (!esperado || req.headers.get("x-wa-secret") !== esperado) return json({ error: "no autorizado" }, 401);

  let body: any;
  try { body = await req.json(); } catch { return json({ error: "json inválido" }, 400); }

  const { order_id, evento } = body ?? {};
  if (!order_id) return json({ error: "falta order_id" }, 400);
  if (evento !== "ticket" && evento !== "confirmacion" && !EVENTOS[String(evento)]) return json({ error: "evento inválido" }, 400);

  const { data: o, error } = await sb.from("ts_orders")
    .select("id,code,status,total,subtotal,shipping_cost,customer_name,customer_phone,ship_line1,ship_city,ship_department,user_id,created_at,courier_id")
    .eq("id", order_id).maybeSingle();
  if (error || !o) return json({ error: "pedido no encontrado", detalle: error?.message ?? null }, 404);

  // Nombre del transportista (para el aviso 'en_camino', que lo nombra al cliente).
  if ((o as any).courier_id) {
    const { data: cmp } = await sb.from("ts_profiles").select("full_name").eq("id", (o as any).courier_id).maybeSingle();
    (o as any).courier_name = cmp?.full_name ?? null;
  }

  let tel = normalizar(o.customer_phone);
  if (!tel && o.user_id) {
    const { data: p } = await sb.from("ts_profiles").select("phone").eq("id", o.user_id).maybeSingle();
    tel = normalizar(p?.phone ?? null);
  }

  const c = await credenciales();
  if (!c) return json({ error: "faltan credenciales de WhatsApp" }, 500);
  if (!tel) return json({ enviado: false, motivo: "el pedido no tiene teléfono válido" });

  if (evento === "ticket") {
    const res = await enviarTicket(o, c, tel);
    return json({ enviado: res.ok, tipo: "ticket", telefono: tel, error: res.ok ? null : res.error });
  }

  if (evento === "confirmacion") {
    const r = await enviarConfirmacion(o, c, tel);
    return json({ enviado: r.res.ok, via: r.via, telefono: tel, error: r.res.ok ? null : r.res.error });
  }

  if (String(o.status) === "cancelado" && evento !== "compra") return json({ omitido: "pedido cancelado" });

  const def = EVENTOS[String(evento)];
  let res = await enviar({
    messaging_product: "whatsapp", to: tel, type: "template",
    template: {
      name: def.plantilla, language: { code: "es" },
      components: [{ type: "body", parameters: def.variables(o).map((t) => ({ type: "text", text: t })) }],
    },
  }, c);

  let via = "plantilla";
  let plantillaUsada: string | null = def.plantilla;

  if (!res.ok && (res.code === 132001 || res.code === 132000 || res.code === 132005)) {
    const alt = await enviar({
      messaging_product: "whatsapp", to: tel, type: "text",
      text: { preview_url: false, body: def.texto(o) },
    }, c);
    via = "texto libre";
    plantillaUsada = alt.ok ? null : def.plantilla;
    res = alt.ok ? alt : { ...alt, error: `${res.error} | texto: ${alt.error}` };
  }

  await sb.from("ts_outbound_messages").insert({
    channel: "whatsapp", order_id: o.id, template: plantillaUsada, template_lang: plantillaUsada ? "es" : null,
    phone: tel, body: `${def.resumen} · pedido ${o.code}`,
    status: res.ok ? "enviado" : "error", provider_id: res.ok ? res.id : null,
    sent_at: res.ok ? new Date().toISOString() : null, error: res.ok ? null : res.error,
  });

  return json({ enviado: res.ok, via, plantilla: def.plantilla, telefono: tel, error: res.ok ? null : res.error });
});
