// supabase/functions/c807-create/index.ts
// Genera una guía de C807 (Xpress) para un pedido y la confirma.
// Solo personal de la tienda. El peso se pide en el panel (no está en el catálogo).
//
// Flujo: set_registro -> confirmar -> etiqueta PDF -> ts_ship_register
import { createClient } from "https://esm.sh/@supabase/supabase-js@2";
import { c807, nextPickupDate } from "../_shared/c807.ts";

const CORS = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};
const json = (b: unknown, s = 200) =>
  new Response(JSON.stringify(b), { status: s, headers: { ...CORS, "Content-Type": "application/json" } });

/** Umbral del cobro contra entrega (decisión comercial: > $1,000). */
const COD_UMBRAL = 1000;

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: CORS });
  if (req.method !== "POST") return json({ error: "método no permitido" }, 405);

  const sb = createClient(
    Deno.env.get("SUPABASE_URL")!,
    Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!,
    { auth: { persistSession: false } },
  );

  try {
    // ---------- 1. personal autenticado ----------
    const auth = req.headers.get("Authorization") ?? "";
    const { data: { user } } = await sb.auth.getUser(auth.replace(/^Bearer\s+/i, ""));
    if (!user) return json({ error: "no autenticado" }, 401);
    const { data: prof } = await sb.from("ts_profiles").select("role").eq("id", user.id).maybeSingle();
    if (!prof || !["admin", "manager", "cajero", "community_manager"].includes(prof.role)) {
      return json({ error: "solo el personal puede generar guías" }, 403);
    }

    // ---------- 2. datos del envío ----------
    const b = await req.json().catch(() => ({}));
    const order_id: string = b.order_id;
    const peso = Number(b.peso);
    const unidad: string = (b.unidad_medida ?? "LB").toUpperCase();
    const tipo_entrega: string = (b.tipo_entrega ?? "NRML").toUpperCase();
    const dept_id = b.dept_id === undefined || b.dept_id === null ? null : Number(b.dept_id);
    const muni_id = b.muni_id === undefined || b.muni_id === null ? null : Number(b.muni_id);

    if (!order_id) return json({ error: "falta order_id" }, 400);
    if (!Number.isFinite(peso) || peso <= 0) return json({ error: "el peso del paquete es obligatorio" }, 400);
    if (!["LB", "KG"].includes(unidad)) return json({ error: "unidad de medida inválida (LB o KG)" }, 400);
    if (!["NRML", "PLUS"].includes(tipo_entrega)) return json({ error: "tipo de entrega inválido" }, 400);

    const { data: order } = await sb.from("ts_orders").select("*").eq("id", order_id).maybeSingle();
    if (!order) return json({ error: "pedido no encontrado" }, 404);
    if (order.fulfillment !== "envio") return json({ error: "un pedido de retiro no lleva guía" }, 409);
    if (["cancelado", "reembolsado"].includes(order.status)) {
      return json({ error: `el pedido está ${order.status}` }, 409);
    }
    if (!dept_id || !muni_id) return json({ error: "faltan departamento y municipio del catálogo C807" }, 400);

    // Idempotencia: si ya tiene guía, no se crea otra.
    const { data: existente } = await sb.from("ts_shipments")
      .select("guia, solicitud, tracking_url, eta_min, eta_max")
      .eq("order_id", order_id).eq("carrier", "c807").not("guia", "is", null).maybeSingle();
    if (existente) return json({ ok: true, reutilizada: true, ...existente });

    const { data: items } = await sb.from("ts_order_items").select("name, qty").eq("order_id", order_id);
    const contenido = (items ?? []).map((i: any) => `${i.qty}x ${i.name}`).join(", ").slice(0, 480) || "Paquete";

    // ---------- 3. cobro contra entrega ----------
    // El tope de $1,000 de Wompi deja fuera los pedidos caros: se cobran al recibir.
    const total = Number(order.total ?? 0);
    const quiereCod = b.cod === true;
    const usarCod = quiereCod || (total > COD_UMBRAL && order.status === "pendiente_pago");
    const servicio = usarCod ? "CCE" : "SER";
    const montoCce = usarCod ? total : 0;

    // ---------- 4. crear la guía ----------
    const recolecta = b.recolecta_fecha ?? nextPickupDate();
    const guia = {
      orden: String(order.code).slice(0, 25),
      nombre: b.destinatario ?? order.customer_name ?? "Cliente",
      direccion: b.direccion ?? order.ship_line1 ?? "",
      telefono: b.telefono ?? order.customer_phone ?? "",
      correo: b.correo ?? order.customer_email ?? "",
      tipo_servicio: servicio,
      departamento_id: dept_id,
      municipio_id: muni_id,
      referencia: b.referencia ?? undefined,
      indicaciones: b.indicaciones ?? order.ship_notes ?? undefined,
      liquidacion_documentos: false,
      seguro: false,
      detalle: [{ peso, contenido, unidad_medida: unidad }],
      ...(usarCod ? { monto_cce: montoCce } : {}),
    };

    const creacion = await c807("/api/set_registro", {
      method: "POST",
      body: JSON.stringify({
        recolecta_fecha: recolecta,
        recolecta_comentario: b.comentario ?? `Pedido ${order.code} — TechStore`,
        tipo_entrega,
        guias: [guia],
      }),
    });

    if (!creacion.ok) {
      return json({
        error: "C807 rechazó la creación de la guía",
        c807_status: creacion.status,
        c807_respuesta: creacion.data,
      }, 502);
    }

    const detalle = creacion.data?.guias?.[0] ?? {};
    const numeroGuia: string = detalle.guia;
    const solicitud: string = creacion.data?.recolecta ?? "";
    if (!numeroGuia) return json({ error: "C807 no devolvió número de guía", c807_respuesta: creacion.data }, 502);

    // ---------- 5. confirmar la recolección ----------
    const confirmacion = await c807("/api/confirmar", {
      method: "PUT",
      body: JSON.stringify({
        recolecta_fecha: recolecta,
        recolecta_comentario: `Pedido ${order.code} — TechStore`,
        tipo_entrega,
        guias: [numeroGuia],
      }),
    });

    // ---------- 6. etiqueta PDF ----------
    let labelPath: string | null = null;
    try {
      const pdf = await c807("/api/get_pdf", {
        method: "POST",
        body: JSON.stringify({ guias: [numeroGuia] }),
      });
      const b64 = pdf.data?.pdf;
      if (pdf.ok && b64) {
        const bytes = Uint8Array.from(atob(b64), (c) => c.charCodeAt(0));
        const path = `${order.code}/${numeroGuia}.pdf`;
        const up = await sb.storage.from("ts_guias").upload(path, bytes, {
          contentType: "application/pdf",
          upsert: true,
        });
        if (!up.error) labelPath = path;
      }
    } catch {
      // la guía ya existe: sin etiqueta se puede imprimir desde el portal
    }

    // ---------- 7. registrar en la base ----------
    const { data: ship, error } = await sb.rpc("ts_ship_register", {
      p_order_id: order_id,
      p_guia: numeroGuia,
      p_solicitud: solicitud,
      p_tracking_url: detalle.seguimiento ?? null,
      p_eta_min: detalle.entrega_min ?? null,
      p_eta_max: detalle.entrega_max ?? null,
      p_servicio: servicio,
      p_tipo_entrega: tipo_entrega,
      p_peso: peso,
      p_unidad: unidad,
      p_cod: montoCce,
      p_dept_id: dept_id,
      p_muni_id: muni_id,
      p_destinatario: guia.nombre,
      p_direccion: guia.direccion,
      p_telefono: guia.telefono,
      p_label_path: labelPath,
      p_raw: { creacion: creacion.data, confirmacion: confirmacion.data, recolecta, peso, unidad, tipo_entrega },
    });
    if (error) return json({ error: "guía creada en C807 pero no registrada localmente", detalle: error.message, guia: numeroGuia }, 500);

    return json({
      ok: true,
      guia: numeroGuia,
      solicitud,
      tracking_url: detalle.seguimiento ?? null,
      eta_min: detalle.entrega_min ?? null,
      eta_max: detalle.entrega_max ?? null,
      servicio,
      cod: montoCce,
      confirmada: confirmacion.ok,
      etiqueta: labelPath,
      shipment: ship,
    });
  } catch (e) {
    return json({ error: String((e as Error).message ?? e) }, 500);
  }
});
