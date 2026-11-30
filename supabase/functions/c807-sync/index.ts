// supabase/functions/c807-sync/index.ts
// Respaldo del webhook: consulta el historial de las guías abiertas y aplica
// los estados que falten. Se puede llamar desde un cron o a mano.
//
// - Solo personal de la tienda (o service_role con la cabecera interna).
// - Nunca inventa datos: lo que no devuelve C807, no se escribe.
import { createClient } from "https://esm.sh/@supabase/supabase-js@2";
import { c807 } from "../_shared/c807.ts";

const CORS = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};
const json = (b: unknown, s = 200) =>
  new Response(JSON.stringify(b), { status: s, headers: { ...CORS, "Content-Type": "application/json" } });

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: CORS });
  if (req.method !== "POST") return json({ error: "método no permitido" }, 405);

  const sb = createClient(
    Deno.env.get("SUPABASE_URL")!,
    Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!,
    { auth: { persistSession: false } },
  );

  try {
    const interno = req.headers.get("x-interno") === (Deno.env.get("C807_WEBHOOK_TOKEN") ?? "-");
    if (!interno) {
      const auth = req.headers.get("Authorization") ?? "";
      const { data: { user } } = await sb.auth.getUser(auth.replace(/^Bearer\s+/i, ""));
      if (!user) return json({ error: "no autenticado" }, 401);
      const { data: prof } = await sb.from("ts_profiles").select("role").eq("id", user.id).maybeSingle();
      if (!prof || !["admin", "manager"].includes(prof.role)) {
        return json({ error: "solo administración puede sincronizar" }, 403);
      }
    }

    const { data: abiertas, error } = await sb.from("ts_shipments")
      .select("id, guia, status_code, last_event_at")
      .eq("carrier", "c807")
      .not("guia", "is", null)
      .not("status_code", "eq", "15")
      .order("created_at", { ascending: false })
      .limit(50);
    if (error) return json({ error: error.message }, 500);

    const resumen: any[] = [];
    for (const s of abiertas ?? []) {
      const r = await c807(`/api/get_historia/${encodeURIComponent(s.guia)}`, { method: "GET" });
      if (!r.ok) {
        resumen.push({ guia: s.guia, error: `C807 ${r.status}`, respuesta: r.data });
        continue;
      }
      const eventos: any[] = Array.isArray(r.data) ? r.data : [];
      let aplicados = 0;
      for (const ev of eventos) {
        const codigo = String(ev.codigo ?? "");
        if (!["10", "11", "14", "15", "16"].includes(codigo)) continue;
        const { data, error: e2 } = await sb.rpc("ts_ship_apply_event", {
          p_guia: s.guia,
          p_codigo: codigo,
          p_estatus: ev.estatus ?? null,
          p_fecha: ev.fecha ? ev.fecha.replace(" ", "T") + "-06:00" : null,
          p_observaciones: ev.observaciones ?? null,
          p_lat: ev.latitud ? Number(ev.latitud) : null,
          p_lon: ev.longitud ? Number(ev.longitud) : null,
          p_pod: ev.pod ?? null,
          p_source: "sync",
        });
        if (e2) {
          resumen.push({ guia: s.guia, codigo, error: e2.message });
        } else if (data === "ok") {
          aplicados++;
        }
      }
      resumen.push({ guia: s.guia, eventos: eventos.length, aplicados });
    }

    return json({ ok: true, revisadas: (abiertas ?? []).length, resumen });
  } catch (e) {
    return json({ error: String((e as Error).message ?? e) }, 500);
  }
});
