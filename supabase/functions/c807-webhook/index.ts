// supabase/functions/c807-webhook/index.ts
// Recibe los cambios de estado que C807 envía a la URL configurada en su portal.
//
// Seguridad: C807 solo permite configurar cabeceras personalizadas (no firma
// criptográfica), así que la defensa es en capas:
//   1. cabecera x-token == C807_WEBHOOK_TOKEN (comparación en tiempo constante)
//   2. la guía debe existir en ts_shipments (guía desconocida = ignorada)
//   3. solo se aceptan los códigos 10, 11, 14, 15 y 16
//   4. idempotencia por (guía, código, fecha) en ts_shipment_events
//
// Se despliega con --no-verify-jwt: C807 no envía JWT de Supabase.
import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

const json = (b: unknown, s = 200) =>
  new Response(JSON.stringify(b), { status: s, headers: { "Content-Type": "application/json" } });

const CODIGOS_OK = new Set(["10", "11", "14", "15", "16"]);

function igualesSeguro(a: string, b: string): boolean {
  if (a.length !== b.length) return false;
  let diff = 0;
  for (let i = 0; i < a.length; i++) diff |= a.charCodeAt(i) ^ b.charCodeAt(i);
  return diff === 0;
}

Deno.serve(async (req) => {
  if (req.method !== "POST") return json({ error: "método no permitido" }, 405);

  const esperado = Deno.env.get("C807_WEBHOOK_TOKEN") ?? "";
  const recibido = req.headers.get("x-token") ?? req.headers.get("X-Token") ?? "";
  if (!esperado || !recibido || !igualesSeguro(esperado, recibido)) {
    return json({ error: "no autorizado" }, 401);
  }

  const sb = createClient(
    Deno.env.get("SUPABASE_URL")!,
    Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!,
    { auth: { persistSession: false } },
  );

  try {
    const e = await req.json().catch(() => null);
    if (!e || !e.guia) return json({ error: "evento inválido" }, 400);

    const codigo = String(e.codigo ?? "");
    if (!CODIGOS_OK.has(codigo)) {
      // Devolvemos 200: si respondemos error, C807 reintenta sin fin.
      return json({ ok: true, ignorado: `código ${codigo || "?"} no gestionado` });
    }

    const { data, error } = await sb.rpc("ts_ship_apply_event", {
      p_guia: String(e.guia),
      p_codigo: codigo,
      p_estatus: e.estatus ?? null,
      p_fecha: e.fecha ? e.fecha.replace(" ", "T") + "-06:00" : null,
      p_observaciones: e.observaciones ?? (e.devolucion ? "devolución" : null),
      p_lat: e.latitud ? Number(e.latitud) : null,
      p_lon: e.longitud ? Number(e.longitud) : null,
      p_pod: e.pod ?? null,
      p_source: "webhook",
    });

    if (error) return json({ error: error.message }, 500);
    return json({ ok: true, resultado: data });
  } catch (err) {
    return json({ error: String((err as Error).message ?? err) }, 500);
  }
});
