// supabase/functions/admin-user-manage/index.ts
// Control total de una cuenta desde el panel, SOLO para el administrador.
// Exige que el admin reescriba su propia contrasena en cada operacion.
import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

const CORS = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};
const json = (b: unknown, s = 200) =>
  new Response(JSON.stringify(b), { status: s, headers: { ...CORS, "Content-Type": "application/json" } });

const CAMPOS_PERFIL = [
  "full_name", "phone", "role", "active", "scan_delivery",
  "phone_verified", "must_change_password", "nit", "nrc", "dui", "address", "billing_name",
];
const ROLES = ["admin", "operador", "vendedor", "cajero", "transportista", "contador", "community_manager", "cliente"];
const TEXTO = ["full_name", "phone", "nit", "nrc", "dui", "address", "billing_name"];
const BANDERAS = ["active", "scan_delivery", "phone_verified", "must_change_password"];

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: CORS });
  if (req.method !== "POST") return json({ error: "metodo no permitido" }, 405);

  try {
    const cabecera = req.headers.get("Authorization") ?? "";
    if (!cabecera.startsWith("Bearer ")) return json({ error: "sin sesion" }, 401);

    const url = Deno.env.get("SUPABASE_URL")!;
    const llavePublica = Deno.env.get("SUPABASE_ANON_KEY")!;
    const llaveServicio = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!;

    // 1. quien llama
    const cabecerasLlamante: Record<string, string> = {};
    cabecerasLlamante.Authorization = cabecera;

    const clienteLlamante = createClient(url, llavePublica, {
      global: { headers: cabecerasLlamante },
      auth: { persistSession: false },
    });
    const { data: quien, error: eQuien } = await clienteLlamante.auth.getUser();
    if (eQuien || !quien?.user) return json({ error: "sesion invalida" }, 401);
    const llamante = quien.user;

    // 2. privilegios
    const admin = createClient(url, llaveServicio, { auth: { persistSession: false } });

    const { data: perfil } = await admin
      .from("ts_profiles").select("role, email").eq("id", llamante.id).maybeSingle();
    if (perfil?.role !== "admin") return json({ error: "solo el administrador" }, 403);

    const body = await req.json().catch(() => ({}));
    const destino = body?.target_id;
    const claveAdmin = body?.admin_password;
    const profile = body?.profile;
    const correoNuevo = body?.new_email;
    const correoRepetido = body?.confirm_email;
    const claveNueva = body?.new_password;
    const motivo = body?.reason;

    if (!destino) return json({ error: "falta el usuario destino" }, 400);
    if (typeof claveAdmin !== "string" || claveAdmin.length < 6) {
      return json({ error: "Confirma con tu contrasena de administrador" }, 400);
    }
    if (typeof motivo !== "string" || motivo.trim().length < 8) {
      return json({ error: "Escribe el motivo (minimo 8 caracteres)" }, 400);
    }

    // 3. comprobar la contrasena del admin contra el servidor
    const cabecerasToken: Record<string, string> = {};
    cabecerasToken["Content-Type"] = "application/json";
    cabecerasToken.apikey = llavePublica;

    const intento = await fetch(url + "/auth/v1/token?grant_type=password", {
      method: "POST",
      headers: cabecerasToken,
      body: JSON.stringify({ email: perfil.email, password: claveAdmin }),
    });
    if (!intento.ok) return json({ error: "Contrasena de administrador incorrecta" }, 403);

    // 4. estado actual
    const { data: antes, error: eAntes } = await admin
      .from("ts_profiles").select("*").eq("id", destino).maybeSingle();
    if (eAntes) return json({ error: eAntes.message }, 400);
    if (!antes) return json({ error: "Ese usuario no existe" }, 404);

    const { data: cuenta } = await admin.auth.admin.getUserById(destino);
    const correoAntes = cuenta?.user?.email ?? antes.email;

    // 5. cambios de perfil
    const cambios: Record<string, unknown> = {};
    const detalle: string[] = [];

    if (profile && typeof profile === "object") {
      for (const campo of CAMPOS_PERFIL) {
        if (!(campo in profile)) continue;
        let valor: unknown = profile[campo];

        if (campo === "role" && !ROLES.includes(String(valor))) {
          return json({ error: "Rol invalido" }, 400);
        }
        if (BANDERAS.includes(campo)) valor = valor === true || valor === "true";
        if (TEXTO.includes(campo)) {
          valor = String(valor ?? "").trim();
          if (valor === "") valor = null;
        }

        if (antes[campo] !== valor) {
          cambios[campo] = valor;
          detalle.push(campo + ": " + formatear(antes[campo]) + " -> " + formatear(valor));
        }
      }
    }

    // el admin no puede quitarse el rol ni apagarse a si mismo
    if (destino === llamante.id) {
      if (cambios.role && cambios.role !== "admin") {
        return json({ error: "No puedes quitarte el rol de administrador" }, 400);
      }
      if (cambios.active === false) {
        return json({ error: "No puedes desactivar tu propia cuenta" }, 400);
      }
    }

    if (Object.keys(cambios).length) {
      const { error } = await admin.from("ts_profiles").update(cambios).eq("id", destino);
      if (error) return json({ error: error.message }, 400);
    }

    // 6. correo y contrasena
    const tocaCuenta: Record<string, unknown> = {};

    const correoAntesTexto = String(correoAntes).toLowerCase();
    if (typeof correoNuevo === "string" && correoNuevo.trim() && correoNuevo.trim().toLowerCase() !== correoAntesTexto) {
      const limpio = correoNuevo.trim().toLowerCase();
      if (!/^[^@\s]+@[^@\s]+\.[^@\s]+$/.test(limpio)) {
        return json({ error: "El correo no tiene forma valida" }, 400);
      }
      if (correoRepetido !== undefined && String(correoRepetido).trim().toLowerCase() !== limpio) {
        return json({ error: "Los dos correos no coinciden" }, 400);
      }
      tocaCuenta.email = limpio;
      tocaCuenta.email_confirm = true;
      detalle.push("email: " + correoAntes + " -> " + limpio);
    }

    if (typeof claveNueva === "string" && claveNueva.length) {
      if (claveNueva.length < 8) {
        return json({ error: "La contrasena nueva necesita 8 caracteres o mas" }, 400);
      }
      tocaCuenta.password = claveNueva;
      detalle.push("contrasena: cambiada por el administrador");
    }

    if (Object.keys(tocaCuenta).length) {
      const { error } = await admin.auth.admin.updateUserById(destino, tocaCuenta);
      if (error) return json({ error: "No se pudo actualizar la cuenta: " + error.message }, 400);

      const arrastre: Record<string, unknown> = {};
      if (tocaCuenta.email) arrastre.email = tocaCuenta.email;
      if (tocaCuenta.password) {
        // si el admin marco "pedir cambio al entrar", se respeta su eleccion
        if (!("must_change_password" in cambios)) arrastre.must_change_password = false;
        arrastre.password_changed_at = new Date().toISOString();
      }
      if (Object.keys(arrastre).length) {
        await admin.from("ts_profiles").update(arrastre).eq("id", destino);
      }
    }

    if (!detalle.length) return json({ ok: true, mensaje: "No habia nada que cambiar", detalle: [] });

    // 7. auditoria
    await admin.from("ts_admin_audit").insert({
      actor_id: llamante.id,
      actor_email: perfil.email,
      action: "user_full_edit",
      target_id: destino,
      target_email: cambios.email ?? correoAntes,
      reason: motivo.trim(),
      details: { cambios: detalle },
    });

    return json({ ok: true, detalle });
  } catch (e) {
    return json({ error: "Error interno: " + (e instanceof Error ? e.message : String(e)) }, 500);
  }
});

function formatear(v: unknown): string {
  if (v === null || v === undefined || v === "") return "vacio";
  if (typeof v === "boolean") return v ? "si" : "no";
  return String(v);
}
