// supabase/functions/_shared/c807.ts
// Cliente de la API de C807 (Xpress).
//
// AUTENTICACIÓN (documentada en la sección "Courier", no en "Xpress"):
//   1) POST {ROOT}/admin.php/sesion/get_token  con  Authorization: Basic base64(usuario:clave)
//      -> { "access_token": "...", "token_type": "bearer" }   (caduca a las 24 h)
//   2) Todas las demás llamadas:  Authorization: Bearer <access_token>
//
// Secretos:
//   C807_USUARIO, C807_CLAVE     credenciales de API entregadas por C807
//   C807_ROOT                    por defecto https://app.c807.com
//   C807_AUTH / C807_AUTH_HEADER opcional: cabecera ya armada (si cambia el esquema)
//   C807_AUTH_QUERY              opcional: credenciales por query string

export const C807_ROOT = (Deno.env.get("C807_ROOT") ?? "https://app.c807.com").replace(/\/+$/, "");
export const C807_BASE = `${C807_ROOT}/guia.php`;

let tokenCache: { token: string; exp: number } | null = null;

async function pedirToken(): Promise<string> {
  const user = Deno.env.get("C807_USUARIO") ?? "";
  const pwd = Deno.env.get("C807_CLAVE") ?? "";
  if (!user || !pwd) throw new Error("faltan C807_USUARIO / C807_CLAVE");

  const r = await fetch(`${C807_ROOT}/admin.php/sesion/get_token`, {
    method: "POST",
    headers: { Authorization: "Basic " + btoa(`${user}:${pwd}`), Accept: "application/json" },
  });
  const txt = await r.text();
  if (!r.ok) {
    let detalle = txt.slice(0, 200);
    try { detalle = JSON.stringify(JSON.parse(txt)); } catch { /* texto plano */ }
    throw new Error(`C807 rechazó las credenciales (HTTP ${r.status}): ${detalle}`);
  }
  let j: any;
  try { j = JSON.parse(txt); } catch { throw new Error("C807 devolvió un token ilegible"); }
  const token = j.access_token;
  if (!token) throw new Error("C807 no devolvió access_token");
  // 24 h de vigencia; se renueva con margen de 5 minutos.
  tokenCache = { token, exp: Date.now() + 23 * 3600_000 + 55 * 60_000 };
  return token;
}

async function cabeceraAuth(force = false): Promise<Record<string, string>> {
  const fija = Deno.env.get("C807_AUTH");
  if (fija) return { [Deno.env.get("C807_AUTH_HEADER") ?? "Authorization"]: fija };
  const vigente = tokenCache && tokenCache.exp > Date.now() && !force;
  const token = vigente ? tokenCache!.token : await pedirToken();
  return { Authorization: "Bearer " + token };
}

export type C807Result = { status: number; ok: boolean; data: any };

export async function c807(path: string, init: RequestInit = {}, reintento = true): Promise<C807Result> {
  const url = new URL(C807_BASE + path);
  const q = Deno.env.get("C807_AUTH_QUERY");
  if (q) new URLSearchParams(q).forEach((v, k) => url.searchParams.set(k, v));

  const ctrl = new AbortController();
  const timer = setTimeout(() => ctrl.abort(), 25_000);
  try {
    const r = await fetch(url, {
      ...init,
      signal: ctrl.signal,
      headers: {
        "Content-Type": "application/json",
        Accept: "application/json",
        ...(await cabeceraAuth()),
        ...((init.headers as Record<string, string>) ?? {}),
      },
    });
    const txt = await r.text();
    let data: any;
    try { data = JSON.parse(txt); } catch { data = { raw: txt.slice(0, 800) }; }

    // Token vencido o revocado: se renueva una sola vez.
    if (r.status === 401 && reintento && !Deno.env.get("C807_AUTH")) {
      await cabeceraAuth(true);
      return c807(path, init, false);
    }
    return { status: r.status, ok: r.ok, data };
  } finally {
    clearTimeout(timer);
  }
}

/** Fecha local de El Salvador (UTC-6) en formato `Y-m-d H:i` que exige C807. */
export function svDateTime(offsetHours = 0, hour = 9): string {
  const now = new Date(Date.now() + offsetHours * 3600_000 - 6 * 3600_000);
  const d = new Date(Date.UTC(now.getUTCFullYear(), now.getUTCMonth(), now.getUTCDate(), hour, 0, 0));
  const p = (n: number) => String(n).padStart(2, "0");
  return `${d.getUTCFullYear()}-${p(d.getUTCMonth() + 1)}-${p(d.getUTCDate())} ${p(hour)}:00`;
}

/** Siguiente día hábil para la recolección: si ya pasó la hora de corte, mañana. */
export function nextPickupDate(hour = 9): string {
  const svNow = new Date(Date.now() - 6 * 3600_000);
  const afterCutoff = svNow.getUTCHours() >= 15;
  return svDateTime(afterCutoff ? 1 : 0, hour);
}
