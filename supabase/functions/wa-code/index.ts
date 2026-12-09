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
  const texto = String(body?.texto ?? "").trim();
  if (!to) return json({ error: "falta un teléfono válido" }, 400);
  if (!texto) return json({ error: "falta el texto" }, 400);
  if (texto.length > 1000) return json({ error: "texto muy largo" }, 400);

  const token = mapa.whatsapp_token;
  const phoneId = mapa.whatsapp_phone_id;
  if (!token || !phoneId) {
    await sb.from("ts_outbound_messages").insert({
      channel: "whatsapp", phone: to, body: texto, status: "sin_configurar",
      error: "Faltan WHATSAPP_TOKEN / WHATSAPP_PHONE_ID", attempts: 0,
    });
    return json({ ok: false, status: "sin_configurar", error: "faltan credenciales de WhatsApp" }, 500);
  }

  const r = await fetch(`${GRAPH}/${phoneId}/messages`, {
    method: "POST",
    headers: { Authorization: `Bearer ${token}`, "Content-Type": "application/json" },
    body: JSON.stringify({ messaging_product: "whatsapp", to, type: "text", text: { preview_url: false, body: texto } }),
  });
  const j = await r.json().catch(() => ({}));

  await sb.from("ts_outbound_messages").insert({
    channel: "whatsapp", phone: to, body: texto, template: null,
    status: r.ok ? "enviado" : "error",
    provider_id: r.ok ? (j?.messages?.[0]?.id ?? null) : null,
    sent_at: r.ok ? new Date().toISOString() : null,
    error: r.ok ? null : String(j?.error?.message ?? `HTTP ${r.status}`).slice(0, 200),
    attempts: 1,
  });

  if (!r.ok) return json({ ok: false, status: "error", error: j?.error?.message ?? `HTTP ${r.status}`, codigo: j?.error?.code ?? null }, 502);
  return json({ ok: true, status: "enviado", to });
});
