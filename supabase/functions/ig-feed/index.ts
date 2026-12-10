// supabase/functions/ig-feed/index.ts
// Feed público de Instagram de la tienda: últimas fotos con caché de 1 h en ts_ig_media.
// Seguridad: verify_jwt=false (la tienda es anónima). Solo devuelve contenido PÚBLICO
// de la cuenta (media_url / permalink / caption). Las credenciales se leen con service role.
import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

const GRAPH = "https://graph.facebook.com/v25.0";
const TTL_MS = 60 * 60 * 1000; // 1 h de caché
const LIMIT = 9; // cuántas publicaciones traer

const CORS = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Methods": "GET, OPTIONS",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
};

const json = (o: unknown, s = 200) =>
  new Response(JSON.stringify(o), { status: s, headers: { "Content-Type": "application/json", ...CORS } });

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response(null, { status: 204, headers: CORS });
  if (req.method !== "GET") return json({ error: "method not allowed" }, 405);

  const sb = createClient(
    Deno.env.get("SUPABASE_URL")!,
    Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!,
    { auth: { persistSession: false } },
  );

  const { data: sec } = await sb.from("ts_secrets").select("key,value").in("key", ["ig_access_token"]);
  const token = (sec ?? []).find((r: any) => r.key === "ig_access_token")?.value ?? null;
  const { data: cfg } = await sb.from("ts_settings").select("value").eq("key", "social").maybeSingle();
  const igId = (cfg?.value?.instagram?.api?.ig_account_id ?? null) as string | null;

  if (!token || !igId) {
    return json({ ok: false, status: "sin_configurar", items: [], error: "Falta el token o el ID de la cuenta de Instagram" });
  }

  // ¿caché fresca?
  const { data: last } = await sb.from("ts_ig_media")
    .select("fetched_at").order("fetched_at", { ascending: false }).limit(1);
  const fresh = !!(last && last.length && last[0].fetched_at &&
    (Date.now() - new Date(last[0].fetched_at as string).getTime() < TTL_MS));

  if (!fresh) {
    const url = `${GRAPH}/${igId}/media?fields=id,media_type,media_url,thumbnail_url,permalink,caption,timestamp&limit=${LIMIT}&access_token=${encodeURIComponent(token)}`;
    const r = await fetch(url);
    const j = await r.json();
    if (r.ok && Array.isArray(j.data)) {
      const items = j.data.map((m: any, i: number) => ({
        ig_media_id: String(m.id),
        media_type: m.media_type ?? "IMAGE",
        media_url: m.thumbnail_url ?? m.media_url ?? null,
        thumbnail_url: m.thumbnail_url ?? null,
        permalink: m.permalink ?? null,
        caption: String(m.caption ?? "").slice(0, 500),
        taken_at: m.timestamp ? new Date(m.timestamp).toISOString() : null,
        position: i,
        fetched_at: new Date().toISOString(),
      }));
      if (items.length) {
        await sb.from("ts_ig_media").delete().neq("id", 0); // vaciar caché previa
        await sb.from("ts_ig_media").insert(items);
      }
    }
    // Si Meta falla, seguimos y devolvemos la caché anterior (aunque esté vieja).
  }

  const { data: rows } = await sb.from("ts_ig_media")
    .select("media_url,thumbnail_url,permalink,caption,media_type,taken_at")
    .order("position", { ascending: true });
  return json({ ok: true, status: "ok", items: rows ?? [] });
});
