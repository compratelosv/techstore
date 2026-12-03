// supabase/functions/wa-webhook/index.ts
// Receptor de los avisos de Meta (webhook de la Cloud API).
//
// GET  -> verificación de Meta: comparar hub.verify_token con el secreto guardado
//         y devolver hub.challenge en texto plano.
// POST -> eventos: estados de entrega (sent/delivered/read/failed) y mensajes
//         entrantes del cliente.
//
// Se despliega con --no-verify-jwt: Meta no manda JWT de Supabase.
// Nunca debe fallar en voz alta: si Meta recibe un 5xx reintenta y duplica eventos.
import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

const SB_URL = Deno.env.get("SUPABASE_URL")!;
const SB_KEY = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!;
const sb = createClient(SB_URL, SB_KEY, { auth: { persistSession: false } });

const ok = (b = "ok") => new Response(b, { status: 200, headers: { "Content-Type": "text/plain" } });
const texto = (t: string) => new Response(t, { status: 200, headers: { "Content-Type": "text/plain" } });

// El token de verificación puede venir por entorno o por el cofre de la base.
async function tokenEsperado(): Promise<string | null> {
  const env = Deno.env.get("WHATSAPP_VERIFY_TOKEN");
  if (env) return env;
  const { data } = await sb.from("ts_secrets").select("value").eq("key", "whatsapp_verify_token").maybeSingle();
  return data?.value ?? null;
}

// App Secret de Meta: sirve para comprobar que el aviso viene de Meta y no de cualquiera
// que conozca la URL. Si no está guardado, el webhook sigue funcionando pero avisa en el
// registro que no puede verificar la firma.
async function appSecret(): Promise<string | null> {
  const env = Deno.env.get("WHATSAPP_APP_SECRET");
  if (env) return env;
  const { data } = await sb.from("ts_secrets").select("value").eq("key", "whatsapp_app_secret").maybeSingle();
  return data?.value ?? null;
}

// Firma esperada: X-Hub-Signature-256 = "sha256=" + HMAC-SHA256(app_secret, cuerpo crudo).
async function firmaValida(crudo: ArrayBuffer, cabecera: string | null): Promise<boolean> {
  const secreto = await appSecret();
  if (!secreto) {
    console.warn("webhook sin App Secret guardado: no se puede verificar la firma");
    return true;
  }
  if (!cabecera) return false;
  const recibida = cabecera.replace(/^sha256=/i, "").trim().toLowerCase();
  const clave = await crypto.subtle.importKey(
    "raw", new TextEncoder().encode(secreto),
    { name: "HMAC", hash: "SHA-256" }, false, ["sign"],
  );
  const firma = new Uint8Array(await crypto.subtle.sign("HMAC", clave, crudo));
  const hex = Array.from(firma).map((b) => b.toString(16).padStart(2, "0")).join("");
  // comparación en tiempo constante: no filtra cuántos caracteres coinciden
  if (hex.length !== recibida.length) return false;
  let dif = 0;
  for (let i = 0; i < hex.length; i++) dif |= hex.charCodeAt(i) ^ recibida.charCodeAt(i);
  return dif === 0;
}

// Los estados de Meta no son los nuestros: se traducen al vocabulario del buzón.
const ESTADOS: Record<string, string> = {
  sent: "enviado",
  delivered: "entregado",
  read: "leido",
  failed: "error",
  deleted: "error",
};

Deno.serve(async (req) => {
  const url = new URL(req.url);

  // --- Verificación (Meta pregunta una sola vez al guardar el webhook) ---
  if (req.method === "GET") {
    const modo = url.searchParams.get("hub.mode");
    const recibido = url.searchParams.get("hub.verify_token") ?? "";
    const reto = url.searchParams.get("hub.challenge") ?? "";
    const esperado = await tokenEsperado();

    if (modo === "subscribe" && esperado && recibido === esperado) {
      return texto(reto);
    }
    console.warn("verificación rechazada", { modo, tieneToken: Boolean(esperado), coincide: recibido === esperado });
    return new Response("forbidden", { status: 403 });
  }

  if (req.method !== "POST") return new Response("method not allowed", { status: 405 });

  // --- Eventos ---
  // Se lee el cuerpo crudo primero: la firma se calcula sobre esos bytes exactos.
  const crudo = await req.arrayBuffer();
  if (!(await firmaValida(crudo, req.headers.get("x-hub-signature-256")))) {
    console.warn("firma del webhook inválida: se descarta el aviso");
    return new Response("firma inválida", { status: 401 });
  }

  let cuerpo: any;
  try {
    cuerpo = JSON.parse(new TextDecoder().decode(crudo));
  } catch {
    return ok(); // cuerpo ilegible: se acepta y se ignora
  }

  try {
    for (const entry of cuerpo?.entry ?? []) {
      for (const cambio of entry?.changes ?? []) {
        const v = cambio?.value ?? {};

        // a) Mensajes entrantes del cliente
        for (const m of v.messages ?? []) {
          const de = m.from as string;
          const nombre = v.contacts?.[0]?.profile?.name ?? null;
          const tipo = m.type ?? "text";
          const cuerpoTexto =
            m.text?.body ??
            m.button?.text ??
            m.interactive?.button_reply?.title ??
            m.interactive?.list_reply?.title ??
            (m.image ? "[imagen]" : m.audio ? "[audio]" : m.document ? "[documento]" : m.sticker ? "[sticker]" : null);

          // ¿El remitente es un cliente conocido? Se enlaza el pedido más reciente.
          const { data: perfil } = await sb
            .from("ts_profiles").select("id").eq("phone", de).maybeSingle();

          let order_id: string | null = null;
          if (perfil?.id) {
            const { data: pedido } = await sb
              .from("ts_orders").select("id").eq("user_id", perfil.id)
              .order("created_at", { ascending: false }).limit(1).maybeSingle();
            order_id = pedido?.id ?? null;
          }

          const { error } = await sb.from("ts_wa_inbox").insert({
            phone: de,
            name: nombre,
            body: cuerpoTexto,
            kind: tipo,
            provider_id: m.id ?? null,
            order_id,
            raw: m,
          });
          // provider_id es único: un reenvío de Meta no rompe nada
          if (error && !String(error.message).includes("duplicate")) {
            console.error("no se pudo guardar el entrante", error.message);
          }
        }

        // b) Estados de entrega de lo que enviamos
        for (const s of v.statuses ?? []) {
          const nuevo = ESTADOS[s.status as string];
          if (!nuevo || !s.id) continue;
          const errorTxt = s.errors?.[0]
            ? `${s.errors[0].code ?? ""} ${s.errors[0].title ?? ""}`.trim()
            : null;

          const parche: Record<string, unknown> = { status: nuevo };
          if (nuevo === "enviado") parche.sent_at = new Date().toISOString();
          if (errorTxt) parche.error = errorTxt;

          const { error } = await sb
            .from("ts_outbound_messages").update(parche).eq("provider_id", s.id);
          if (error) console.error("no se pudo actualizar el estado", error.message);
        }

        // c) Cambios de estado de la cuenta (violaciones, revisión)
        if (cambio?.field === "account_update") {
          console.log("account_update", JSON.stringify(v));
        }
      }
    }
  } catch (e) {
    // Aun con error interno se responde 200: si Meta reintenta, el mensaje se
    // duplica en la bandeja y no aporta nada.
    console.error("error procesando el webhook", e);
  }

  return ok();
});
