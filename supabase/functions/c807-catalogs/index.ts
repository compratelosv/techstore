// supabase/functions/c807-catalogs/index.ts
// Importa (o refresca) los catálogos de C807: departamentos, municipios y agencias.
// Es el primer paso antes de poder generar guías: los ids del catálogo son los que
// C807 acepta, y hoy la tienda guarda departamento/ciudad como texto libre.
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
    const auth = req.headers.get("Authorization") ?? "";
    const { data: { user } } = await sb.auth.getUser(auth.replace(/^Bearer\s+/i, ""));
    if (!user) return json({ error: "no autenticado" }, 401);
    const { data: prof } = await sb.from("ts_profiles").select("role").eq("id", user.id).maybeSingle();
    if (!prof || !["admin", "manager"].includes(prof.role)) {
      return json({ error: "solo administración puede importar catálogos" }, 403);
    }

    // ---------- departamentos ----------
    const deps = await c807("/catalogo/departamento", { method: "GET" });
    if (!deps.ok || !Array.isArray(deps.data)) {
      return json({ error: "C807 no devolvió departamentos", c807_status: deps.status, c807_respuesta: deps.data }, 502);
    }
    const filasDep = deps.data
      .map((d: any) => ({ id: Number(d.id), nombre: String(d.nombre ?? "").trim(), codigo: d.codigo ?? null, synced_at: new Date().toISOString() }))
      .filter((d: any) => Number.isFinite(d.id) && d.nombre);
    const upDep = await sb.from("ts_c807_departments").upsert(filasDep, { onConflict: "id" });
    if (upDep.error) return json({ error: "no se pudieron guardar los departamentos: " + upDep.error.message }, 500);

    // ---------- municipios (uno por departamento) ----------
    let totalMuni = 0;
    const fallos: any[] = [];
    for (const d of filasDep) {
      const ms = await c807(`/catalogo/municipio?departamento=${d.id}`, { method: "GET" });
      if (!ms.ok || !Array.isArray(ms.data)) { fallos.push({ departamento: d.id, status: ms.status }); continue; }
      const filas = ms.data
        .map((m: any) => ({ id: Number(m.id), department_id: d.id, nombre: String(m.nombre ?? "").trim(), synced_at: new Date().toISOString() }))
        .filter((m: any) => Number.isFinite(m.id) && m.nombre);
      if (!filas.length) continue;
      const up = await sb.from("ts_c807_municipalities").upsert(filas, { onConflict: "id" });
      if (up.error) { fallos.push({ departamento: d.id, error: up.error.message }); continue; }
      totalMuni += filas.length;
    }

    // ---------- agencias (no bloquea si falla) ----------
    let agencias = 0;
    const ag = await c807("/catalogo/agencia", { method: "GET" });
    if (ag.ok && Array.isArray(ag.data)) {
      const filasAg = ag.data
        .map((a: any) => ({
          id: Number(a.id), nombre: a.nombre ?? null, direccion: a.direccion ?? null,
          latitud: a.latitud ? Number(a.latitud) : null, longitud: a.longitud ? Number(a.longitud) : null,
          hora_apertura: a.hora_apertura ?? null, hora_cierre: a.hora_cierre ?? null,
          synced_at: new Date().toISOString(),
        }))
        .filter((a: any) => Number.isFinite(a.id));
      if (filasAg.length) {
        const up = await sb.from("ts_c807_agencies").upsert(filasAg, { onConflict: "id" });
        if (!up.error) agencias = filasAg.length;
      }
    }

    return json({
      ok: true,
      departamentos: filasDep.length,
      municipios: totalMuni,
      agencias,
      fallos,
    });
  } catch (e) {
    return json({ error: String((e as Error).message ?? e) }, 502);
  }
});
