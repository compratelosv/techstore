/* ============================================================
   ayuda.js — asistente de ayuda de la tienda
   ------------------------------------------------------------
   Motor determinista: responde SOLO con datos reales (catálogo,
   zonas de envío, puntos, estado del pedido). Si no lo sabe, lo
   dice y deriva a una persona. No usa modelos de lenguaje.

   Todo se pinta con textContent: no hay innerHTML en el hilo.
   ============================================================ */
import { sb, fmtDate, STATUS_LABEL } from './core.js?v=765845e7';

const CFG = {
  // Pendiente: número real de atención al cliente.
  whatsapp: '',
  maxMensajes: 40,
  // Respaldo: solo se usa si la agenda no se puede leer de la base.
  dias: 'miércoles y sábado',
  franjas: 'mañana 9:00–12:00 · tarde 14:00–17:00',
  codigoRe: /\bTEC[- ]?(\d{4,6})\b/i,
  claveHilo: 'ts_ayuda_hilo',
  claveFallos: 'ts_ayuda_sinrespuesta',
};

/* ---------- estado ---------- */
const datos = { productos: [], cats: new Map(), zonas: [], puntos: [], usuario: null, agenda: null };
const estado = { abierto: false, mensajes: 0, esperandoTel: null };
let cargado = false;
let cargando = null;

/* ---------- texto ---------- */
function norm(s) {
  return (s || '').toLowerCase().normalize('NFD').replace(/[\u0300-\u036f]/g, '');
}

const STOP = new Set(('de la el los las un una unos unas que hay tienes tiene tienen buscar busco quiero ' +
  'quisiera algo en con para por y o del al me mi te se lo es son esta este como cuanto cuanta cuesta ' +
  'vale precio porfa porfavor hola queda quedan quedaria producto algun alguna venden vende manejan mas ' +
  'muy gracias ver muestrame dame sabes saber su el la los').split(/\s+/));

function palabras(s) {
  return norm(s).split(/[^a-z0-9]+/).filter((w) => w && w.length > 1 && !STOP.has(w));
}

const dinero = (n) => '$' + Number(n || 0).toFixed(2);
const plural = (n, uno, varios) => (n === 1 ? uno : varios);

/* ---------- datos reales ---------- */
const DIAS = ['domingo', 'lunes', 'martes', 'miércoles', 'jueves', 'viernes', 'sábado'];

// La agenda se deriva de los cupos publicados: qué días hay, en qué franjas y
// en qué puntos. Si mañana cambia el calendario, el asistente lo dice solo.
function derivarAgenda(filas) {
  const fechas = [...new Set((filas || []).map((f) => f.date))].sort();
  if (!fechas.length) return null;

  const dows = [...new Set(fechas.map((f) => new Date(f + 'T12:00:00').getDay()))].sort();
  const bloques = {};
  (filas || []).forEach((f) => {
    if (!bloques[f.block]) bloques[f.block] = { desde: f.start, hasta: f.end };
    if (f.start < bloques[f.block].desde) bloques[f.block].desde = f.start;
    if (f.end > bloques[f.block].hasta) bloques[f.block].hasta = f.end;
  });

  const puntos = [...new Set((filas || []).map((f) => f.point_name).filter(Boolean))];
  const franjas = ['manana', 'tarde']
    .filter((b) => bloques[b])
    .map((b) => `${b === 'manana' ? 'mañana' : 'tarde'} ${bloques[b].desde}–${bloques[b].hasta}`);

  return {
    dias: dows.map((d) => DIAS[d]),
    franjas,
    puntos,
    proxima: fechas[0],
  };
}

async function cargarDatos() {
  if (cargado) return;
  if (cargando) return cargando;
  cargando = (async () => {
    const [prod, cats, zonas, puntos, cupos] = await Promise.all([
      sb.from('ts_products').select('id,sku,name,brand,price,stock,image_url,category_id').eq('active', true).limit(400),
      sb.from('ts_categories').select('*'),
      sb.from('ts_shipping_zones').select('name,cost,free_over').eq('active', true).order('cost'),
      sb.from('ts_pickup_points').select('*').eq('active', true).order('sort'),
      sb.rpc('ts_slots_available', { p_days: 90 }),
    ]);
    datos.cats = new Map((cats.data || []).map((c) => [c.id, c.name]));
    datos.productos = (prod.data || []).map((p) => {
      const cat = datos.cats.get(p.category_id) || '';
      return { ...p, cat, _b: norm([p.name, p.brand, cat].join(' ')) };
    });
    datos.zonas = zonas.data || [];
    datos.puntos = puntos.data || [];
    datos.agenda = cupos && !cupos.error ? derivarAgenda(cupos.data) : null;
    try {
      const s = await sb.auth.getSession();
      datos.usuario = s?.data?.session ? (await sb.auth.getUser()).data.user : null;
    } catch { datos.usuario = null; }
    cargado = true;
  })();
  return cargando;
}

/* ---------- búsqueda en catálogo ---------- */
// "audifonos" tiene que encontrar "Audífono": se prueban variantes de plural.
function variantes(w) {
  const v = new Set([w]);
  if (w.length > 3) {
    v.add(w.replace(/es$/, ''));
    v.add(w.replace(/s$/, ''));
    v.add(w + 's');
    v.add(w + 'es');
  }
  return [...v].filter((x) => x.length > 2);
}

function buscar(texto) {
  const ws = palabras(texto);
  const out = [];
  datos.productos.forEach((p) => {
    let score = 0;
    ws.forEach((w) => {
      if (/^\d+$/.test(w)) return;
      const vv = variantes(w);
      const golpea = (campo) => {
        const h = norm(campo || '');
        return vv.some((v) => h.includes(v));
      };
      if (golpea(p.name)) score += 4;
      if (golpea(p.brand)) score += 3;
      if (golpea(p.cat)) score += 2;
    });
    if (!ws.length || score < 2) return;
    out.push({ p, score });
  });
  out.sort((a, b) => {
    if (b.score !== a.score) return b.score - a.score;
    if ((b.p.stock > 0) !== (a.p.stock > 0)) return b.p.stock > 0 ? 1 : -1;
    return Number(a.p.price) - Number(b.p.price);
  });
  return out.map((o) => o.p);
}

/* ---------- pedidos ---------- */
async function pedidosDeSesion() {
  if (!datos.usuario) return [];
  const { data } = await sb.from('ts_orders')
    .select('code,status,total,created_at,fulfillment')
    .order('created_at', { ascending: false }).limit(3);
  return data || [];
}

async function rastrear(codigo, telefono) {
  const { data, error } = await sb.rpc('ts_track_public', { p_code: codigo, p_phone: telefono });
  if (error) return { error: 'No pude consultarlo ahora mismo. Probá en Rastreo o escribinos.' };
  if (!data) return { error: 'No encontramos ese pedido con ese código y teléfono.' };
  if (data.error) return { error: data.error };
  return { pedido: data };
}

function lineaPedido(d) {
  const est = STATUS_LABEL[d.status] || d.status;
  const cuando = d.created_at ? ` · ${fmtDate(d.created_at)}` : '';
  return `${d.code} — ${est}${cuando}`;
}

/* ---------- contexto de la página ---------- */
// En la ficha de un producto el asistente sabe de qué pieza se habla.
const SKU_ACTUAL = (() => {
  try { return new URLSearchParams(location.search).get('sku'); } catch { return null; }
})();

/* ---------- respuestas ---------- */
const CHIPS_INICIO = ['¿Cuánto cuesta el envío?', '¿Dónde entregan?', '¿Dónde está mi pedido?', 'Ver catálogo', 'Hablar con una persona'];
const chipsDeInicio = () => (SKU_ACTUAL
  ? ['¿Está disponible este producto?', '¿Cuánto cuesta el envío?', '¿Dónde entregan?', 'Hablar con una persona']
  : CHIPS_INICIO);

function respuestaSaludo() {
  return {
    texto: 'Hola. Soy el asistente de la tienda y respondo con lo que está publicado: catálogo, precios, stock, envíos y el estado de tu pedido.\n\nSi no lo sé, te lo digo y te paso con una persona.',
    chips: CHIPS_INICIO,
  };
}

function respuestaHorarios() {
  const a = datos.agenda;
  const diasTxt = a && a.dias.length
    ? (a.dias.length === 1 ? `el ${a.dias[0]}` : a.dias.slice(0, -1).join(', ') + ' y ' + a.dias.slice(-1))
    : CFG.dias;
  const franjasTxt = a && a.franjas.length
    ? a.franjas.map((f) => '· ' + f).join('\n')
    : '· ' + CFG.franjas.replace(' · ', '\n· ');
  return {
    texto: `Los días de entrega son ${diasTxt}:\n${franjasTxt}\n\nCada día se atiende un punto en la mañana y el otro en la tarde. El primer pedido de ese día decide qué punto va en cada franja; después, esa franja queda cerrada a ese punto.`,
    chips: ['¿Dónde entregan?', '¿Puedo cambiar mi entrega?', 'Hablar con una persona'],
  };
}

function respuestaPuntos() {
  if (datos.puntos.length) {
    const lista = datos.puntos.map((p) => '· ' + p.name + (p.address ? ` — ${p.address}` : '')).join('\n');
    return {
      texto: `Entregamos en estos puntos:\n${lista}\n\nCon el pedido elegís punto, día y hora.`,
      chips: ['¿Cuándo entregan?', '¿Cuánto cuesta el envío?', 'Hablar con una persona'],
    };
  }
  if (datos.agenda && datos.agenda.puntos.length) {
    return {
      texto: 'Puntos de entrega:\n' + datos.agenda.puntos.map((p) => '· ' + p).join('\n'),
      chips: ['¿Cuándo entregan?', 'Hablar con una persona'],
    };
  }
  return { texto: 'No pude leer los puntos de entrega ahora mismo. Probá de nuevo en un momento.', chips: ['¿Dónde está mi pedido?'] };
}

function respuestaEnvio() {
  if (!datos.zonas.length) {
    return { texto: 'No pude leer las tarifas de envío ahora mismo. El costo exacto aparece en el checkout según la zona.', chips: ['Ver catálogo'] };
  }
  const lista = datos.zonas.map((z) => {
    const gratis = z.free_over ? ` (gratis desde ${dinero(z.free_over)})` : '';
    return `· ${z.name}: ${dinero(z.cost)}${gratis}`;
  }).join('\n');
  return {
    texto: `Envío a domicilio:\n${lista}\n\nRetirar en punto no tiene costo. El total exacto se confirma en el checkout.`,
    chips: ['¿Dónde entregan?', '¿Dónde está mi pedido?', 'Hablar con una persona'],
  };
}

function respuestaReagenda() {
  return {
    texto: 'Sí, podés mover tu entrega una sola vez y hay que dejar el motivo.\n\nSe hace desde tu cuenta, en Mis pedidos, con el botón Reagendar. Después de ese cambio ya no se puede volver a mover, salvo que no llegues a la cita.',
    chips: ['¿Dónde está mi pedido?', 'Ver mis pedidos', 'Hablar con una persona'],
  };
}

function respuestaDanio() {
  return {
    texto: 'Si el producto llegó dañado, se abre un caso desde tu cuenta: en Mis pedidos, sobre el pedido, aparece la opción de reportarlo con fotos.\n\nDesde ahí elegís qué preferís (reemplazo o devolución) y podés seguir el caso por el chat. No hace falta que me cuentes los detalles acá.',
    chips: ['Ver mis pedidos', 'Hablar con una persona'],
  };
}

async function respuestaCupon() {
  if (!datos.usuario) {
    return { texto: 'Los cupones son por cuenta. Entrá a tu cuenta y ahí ves el tuyo, si tenés uno disponible.', chips: ['Ver mis pedidos', 'Hablar con una persona'] };
  }
  const { data } = await sb.rpc('ts_my_coupons');
  const c = (data || [])[0];
  if (!c) return { texto: 'Ahora mismo no tenés cupones disponibles en tu cuenta.', chips: ['Ver catálogo'] };
  return {
    texto: `Tenés un cupón de bienvenida: ${c.code} — ${Number(c.discount_value)}% de descuento en tu primera compra.\n\nSe aplica en el checkout.`,
    chips: ['Ver catálogo', 'Hablar con una persona'],
  };
}

function respuestaPersona() {
  const extra = CFG.whatsapp
    ? `\n\nWhatsApp: ${CFG.whatsapp}`
    : '\n\nEl canal de WhatsApp todavía no está configurado en el sistema, así que no te doy un número que no existe.';
  return {
    texto: 'Este asistente es automático y no reemplaza a una persona.' + extra,
    chips: ['¿Dónde está mi pedido?', '¿Puedo cambiar mi entrega?'],
  };
}

async function respuestaMisPedidos() {
  if (!datos.usuario) {
    return {
      texto: 'Para ver tus pedidos entrá a tu cuenta. Si solo querés el estado, dame el código del pedido (empieza con TEC-) y el teléfono con el que compraste.',
      chips: ['Ver mis pedidos', 'Hablar con una persona'],
    };
  }
  const lista = await pedidosDeSesion();
  if (!lista.length) return { texto: 'Todavía no tenés pedidos en esta cuenta.', chips: ['Ver catálogo'] };
  return {
    texto: 'Estos son tus últimos pedidos:\n' + lista.map((d) => '· ' + lineaPedido(d)).join('\n'),
    chips: ['Ver mis pedidos', '¿Puedo cambiar mi entrega?', 'Hablar con una persona'],
  };
}

function resumenBusqueda(lista, texto) {
  const top = lista.slice(0, 3);
  const disp = lista.filter((p) => Number(p.stock) > 0).length;
  const cab = lista.length === 1
    ? 'Encontré esta pieza:'
    : `Encontré ${lista.length} ${plural(lista.length, 'pieza', 'piezas')} (${disp} ${plural(disp, 'disponible', 'disponibles')})${lista.length > top.length ? '. Te muestro las más relevantes:' : ':'}`;
  return { texto: cab, productos: top, chips: ['¿Cuánto cuesta el envío?', 'Ver todo el catálogo', 'Hablar con una persona'] };
}

/* ---------- enrutador de intenciones ---------- */
async function responder(entrada) {
  const texto = String(entrada || '').trim();
  const t = norm(texto);

  if (estado.mensajes > CFG.maxMensajes) {
    return { texto: `Llegamos al límite de ${CFG.maxMensajes} mensajes en esta conversación. Recargá la página si querés seguir.`, chips: [] };
  }

  // 1) esperando el teléfono de un pedido
  if (estado.esperandoTel) {
    const tel = texto.replace(/[^0-9]/g, '');
    const codigo = estado.esperandoTel;
    if (tel.length < 7) {
      return { texto: 'Necesito el teléfono completo con el que hiciste el pedido (8 dígitos).', chips: ['Hablar con una persona'] };
    }
    estado.esperandoTel = null;
    const r = await rastrear(codigo, tel);
    if (r.error) return { texto: r.error, chips: ['Hablar con una persona'] };
    const d = r.pedido;
    const donde = d.fulfillment === 'retiro' ? 'Retiro en punto' : 'Envío a domicilio';
    return {
      texto: `Pedido ${d.code}\n· Estado: ${STATUS_LABEL[d.status] || d.status}\n· ${donde} · ${d.items_count} artículo(s)\n${d.guia ? `· Guía: ${d.guia}\n` : ''}${d.ready_at ? `· Listo desde: ${fmtDate(d.ready_at)}\n` : ''}${d.delivered_at ? `· Entregado: ${fmtDate(d.delivered_at)}` : ''}`.trim(),
      chips: ['¿Puedo cambiar mi entrega?', 'Hablar con una persona'],
    };
  }

  if (!texto || /^(hola|buenas|hey|buenos dias|buenas tardes|buenas noches|que tal)\b/.test(t) || t.length < 3) {
    return respuestaSaludo();
  }

  // 2) código de pedido escrito
  const mCod = texto.match(CFG.codigoRe);
  if (mCod) {
    const codigo = 'TEC-' + mCod[1];
    if (datos.usuario) {
      const { data } = await sb.from('ts_orders').select('id,code').eq('code', codigo).limit(1);
      if (data && data.length) {
        const r = await sb.rpc('ts_track_public', { p_code: codigo, p_phone: '' });
        // si el pedido es suyo y el rastreo público exige teléfono, se resuelve por la cuenta
        const det = await sb.rpc('ts_my_order_tracking', { p_order_id: data[0].id });
        if (!det.error && det.data) {
          const d = det.data;
          return {
            texto: `Pedido ${d.code || codigo}\n· Estado: ${STATUS_LABEL[d.status] || d.status}\n· Artículos: ${(d.items || []).length}`,
            chips: ['Ver mis pedidos', '¿Puedo cambiar mi entrega?'],
          };
        }
        if (r.pedido) {
          return { texto: `Pedido ${r.pedido.code} — ${STATUS_LABEL[r.pedido.status] || r.pedido.status}`, chips: ['Ver mis pedidos'] };
        }
      }
    }
    estado.esperandoTel = codigo;
    return { texto: `Para mostrarte el pedido ${codigo} necesito el teléfono con el que se hizo la compra.`, chips: [] };
  }

  // 3) estado del pedido
  if (/mi pedido|donde esta|rastre|seguimiento|ya llego|cuando llega|mi compra/.test(t)) {
    return respuestaMisPedidos();
  }

  // 4) horarios y puntos
  if (/horario|que dia|cuando entregan|cada cuando|dias de entrega|franja/.test(t)) return respuestaHorarios();
  if (/donde entregan|punto|direccion|sucursal|local|metrocentro|merliot/.test(t)) return respuestaPuntos();

  // 5) envío
  if (/envio|enviar|domicilio|zona|costo de envio|cuanto cuesta el envio|traer|mandan/.test(t)) return respuestaEnvio();

  // 6) reagendar / cancelar
  if (/reagend|cambiar (la |mi )?entrega|mover (la |mi )?cita|reprogram|cancelar/.test(t)) return respuestaReagenda();

  // 7) daños y contingencias
  if (/danad|roto|averiad|no funciona|falla|devolucion|reembolso|garantia|cambio de producto/.test(t)) return respuestaDanio();

  // 8) cupones
  if (/cupon|descuento|promo|bienvenida|oferta/.test(t)) return respuestaCupon();

  // 9) persona
  if (/persona|humano|asesor|whatsapp|telefono|contacto|agente|hablar con alguien|soporte/.test(t)) return respuestaPersona();

  // 9) la pieza que se está viendo en la ficha
  if (SKU_ACTUAL && /este producto|esta pieza|este articulo|este equipo|lo tienen|hay stock|esta disponible|tiene stock|me sirve/.test(t)) {
    const p = datos.productos.find((x) => x.sku === SKU_ACTUAL);
    if (p) {
      const disp = Number(p.stock);
      return {
        texto: `${p.name}\n· Precio: ${dinero(p.price)}\n· ${disp > 0 ? `Disponible: ${disp} ${plural(disp, 'unidad', 'unidades')}` : 'Sin stock en este momento'}\n\nCada pieza es única: el stock publicado es lo que queda.`,
        productos: [p],
        chips: ['¿Cuánto cuesta el envío?', '¿Dónde entregan?', 'Hablar con una persona'],
      };
    }
  }

  // 10) búsqueda en catálogo
  if (/catalogo|ver catalogo|que tienen|que venden|todo/.test(t) && palabras(texto).length === 0) {
    const top = datos.productos.filter((p) => Number(p.stock) > 0).slice(0, 3);
    return top.length ? resumenBusqueda(top, texto) : { texto: 'Ahora mismo no hay piezas publicadas con stock.', chips: ['Hablar con una persona'] };
  }

  const res = buscar(texto);
  if (res.length) return resumenBusqueda(res, texto);

  registrarFallo(texto);
  return {
    texto: 'No encontré eso en el catálogo publicado y prefiero no inventarlo.\n\nPuedo buscar por nombre, marca o categoría; o decirte el envío, los puntos, los horarios y el estado de un pedido.',
    chips: CHIPS_INICIO,
  };
}

/* ---------- memoria del hilo y preguntas sin responder ---------- */
function leerHilo() {
  try { return JSON.parse(sessionStorage.getItem(CFG.claveHilo) || '[]'); } catch { return []; }
}

function guardarHilo(item) {
  try {
    const h = leerHilo();
    h.push(item);
    sessionStorage.setItem(CFG.claveHilo, JSON.stringify(h.slice(-40)));
  } catch { /* cuota llena o modo privado: el chat sigue funcionando */ }
}

// Deja registro de lo que el asistente no supo contestar, para ampliar cobertura.
function registrarFallo(txt) {
  try {
    const f = JSON.parse(localStorage.getItem(CFG.claveFallos) || '[]');
    f.push({ t: String(txt).slice(0, 140), cuando: new Date().toISOString() });
    localStorage.setItem(CFG.claveFallos, JSON.stringify(f.slice(-50)));
  } catch { /* sin almacenamiento, no pasa nada */ }
}

const miniProducto = (p) => ({
  sku: p.sku, name: p.name, brand: p.brand, cat: p.cat,
  price: p.price, stock: p.stock, image_url: p.image_url,
});

function restaurarHilo(guardado) {
  guardado.forEach((m) => {
    if (!m || !m.texto) return;
    addMsg(m.rol === 'user' ? 'user' : 'bot', m.texto);
    if (m.productos && m.productos.length) addProductos(m.productos);
  });
  pintarChips(chipsDeInicio());
}

/* ---------- interfaz ---------- */
let lanzador, panel, hilo, form, input, chipsBox;

function el(tag, cls, txt) {
  const n = document.createElement(tag);
  if (cls) n.className = cls;
  if (txt != null) n.textContent = txt;
  return n;
}

function bajar() { hilo.scrollTop = hilo.scrollHeight; }

function addMsg(rol, texto) {
  const m = el('div', 'ay-msg ay-msg--' + rol, texto);
  hilo.appendChild(m);
  bajar();
  return m;
}

function addProductos(lista) {
  lista.forEach((p) => {
    const c = el('a', 'ay-prod');
    c.href = 'producto.html?sku=' + encodeURIComponent(p.sku || '');
    const img = el('img');
    img.src = p.image_url || 'assets/favicon.svg';
    img.alt = '';
    img.loading = 'lazy';
    const txt = el('div', 'ay-prod-txt');
    txt.appendChild(el('span', 'ay-prod-nombre', p.name));
    txt.appendChild(el('span', 'ay-prod-meta', [p.brand, p.cat].filter(Boolean).join(' · ') || 'Sin categoría'));
    txt.appendChild(el('span', 'ay-prod-precio', dinero(p.price)));
    if (Number(p.stock) <= 0) txt.appendChild(el('span', 'ay-agotado', 'Agotado'));
    c.appendChild(img);
    c.appendChild(txt);
    hilo.appendChild(c);
  });
  bajar();
}

function pintarChips(lista) {
  chipsBox.textContent = '';
  (lista || []).forEach((txt) => {
    const b = el('button', 'ay-chip', txt);
    b.type = 'button';
    const accion = () => {
      if (/^ver (el )?(catalogo|catálogo)|^ver todo/i.test(txt)) { location.href = 'index.html'; return; }
      if (/^ver mis pedidos/i.test(txt)) { location.href = 'cuenta.html'; return; }
      enviarTexto(txt);
    };
    b.addEventListener('click', accion);
    chipsBox.appendChild(b);
  });
}

function aviso() {
  hilo.appendChild(el('div', 'ay-aviso',
    'Asistente automático. Responde con el catálogo y los datos publicados; si no lo sabe, te lo dice.'));
}

function escribiendo() {
  const w = el('div', 'ay-msg ay-msg--bot');
  const e = el('div', 'ay-escribiendo');
  for (let i = 0; i < 3; i++) e.appendChild(el('span'));
  w.appendChild(e);
  hilo.appendChild(w);
  bajar();
  return w;
}

async function enviarTexto(txt) {
  txt = String(txt || '').trim();
  if (!txt) return;
  estado.mensajes++;
  addMsg('user', txt);
  guardarHilo({ rol: 'user', texto: txt });
  pintarChips([]);
  input.value = '';
  input.focus();

  const espera = escribiendo();
  const pausa = 220 + Math.min(txt.length * 5, 260);
  await new Promise((r) => setTimeout(r, pausa));
  let r;
  try {
    await cargarDatos();
    r = await responder(txt);
  } catch {
    r = { texto: 'Se me complicó leer los datos de la tienda. Probá de nuevo o escribinos.', chips: ['Hablar con una persona'] };
  }
  espera.remove();
  if (r.texto) addMsg('bot', r.texto);
  if (r.productos && r.productos.length) addProductos(r.productos);
  guardarHilo({ rol: 'bot', texto: r.texto || '', productos: (r.productos || []).map(miniProducto) });
  pintarChips(r.chips);
}

function abrir() {
  panel.hidden = false;
  lanzador.hidden = true;
  estado.abierto = true;
  let nuevo = false;
  if (!hilo.childElementCount) {
    aviso();
    const guardado = leerHilo();
    if (guardado.length) {
      restaurarHilo(guardado);        // retoma la conversación al navegar entre páginas
    } else {
      nuevo = true;
      addMsg('bot', 'Hola. Soy el asistente de la tienda: catálogo, precios, stock, envíos y estado de tu pedido. ¿Qué necesitás?');
      pintarChips(chipsDeInicio());
    }
  }
  input.focus();
  cargarDatos()
    .then(() => { if (nuevo) contextoInicial(); })
    .catch(() => {});
}

// Con sesión iniciada arranca sabiendo quién es y cómo va su pedido.
async function contextoInicial() {
  if (!datos.usuario) return;
  try {
    const crudo = String(datos.usuario.user_metadata?.full_name || datos.usuario.email || '');
    const nombre = crudo.split(' ')[0].split('@')[0];
    const lista = await pedidosDeSesion();
    const activo = lista.find((d) => !['entregado', 'cancelado', 'reembolsado'].includes(d.status));
    const partes = [];
    if (nombre) partes.push(`Hola, ${nombre}.`);
    if (activo) {
      const est = String(STATUS_LABEL[activo.status] || activo.status).toLowerCase();
      partes.push(`Tu pedido ${activo.code} está ${est}.`);
    } else if (lista.length) {
      partes.push(`Tu último pedido: ${lineaPedido(lista[0])}.`);
    }
    if (partes.length) {
      addMsg('bot', partes.join(' '));
      guardarHilo({ rol: 'bot', texto: partes.join(' ') });
    }
  } catch { /* si falla, el saludo genérico ya se mostró */ }
}

function cerrar() {
  panel.hidden = true;
  lanzador.hidden = false;
  estado.abierto = false;
  lanzador.focus();
}

function montar() {
  if (document.getElementById('ayLanzador')) return;

  lanzador = el('button', 'ay-lanzador');
  lanzador.append(el('span', 'ay-lanzador-txt', 'Ayuda'));
  lanzador.id = 'ayLanzador';
  lanzador.type = 'button';
  lanzador.setAttribute('aria-haspopup', 'dialog');
  lanzador.addEventListener('click', abrir);
  lanzador.appendChild(el('span', 'ay-punto'));

  panel = el('div', 'ay-panel');
  panel.id = 'ayPanel';
  panel.hidden = true;
  panel.setAttribute('role', 'dialog');
  panel.setAttribute('aria-modal', 'false');
  panel.setAttribute('aria-label', 'Asistente de ayuda');

  const cab = el('div', 'ay-cabecera');
  const bloque = el('div');
  bloque.appendChild(el('h2', 'ay-titulo', 'Atención al cliente'));
  bloque.appendChild(el('p', 'ay-sub', 'Asistente automático'));
  const btnCerrar = el('button', 'ay-cerrar', '✕');
  btnCerrar.type = 'button';
  btnCerrar.setAttribute('aria-label', 'Cerrar asistente');
  btnCerrar.addEventListener('click', cerrar);
  cab.appendChild(bloque);
  cab.appendChild(btnCerrar);

  hilo = el('div', 'ay-hilo');
  hilo.setAttribute('aria-live', 'polite');
  hilo.setAttribute('role', 'log');

  chipsBox = el('div', 'ay-chips');

  form = el('form', 'ay-form');
  input = el('input', 'ay-input');
  input.type = 'text';
  input.placeholder = 'Escribí tu pregunta…';
  input.setAttribute('aria-label', 'Mensaje para el asistente');
  input.maxLength = 240;
  const enviar = el('button', 'ay-enviar', 'Enviar');
  enviar.type = 'submit';
  form.appendChild(input);
  form.appendChild(enviar);
  form.addEventListener('submit', (ev) => { ev.preventDefault(); enviarTexto(input.value); });

  panel.appendChild(cab);
  panel.appendChild(hilo);
  panel.appendChild(chipsBox);
  panel.appendChild(form);

  document.body.appendChild(lanzador);
  document.body.appendChild(panel);

  document.addEventListener('keydown', (ev) => {
    if (ev.key === 'Escape' && estado.abierto) { cerrar(); return; }
    // el foco no se escapa del panel mientras está abierto
    if (ev.key === 'Tab' && estado.abierto) {
      const focos = panel.querySelectorAll('button, a[href], input, [tabindex]:not([tabindex="-1"])');
      if (!focos.length) return;
      const primero = focos[0];
      const ultimo = focos[focos.length - 1];
      if (ev.shiftKey && document.activeElement === primero) { ev.preventDefault(); ultimo.focus(); }
      else if (!ev.shiftKey && document.activeElement === ultimo) { ev.preventDefault(); primero.focus(); }
    }
  });

  // gancho para pruebas automatizadas
  window.__AYUDA = {
    responder, buscar, abrir, cerrar, enviarTexto,
    datos: () => datos,
    estado: () => estado,
    agenda: () => datos.agenda,
    fallos: () => { try { return JSON.parse(localStorage.getItem(CFG.claveFallos) || '[]'); } catch { return []; } },
  };
}

if (document.readyState === 'loading') document.addEventListener('DOMContentLoaded', montar);
else montar();
