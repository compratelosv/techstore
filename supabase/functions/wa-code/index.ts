// supabase/functions/wa-code/index.ts
// Envía un WhatsApp de texto libre (códigos de recuperación / verificación).
// Seguridad: cabecera x-wa-secret contra ts_secrets.wa_secret (igual que wa-avisos).
// Body: { to: '50371234567', texto: '...' }
import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

const json = (o: unknown, s = 200) =>
  new Response(JSON.stringify(o), { status: s, headers: { "Content-Type": "application/json" } });

const GRAPH = "https://graph.facebook.com/v25.0";

function normalizar(tel: string | null): string | null {
  if (!tel) return null;
  const d = String(tel).replace(/\D/g, "");
  if (d.length === 8) return "503" + d;
  if (d.length === 11 && d.startsWith("503")) return d;
  if (d.length > 11) return d.slice(-11);
  return d.length >= 10 ? d : null;
}

Deno.serve(async (req) => {
  if (req.method !== "POST") return json({ error: "method not allowed" }, 405);

  const sb = createClient(
    Deno.env.get("SUPABASE_URL")!,
    Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!,
    { auth: { persistSession: false } },
  );

  const { data: sec } = await sb.from("ts_secrets")
    .select("key,value").in("key", ["wa_secret", "whatsapp_token", "whatsapp_phone_id"]);
  const mapa: Record<string, string> = Object.fromEntries((sec ?? []).map((r: any) => [r.key, r.value]));

  const esperado = mapa.wa_secret;
  if (!esperado || req.headers.get("x-wa-secret") !== esperado) return json({ error: "no autorizado" }, 401);

  let body: any;
  try { body = await req.json(); } catch { return json({ error: "json inválido" }, 400); }

  const to = normalizar(body?.to);
  if (!to) return json({ error: "falta un teléfono válido" }, 400);
  const codigo = String(body?.codigo ?? "").trim();
  const template = String(body?.template ?? "").trim();
  const texto = String(body?.texto ?? "").trim();
  const textoFallback = String(body?.texto_fallback ?? "").trim();

  const token = mapa.whatsapp_token;
  const phoneId = mapa.whatsapp_phone_id;
  if (!token || !phoneId) {
    await sb.from("ts_outbound_messages").insert({
      channel: "whatsapp", phone: to, body: "(sin config)", status: "sin_configurar",
      error: "Faltan WHATSAPP_TOKEN / WHATSAPP_PHONE_ID", attempts: 0,
    });
    return json({ ok: false, status: "sin_configurar", error: "faltan credenciales de WhatsApp" }, 500);
  }

  const enviar = async (payload: any) => {
    const r0 = await fetch(`${GRAPH}/${phoneId}/messages`, {
      method: "POST",
      headers: { Authorization: `Bearer ${token}`, "Content-Type": "application/json" },
      body: JSON.stringify(payload),
    });
    const j0 = await r0.json().catch(() => ({}));
    return { r: r0, j: j0 };
  };
  const registrar = (reg: any) => sb.from("ts_outbound_messages").insert(reg);

  // 1) PLANTILLA de autenticación (sirve para clientes fríos)
  if (template && codigo) {
    const tpl = {
      name: template,
      language: { code: "es" },
      components: [
        { type: "body", parameters: [{ type: "text", text: codigo }] },
        { type: "button", sub_type: "url", index: "0", parameters: [{ type: "text", text: codigo }] },
      ],
    };
    const { r: rt, j: jt } = await enviar({ messaging_product: "whatsapp", to, type: "template", template: tpl });
    await registrar({
      channel: "whatsapp", phone: to, body: `[plantilla ${template}] código ${codigo}`,
      template, status: rt.ok ? "enviado" : "error",
      provider_id: rt.ok ? (jt?.messages?.[0]?.id ?? null) : null,
      sent_at: rt.ok ? new Date().toISOString() : null,
      error: rt.ok ? null : String(jt?.error?.message ?? `HTTP ${rt.status}`).slice(0, 200),
      attempts: 1,
    });
    if (rt.ok) return json({ ok: true, status: "enviado", modo: "template", to });
    if (!textoFallback && !texto) {
      return json({ ok: false, status: "error", modo: "template",
        error: jt?.error?.message ?? `HTTP ${rt.status}`, codigo: jt?.error?.code ?? null }, 502);
    }
  }

  // 2) TEXTO LIBRE (solo entrega dentro de la ventana de 24 h)
  const finalTexto = texto || textoFallback;
  if (!finalTexto) return json({ error: "falta texto o codigo+template" }, 400);
  if (finalTexto.length > 1000) return json({ error: "texto muy largo" }, 400);

  const { r, j } = await enviar({
    messaging_product: "whatsapp", to, type: "text",
    text: { preview_url: false, body: finalTexto },
  });
  await registrar({
    channel: "whatsapp", phone: to, body: finalTexto, template: null,
    status: r.ok ? "enviado" : "error",
    provider_id: r.ok ? (j?.messages?.[0]?.id ?? null) : null,
    sent_at: r.ok ? new Date().toISOString() : null,
    error: r.ok ? null : String(j?.error?.message ?? `HTTP ${r.status}`).slice(0, 200),
    attempts: 1,
  });

  if (!r.ok) return json({ ok: false, status: "error", modo: "texto",
    error: j?.error?.message ?? `HTTP ${r.status}`, codigo: j?.error?.code ?? null }, 502);
  return json({ ok: true, status: "enviado", modo: "texto", to });
});
