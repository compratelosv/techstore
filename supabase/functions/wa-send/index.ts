// supabase/functions/wa-send/index.ts
// Envía un WhatsApp del pedido por la Cloud API de Meta.
//
// Credenciales (en este orden): variables de entorno WHATSAPP_TOKEN / WHATSAPP_PHONE_ID,
// o el cofre de la base: ts_secrets('whatsapp_token') y ts_secrets('whatsapp_phone_id').
// Nadie en el navegador puede leer esas llaves: solo el admin las escribe.
//
// Body: { order_id, template, mode?: 'text' | 'template', to?: '503...' }
//   mode 'text'     -> mensaje libre (solo válido dentro de la ventana de 24 h o al número de prueba)
//   mode 'template' -> plantilla aprobada por Meta (producción)
//
// Siempre deja constancia en ts_outbound_messages, aunque todavía no haya credenciales.
import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

const CORS = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};
const json = (b: unknown, s = 200) =>
  new Response(JSON.stringify(b), { status: s, headers: { ...CORS, "Content-Type": "application/json" } });

const GRAPH = "https://graph.facebook.com/v25.0";
const ROLES_OK = ["admin", "operador", "cajero", "vendedor", "community_manager"];

// Deja constancia del intento. Si la tabla rechaza la fila, lo devuelve: nunca en silencio.
async function registrar(sb: any, fila: Record<string, unknown>): Promise<string | null> {
  const { error } = await sb.from("ts_outbound_messages").insert(fila);
  if (error) {
    console.error("no se pudo registrar el envío", error);
    return `no se pudo registrar: ${error.message}`;
  }
  return null;
}

type Ctx = {
  nombre: string;
  codigo: string;
  total: string;
  dia: string;
  franja: string;
  punto: string;
  direccion: string;
  esRetiro: boolean;
  link: string;
};

// Cada plantilla: texto legible + nombre exacto que debe existir en Meta + orden de variables.
const PLANTILLAS: Record<string, {
  meta: string;
  texto: (c: Ctx) => string;
  vars: (c: Ctx) => string[];
}> = {
  pedido_confirmado: {
    meta: "pedido_confirmado",
    texto: (c) => `Hola ${c.nombre}, recibimos tu pedido ${c.codigo} por ${c.total}.\n`
      + `${c.esRetiro ? `Lo retirás el ${c.dia} de ${c.franja} en ${c.punto}.` : `Te lo llevamos el ${c.dia} de ${c.franja}.`}\n`
      + `Te avisamos por acá cuando esté listo.`,
    vars: (c) => [c.nombre, c.codigo, c.total],
  },
  pedido_listo: {
    meta: "pedido_listo",
    texto: (c) => `Hola ${c.nombre}, tu pedido ${c.codigo} ya está listo.\n`
      + (c.esRetiro
        ? `Te esperamos el ${c.dia} de ${c.franja} en ${c.punto}.`
        : `Sale para tu dirección el ${c.dia} de ${c.franja}.`),
    vars: (c) => [c.nombre, c.codigo],
  },
  recordatorio_entrega: {
    meta: "recordatorio_entrega",
    texto: (c) => `Hola ${c.nombre}, hoy es tu entrega del pedido ${c.codigo}.\n`
      + `${c.esRetiro ? `De ${c.franja} en ${c.punto}.` : `De ${c.franja}, en ${c.direccion || "tu dirección"}.`}\n`
      + `Si no podés llegar, respondé REAGENDAR y te damos otra fecha.`,
    vars: (c) => [c.nombre, c.codigo, c.franja],
  },
  documento: {
    meta: "documento_pedido",
    texto: (c) => `Hola ${c.nombre}, acá está el documento de tu pedido ${c.codigo}:\n${c.link}\n\nGracias por comprar en TechStore SV.`,
    vars: (c) => [c.nombre, c.codigo, c.link],
  },
  // Prueba de conexión: no necesita pedido, solo un número.
  prueba: {
    meta: "prueba_conexion",
    texto: () => "Prueba de TechStore SV: la conexión con WhatsApp está funcionando. ✅",
    vars: () => [],
  },
  // Respuesta escrita a mano desde la bandeja. El texto llega en body.texto y se
  // valida abajo; no hay plantilla de Meta asociada.
  libre: {
    meta: "",
    texto: () => "",
    vars: () => [],
  },
};

function soloDigitos(t: string): string {
  return String(t ?? "").replace(/\D+/g, "");
}

// El Salvador: 8 dígitos -> 503 + número. Si ya viene con país, se respeta.
function telefonoE164(tel: string): string | null {
  const d = soloDigitos(tel);
  if (!d) return null;
  if (d.length === 8) return `503${d}`;
  if (d.length === 11 && d.startsWith("503")) return d;
  if (d.length >= 10) return d;
  return null;
}

const MESES = ["enero", "febrero", "marzo", "abril", "mayo", "junio", "julio",
  "agosto", "septiembre", "octubre", "noviembre", "diciembre"];
const DIAS = ["domingo", "lunes", "martes", "miércoles", "jueves", "viernes", "sábado"];

// '2026-12-05' -> 'sábado 5 de diciembre'
function diaHablado(iso: string | null): string {
  if (!iso) return "";
  const d = new Date(`${String(iso).slice(0, 10)}T12:00:00`);
  if (isNaN(d.getTime())) return "";
  return `${DIAS[d.getDay()]} ${d.getDate()} de ${MESES[d.getMonth()]}`;
}

// '14:00' -> '2:00 p.m.'
function horaHablada(h: string | null): string {
  if (!h) return "";
  const [h0, m] = String(h).split(":");
  const n = Number(h0);
  if (!Number.isFinite(n)) return "";
  return `${n % 12 || 12}:${m ?? "00"} ${n >= 12 ? "p.m." : "a.m."}`;
}

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: CORS });
  if (req.method !== "POST") return json({ error: "método no permitido" }, 405);

  const sb = createClient(
    Deno.env.get("SUPABASE_URL")!,
    Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!,
    { auth: { persistSession: false } },
  );

  try {
    // --- quién llama: personal de la tienda ---
    const auth = req.headers.get("Authorization") ?? "";
    const { data: { user } } = await sb.auth.getUser(auth.replace(/^Bearer\s+/i, ""));
    if (!user) return json({ error: "no autenticado" }, 401);

    const { data: perfil } = await sb.from("ts_profiles").select("role").eq("id", user.id).maybeSingle();
    if (!perfil || !ROLES_OK.includes(perfil.role)) {
      return json({ error: "solo el personal puede enviar WhatsApp" }, 403);
    }

    const body = await req.json();

    // --- Estado de la conexión: no manda mensajes, solo consulta el número ---
    // Sirve para distinguir "token vencido" de "Phone Number ID equivocado" sin
    // gastar un mensaje ni molestar a nadie.
    if (body.estado === true) {
      let t = Deno.env.get("WHATSAPP_TOKEN") ?? "";
      let p = Deno.env.get("WHATSAPP_PHONE_ID") ?? "";
      if (!t || !p) {
        const { data: sec } = await sb.from("ts_secrets")
          .select("key,value").in("key", ["whatsapp_token", "whatsapp_phone_id"]);
        const mapa = Object.fromEntries((sec ?? []).map((r: any) => [r.key, r.value]));
        t = t || mapa.whatsapp_token || "";
        p = p || mapa.whatsapp_phone_id || "";
      }
      if (!t || !p) {
        return json({ conectado: false, motivo: "faltan_credenciales", falta: [!t && "token", !p && "phone_id"].filter(Boolean) });
      }
      const r = await fetch(`${GRAPH}/${p}?fields=display_phone_number,verified_name,quality_rating`, {
        headers: { Authorization: `Bearer ${t}` },
      });
      const d = await r.json();
      if (d?.error) {
        const codigo = d.error.code ?? null;
        const motivo = codigo === 190 ? "token_vencido"
          : codigo === 133010 ? "numero_sin_registrar"   // el número no terminó el alta
          : codigo === 131030 ? "numero_no_en_lista"     // falta agregarlo a destinatarios de prueba
          : "error_meta";
        return json({ conectado: false, motivo, detalle: d.error.message ?? "", codigo });
      }
      return json({
        conectado: true,
        numero: d.display_phone_number ?? null,
        nombre: d.verified_name ?? null,
        calidad: d.quality_rating ?? null,
        phone_id: p,
      });
    }

    const orderId: string = body.order_id;
    const clave: string = body.template;
    const modo: string = body.mode === "template" ? "template" : "text";

    // 'libre' = respuesta escrita desde la bandeja: puede ir sin pedido, pero el texto
    // lo pone la persona, así que se valida aquí (Meta solo lo acepta dentro de las 24 h
    // siguientes al último mensaje del cliente, o al número de prueba).
    if (!orderId && clave !== "prueba" && clave !== "libre") return json({ error: "falta order_id" }, 400);
    const plantilla = PLANTILLAS[clave];
    if (!plantilla) {
      return json({ error: `plantilla desconocida: ${clave}`, disponibles: Object.keys(PLANTILLAS) }, 400);
    }

    const site = Deno.env.get("SITE_URL") ?? "https://compratelosv.github.io";
    let ctx: Ctx;
    let order: any = null;
    let prof: any = null;
    let telefonoCliente = "";

    if (clave === "prueba" || clave === "libre") {
      // Prueba de conexión: no toca ningún pedido.
      ctx = {
        nombre: "", codigo: "", total: "", dia: "", franja: "", punto: "",
        direccion: "", esRetiro: true, link: site,
      };
    } else {
      // --- datos del pedido (nunca se confía en el texto que manda el navegador) ---
      const { data: o } = await sb.from("ts_orders").select("*").eq("id", orderId).maybeSingle();
      if (!o) return json({ error: "pedido no encontrado" }, 404);
      order = o;

      const { data: p } = await sb.from("ts_profiles")
        .select("phone, full_name, email").eq("id", order.user_id).maybeSingle();
      prof = p;

      let dia = "", franja = "", punto = "", direccion = "";
      if (order.slot_id) {
        const { data: s } = await sb.from("ts_delivery_slots")
          .select("slot_date,start_time,end_time,point_id").eq("id", order.slot_id).maybeSingle();
        if (s) {
          dia = diaHablado(s.slot_date);
          franja = `${horaHablada(s.start_time)} a ${horaHablada(s.end_time)}`;
          const puntoId = order.pickup_point_id || s.point_id;
          if (puntoId) {
            const { data: pt } = await sb.from("ts_pickup_points")
              .select("name,address").eq("id", puntoId).maybeSingle();
            punto = pt?.name ?? "";
            direccion = pt?.address ?? "";
          }
        }
      }

      ctx = {
        nombre: (prof?.full_name || order.customer_name || "cliente").split(" ")[0],
        codigo: order.code,
        total: `$${Number(order.total ?? 0).toFixed(2)}`,
        dia,
        franja,
        punto,
        direccion,
        esRetiro: order.fulfillment === "retiro",
        link: `${site}/documento.html?order=${order.id}&tipo=ticket`,
      };
      telefonoCliente = prof?.phone || order.customer_phone || "";
    }

    let texto = plantilla.texto(ctx);
    if (clave === "libre") {
      texto = String(body.texto ?? "").trim();
      if (!texto) return json({ error: "falta el texto del mensaje" }, 400);
      if (texto.length > 1000) return json({ error: "el mensaje pasa de 1000 caracteres" }, 400);
      // Si la bandeja sabe a qué pedido pertenece la conversación, queda enlazado en el
      // registro (solo si el pedido existe: no se guardan ids inventados).
      if (orderId) {
        const { data: o2 } = await sb.from("ts_orders").select("id,user_id").eq("id", orderId).maybeSingle();
        if (o2) order = o2;
      }
    }
    const destino = telefonoE164(body.to || telefonoCliente);
    if (!destino) {
      return json({ error: "no hay un WhatsApp válido de destino", preview: texto }, 400);
    }

    // --- credenciales: entorno primero, luego el cofre de la base ---
    let token = Deno.env.get("WHATSAPP_TOKEN") ?? "";
    let phoneId = Deno.env.get("WHATSAPP_PHONE_ID") ?? "";
    let lang = Deno.env.get("WHATSAPP_LANG") ?? "";
    if (!token || !phoneId || !lang) {
      const { data: sec } = await sb.from("ts_secrets")
        .select("key,value").in("key", ["whatsapp_token", "whatsapp_phone_id", "whatsapp_lang"]);
      const mapa = Object.fromEntries((sec ?? []).map((r: any) => [r.key, r.value]));
      token = token || mapa.whatsapp_token || "";
      phoneId = phoneId || mapa.whatsapp_phone_id || "";
      lang = lang || mapa.whatsapp_lang || "";
    }
    // 'es' es el español genérico de Meta; si la plantilla se creó como español de un país
    // concreto (es_MX, es_ES...) se puede fijar con el secreto whatsapp_lang.
    lang = body.lang || lang || "es";

    const registro: Record<string, unknown> = {
      user_id: order?.user_id ?? null,
      order_id: order?.id ?? null,
      channel: "whatsapp",
      template: clave,
      phone: destino,
      body: texto,
    };

    if (!token || !phoneId) {
      const logErr = await registrar(sb, {
        ...registro,
        status: "sin_configurar",
        error: "Faltan WHATSAPP_TOKEN y/o WHATSAPP_PHONE_ID",
        attempts: 0,
      });
      return json({
        ok: false,
        status: "sin_configurar",
        mensaje: "Todavía no hay credenciales de Meta. El mensaje quedó en el buzón como pendiente.",
        preview: texto,
        destino,
        log_error: logErr,
      });
    }

    // --- envío ---
    const payload: Record<string, unknown> = modo === "template"
      ? {
        messaging_product: "whatsapp",
        to: destino,
        type: "template",
        template: {
          name: plantilla.meta,
          language: { code: lang },
          components: [{
            type: "body",
            parameters: plantilla.vars(ctx).map((t) => ({ type: "text", text: t })),
          }],
        },
      }
      : {
        messaging_product: "whatsapp",
        to: destino,
        type: "text",
        text: { body: texto, preview_url: true },
      };

    const r = await fetch(`${GRAPH}/${phoneId}/messages`, {
      method: "POST",
      headers: { Authorization: `Bearer ${token}`, "Content-Type": "application/json" },
      body: JSON.stringify(payload),
    });
    const salida = await r.json().catch(() => ({}));

    if (!r.ok) {
      const detalle = salida?.error?.message ?? `HTTP ${r.status}`;
      const logErr = await registrar(sb, {
        ...registro,
        status: "error",
        error: detalle,
        attempts: 1,
      });
      return json({
        ok: false,
        status: "error",
        error: detalle,
        codigo: salida?.error?.code ?? null,
        preview: texto,
        log_error: logErr,
      }, 502);
    }

    const wamid = salida?.messages?.[0]?.id ?? null;
    const logErr = await registrar(sb, {
      ...registro,
      status: "enviado",
      provider_id: wamid,
      sent_at: new Date().toISOString(),
      attempts: 1,
      template_lang: lang,
    });

    return json({ ok: true, status: "enviado", provider_id: wamid, modo, destino, preview: texto, log_error: logErr });
  } catch (e) {
    console.error("wa-send", e);
    return json({ error: e instanceof Error ? e.message : "error inesperado" }, 500);
  }
});
