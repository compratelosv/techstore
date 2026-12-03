/* incidents.js — contingencias por daño antes de la entrega */
import { sb, money, esc, toast, errMessage, fmtDate, getUser, openDrawerUI, closeDrawerUI } from './core.js?v=765845e7';

export const SEV = {
  leve: 'Leve (solo estético)',
  moderado: 'Moderado',
  grave: 'Grave pero 100% funcional',
  no_funcional: 'No funcional (no sirve)',
};

export const INC_STATUS = {
  reportado: 'Reportado',
  esperando_datos: 'Faltan datos',
  necesita_datos: 'Faltan datos',
  autorizado: 'Autorizado',
  notificado: 'Aviso enviado',
  decidido: 'Cliente decidió',
  resuelto: 'Resuelto',
  anulado: 'Anulado',
  esperando_stock: 'Esperando stock',
  vence: 'Vencido',
};

const ACTION_LABEL = {
  aceptar_averia: 'Acepta el producto con descuento',
  descuento: 'Acepta el producto con descuento (se le descuenta)',
  sustituir: 'Pide sustitución por uno nuevo',
  cancelar_item: 'Cancela ese producto',
  cancelar_todo: 'Cancela todo el pedido',
  reembolso: 'Pide que le devuelvan el dinero',
};

/* tiempo que le queda al cliente para decidir, en rojo si apura */
const FASE = {
  ingreso_bodega: 'Ingreso a bodega',
  bodega_interna: 'Movimiento en bodega',
  entrega_transportista: 'Entrega al transportista',
  en_ruta: 'En ruta',
  entrega_cliente: 'Entrega al cliente',
};

function reloj(iso) {
  if (!iso) return '';
  const ms = new Date(iso).getTime() - Date.now();
  if (ms <= 0) return '<span style="color:#b91c1c;font-weight:700">plazo vencido</span>';
  const h = Math.floor(ms / 3600000);
  const m = Math.floor((ms % 3600000) / 60000);
  const txt = h >= 1 ? `${h} h ${m} min` : `${m} min`;
  const color = ms < 6 * 3600000 ? '#b91c1c' : ms < 12 * 3600000 ? '#b45309' : 'inherit';
  return `<span style="color:${color};font-weight:600">vence en ${txt}</span>`;
}

export const INC = { list: [], loaded: false, me: null, isAdmin: false, scope: 'abiertos' };

const $ = (s) => document.querySelector(s);

/* ---------------- carga ---------------- */
export async function loadIncidents(force = false, scope = null) {
  const usar = scope || INC.scope || 'abiertos';
  if (INC.loaded && !force && usar === INC.scope) return INC;
  const [rows, user] = await Promise.all([
    sb.rpc('ts_admin_incidents', { p_scope: usar }),
    getUser(),
  ]);
  INC.list = Array.isArray(rows.data) ? rows.data : [];
  // el agrupado (varios productos en un reporte) vive en la tabla
  if (INC.list.length) {
    const { data: g } = await sb.from('ts_incidents')
      .select('id, group_id')
      .in('id', INC.list.map((x) => x.id));
    const mapa = new Map((g || []).map((x) => [x.id, x.group_id]));
    INC.list.forEach((x) => { x.group_id = mapa.get(x.id) || null; });
  }
  INC.me = user?.id || null;
  INC.loaded = true;
  INC.scope = usar;
  return INC;
}

/* ---------------- drawer ---------------- */
function drawer({ title, subtitle = '', body = '', foot = '' }) {
  const d = $('#drawer');
  $('#dCode').textContent = title;
  $('#dMeta').innerHTML = subtitle;
  $('#dBody').innerHTML = body;
  $('#dFoot').innerHTML = foot;
  $('#dFoot').onclick = null;
  d.classList.remove('hidden');
  d.classList.add('open');
  d.setAttribute('aria-hidden', 'false');
  openDrawerUI();
  $('#dBody').scrollTop = 0;
}
function closeDrawer() {
  const d = $('#drawer');
  d.classList.remove('open');
  d.setAttribute('aria-hidden', 'true');
  closeDrawerUI();
}

/* ---------------- lista ---------------- */
export function renderIncidents() {
  // primero lo más grave, y a igual gravedad, lo que vence antes
  const PESO = { no_funcional: 0, grave: 1, moderado: 2, leve: 3 };
  const inc = [...INC.list].sort((a, b) => {
    const pa = PESO[a.severity] ?? 9, pb = PESO[b.severity] ?? 9;
    if (pa !== pb) return pa - pb;
    const ea = a.expires_at ? new Date(a.expires_at).getTime() : Infinity;
    const eb = b.expires_at ? new Date(b.expires_at).getTime() : Infinity;
    return ea - eb;
  });
  // varios productos del mismo reporte = una sola tarjeta
  const grupos = new Map();
  for (const i of inc) {
    const g = i.group_id || i.id;
    if (!grupos.has(g)) grupos.set(g, []);
    grupos.get(g).push(i);
  }
  const todos = [...grupos.values()];
  const pendiente = ['reportado', 'esperando_datos', 'necesita_datos'];

  const porAprobar = todos.filter((g) => g.some((i) => i.requires_approval && pendiente.includes(i.status)));
  const conCliente = todos.filter((g) => g.some((i) => ['notificado', 'decidido'].includes(i.status)));
  const esperando = todos.filter((g) => g.some((i) => i.status === 'esperando_stock'));
  const resueltos = todos.filter((g) => g.every((i) => i.status === 'resuelto'));

  const k = document.getElementById('incKpis');
  if (k) k.innerHTML = `
    <div class="kpi"><span class="k-label">Esperan mi visto bueno</span><b>${porAprobar.length}</b></div>
    <div class="kpi"><span class="k-label">Con el cliente</span><b>${conCliente.length}</b></div>
    <div class="kpi"><span class="k-label">Esperando stock</span><b>${esperando.length}</b></div>
    <div class="kpi"><span class="k-label">Resueltos</span><b>${resueltos.length}</b></div>`;

  const vacio = document.getElementById('incEmpty');
  if (vacio) vacio.hidden = inc.length > 0;

  const box = document.getElementById('incList');
  if (!box) return;

  box.innerHTML = todos.map((grupo) => {
    const i = grupo[0];
    const varios = grupo.length > 1;
    const idsDe = (arr) => arr.map((x) => x.id).join(',');
    const aprob = grupo.filter((x) => x.requires_approval && pendiente.includes(x.status));
    const enviar = grupo.filter((x) => ['reportado', 'autorizado'].includes(x.status) && !x.requires_approval);
    const anular = INC.isAdmin ? grupo.filter((x) => !['resuelto', 'anulado'].includes(x.status)) : [];
    const ejecutar = grupo.filter((x) => x.status === 'decidido');
    const efectivo = grupo.filter((x) => x.compensation_mode === 'efectivo' && !x.cash_paid_at);
    const enJuego = grupo.reduce((s, x) => s + Number(x.unit_price || 0) * (Number(x.qty) || 1), 0);
    const vence = grupo.map((x) => x.expires_at).filter(Boolean).sort((a, b) => new Date(a) - new Date(b))[0];

    return `<div class="inc-item" data-id="${i.id}" data-ids="${idsDe(grupo)}">
      <div class="inc-head">
        <div style="min-width:0">
          <div class="inc-title">${esc(i.product_name || 'Producto')}${varios ? ` <span class="small" style="opacity:.7">y ${grupo.length - 1} más</span>` : ''}
            <span class="inc-sev ${esc(i.severity)}">${esc(SEV[i.severity] || i.severity)}</span>
            ${aprob.length ? '<span class="inc-gate">Requiere mi aprobación</span>' : ''}
          </div>
          <div class="small muted">${esc(i.order_code)} · ${esc(i.customer || '')}${i.phone ? ' · ' + esc(i.phone) : ''}</div>
          <div class="small muted">${i.courier ? '🛵 ' + esc(i.courier) + ' · ' : ''}${i.units_damaged || 1} u. con daño · stock hoy: ${i.stock_hoy ?? '—'}${enJuego ? ' · en juego: ' + money(enJuego) : ''}</div>
          <div class="small" style="margin-top:.25rem">${esc(i.description || '')}</div>
          ${i.phase ? `<div class="small muted">📍 ${esc(FASE[i.phase] || i.phase)}${i.area_responsable ? ' · responde: ' + esc(i.area_responsable) : ''}</div>` : ''}
          ${varios ? `<div style="margin:.35rem 0;padding:.45rem .6rem;border-left:3px solid #fdba74;background:#fffbf5">
            <div class="small" style="font-weight:700">${grupo.length} productos en este reporte</div>
            ${grupo.map((x) => `<div class="small">${esc(x.product_name)} · ${esc(SEV[x.severity] || x.severity)}${Number(x.discount_amount) ? ' · ' + money(x.discount_amount) : ''}</div>`).join('')}
          </div>` : ''}
          ${i.approval_reason ? `<div class="small" style="color:#b45309">⚠ ${esc(i.approval_reason)}</div>` : ''}
          ${i.customer_action ? `<div class="small" style="margin-top:.2rem">El cliente eligió: <b>${esc(ACTION_LABEL[i.customer_action] || i.customer_action)}</b>${i.compensation_mode ? ' · ' + esc(i.compensation_mode) : ''}${i.discount_amount ? ' · ' + money(i.discount_amount) : ''}</div>` : ''}
        </div>
        <div class="inc-right">
          <span class="inc-estado ${esc(i.status)}">${esc(INC_STATUS[i.status] || i.status)}</span>
          ${vence ? `<span class="small muted">${reloj(vence)}</span>` : ''}
        </div>
      </div>
      <div class="inc-foot">
        <button class="btn sm ghost" data-inc-chat="${i.id}" type="button">💬 Conversación</button>
        <button class="btn sm ghost" data-open-inc="${i.id}" type="button">Ver ficha</button>
        ${enviar.length ? `<button class="btn sm primary" data-inc-offer="${idsDe(enviar)}" type="button">Enviar al cliente${enviar.length > 1 ? ' (' + enviar.length + ')' : ''}</button>` : ''}
        ${aprob.length && INC.isAdmin ? `<button class="btn sm primary" data-inc-ok="${idsDe(aprob)}" type="button">Aprobar${aprob.length > 1 ? ' (' + aprob.length + ')' : ''}</button>` : ''}
        ${anular.length ? `<button class="btn sm ghost" data-inc-no="${idsDe(anular)}" type="button">Anular</button>` : ''}
        ${ejecutar.length ? `<button class="btn sm primary" data-inc-exec="${idsDe(ejecutar)}" type="button">Ejecutar${ejecutar.length > 1 ? ' (' + ejecutar.length + ')' : ''}</button>` : ''}
        ${efectivo.length ? `<button class="btn sm" data-inc-cash="${idsDe(efectivo)}" type="button" style="background:#fef3c7;border-color:#fbbf24">💵 Marcar efectivo entregado</button>` : ''}
      </div>
    </div>`;
  }).join('');

  box.querySelectorAll('.inc-item').forEach((el) => {
    const attrIds = (name) => (el.querySelector(`[data-inc-${name}]`)?.getAttribute(`data-inc-${name}`) || '')
      .split(',').filter(Boolean);

    const correr = async (fn, ids, build, msg) => {
      if (!ids.length) return;
      for (const id of ids) {
        const { error } = await sb.rpc(fn, build ? build(id) : { p_id: id });
        if (error) return toast(errMessage(error), 'err');
      }
      if (msg) toast(msg, 'ok');
      INC.loaded = false;
      await loadIncidents(true);
      renderIncidents();
    };

    el.querySelector('[data-inc-ok]')?.addEventListener('click', () =>
      correr('ts_incident_approve', attrIds('ok'), (id) => ({ p_id: id, p_ok: true }), 'Aprobado'));
    el.querySelector('[data-inc-no]')?.addEventListener('click', () => {
      const m = window.prompt('Motivo de la anulación:', 'no corresponde');
      if (m === null) return;
      correr('ts_incident_anular', attrIds('no'), (id) => ({ p_id: id, p_reason: m }), 'Anulado');
    });
    el.querySelector('[data-inc-offer]')?.addEventListener('click', () =>
      correr('ts_incident_offer', attrIds('offer'), null, 'Opciones enviadas al cliente'));
    el.querySelector('[data-inc-exec]')?.addEventListener('click', () =>
      correr('ts_incident_execute', attrIds('exec'), null, 'Ejecutado'));
    el.querySelector('[data-inc-cash]')?.addEventListener('click', () =>
      correr('ts_mark_cash_paid', attrIds('cash'), null, 'Efectivo marcado'));
    el.querySelector('[data-inc-chat]')?.addEventListener('click', () => abrirChat(el.dataset.id));
    el.querySelector('[data-open-inc]')?.addEventListener('click', () => openIncident(el.dataset.id));
  });
}

/* ---------------- conversación ---------------- */
export async function abrirChat(id) {
  const caso = INC.list.find((i) => i.id === id) || {};
  drawer({
    title: 'Conversación del caso',
    subtitle: `${esc(caso.product_name || '')} · ${esc(caso.order_code || '')}`,
    body: `<div id="incChatList" class="inc-chat-list"><div class="small muted">Cargando…</div></div>
      <div class="field" style="margin-top:.6rem">
        <textarea id="incChatText" rows="2" placeholder="Escribile al cliente…"></textarea>
      </div>`,
    foot: `<button class="btn ghost" data-close-drawer type="button">Cerrar</button>
           <button class="btn primary" id="incChatSend" type="button">Enviar</button>`,
  });

  const pintar = (msgs) => {
    const box = document.getElementById('incChatList');
    if (!box) return;
    box.innerHTML = msgs.length
      ? msgs.map((m) => `<div class="inc-msg ${esc(m.role)}">
          <div class="small muted">${esc(m.name || m.role)} · ${fmtDate(m.created_at)}</div>
          <div>${esc(m.body)}</div>
        </div>`).join('')
      : '<div class="small muted">Todavía no hay mensajes.</div>';
    box.scrollTop = box.scrollHeight;
  };

  const cargar = async () => {
    const { data, error } = await sb.rpc('ts_incident_chat', { p_id: id });
    if (error) return toast(errMessage(error), 'err');
    pintar(Array.isArray(data) ? data : []);
  };

  document.getElementById('incChatSend').onclick = async () => {
    const t = (document.getElementById('incChatText')?.value || '').trim();
    if (!t) return;
    const { data, error } = await sb.rpc('ts_incident_chat', { p_id: id, p_body: t });
    if (error) return toast(errMessage(error), 'err');
    document.getElementById('incChatText').value = '';
    pintar(Array.isArray(data) ? data : []);
  };

  cargar();
}

/* ---------------- reportar daño ---------------- */
export async function openDamageForm(itemId, meta = {}) {
  let sev = 'leve';

  drawer({
    title: 'Reportar daño',
    subtitle: `${esc(meta.sku || '')} · ${esc(meta.name || '')}`,
    body: `
      <div class="panel">
        <p class="small muted" style="margin-top:0">
          El producto se dañó antes de la entrega. Elige la gravedad; el descuento lo autoriza el CEO.
        </p>
        <div class="field">
          <label for="incSev">Gravedad del daño</label>
          <select id="incSev">
            <option value="leve">Leve (solo estético) — 5%</option>
            <option value="moderado">Moderado — 10%</option>
            <option value="grave">Grave pero 100% funcional — 20%</option>
            <option value="no_funcional">No funcional (no sirve) — no se ofrece</option>
          </select>
        </div>
        <div class="field">
          <label for="incDesc">¿Qué le pasó? *</label>
          <textarea id="incDesc" rows="3" placeholder="Ej: la caja viene abollada en la esquina, el equipo funciona bien"></textarea>
        </div>
        <div class="field">
          <label for="incFile">Foto del daño *</label>
          <input type="file" id="incFile" accept="image/jpeg,image/png,image/webp,application/pdf">
          <span class="small muted">Sin foto no se puede autorizar.</span>
        </div>
        <p class="small muted" id="incHint" style="margin-bottom:0"></p>
      </div>`,
    foot: `<button class="btn primary" id="incSave">Reportar</button>
           <button class="btn ghost" id="incCancel">Cancelar</button>`,
  });

  const sel = document.getElementById('incSev');
  const hint = document.getElementById('incHint');
  const syncHint = () => {
    const map = {
      leve: 'Se podrá ofrecer 5% de descuento o sustitución o cancelación.',
      moderado: 'Se podrá ofrecer 10% de descuento o sustitución o cancelación.',
      grave: 'Se podrá ofrecer 20% de descuento (autoriza el CEO) o sustitución o cancelación.',
      no_funcional: 'No se ofrecerá descuento: solo sustitución o devolución del dinero.',
    };
    hint.textContent = map[sel.value] || '';
  };
  sel.onchange = syncHint;
  syncHint();

  document.getElementById('incCancel').onclick = () => closeDrawer();
  document.getElementById('incSave').onclick = async (e) => {
    const btn = e.currentTarget;
    const desc = document.getElementById('incDesc').value.trim();
    const file = document.getElementById('incFile').files[0];
    if (!desc) return toast('Describe el daño', 'err');
    if (!file) return toast('Sube la foto del daño', 'err');

    btn.disabled = true;
    const ext = (file.name.split('.').pop() || 'jpg').toLowerCase();
    const path = `incidentes/${new Date().toISOString().slice(0, 10)}/${Date.now()}-${Math.random().toString(36).slice(2, 7)}.${ext}`;
    const up = await sb.storage.from('ts-documentos').upload(path, file, { contentType: file.type, upsert: false });
    if (up.error) { btn.disabled = false; return toast(errMessage(up.error), 'err'); }

    const { data, error } = await sb.rpc('ts_incident_create', {
      p_item: itemId, p_severity: sel.value, p_description: desc, p_photo_path: path,
    });
    btn.disabled = false;
    if (error) return toast(errMessage(error), 'err');

    toast(`Contingencia ${data.code} reportada`);
    await loadIncidents(true);
    closeDrawer();
    openIncident(data.id);
  };
}

/* ---------------- detalle ---------------- */
export async function openIncident(id) {
  const inc = INC.list.find((x) => x.id === id) || (await sb.from('ts_incidents').select('*').eq('id', id).single()).data;
  if (!inc) return;

  const [docs, events, ord, offers] = await Promise.all([
    sb.from('ts_incident_docs').select('*').eq('incident_id', id).order('created_at'),
    sb.from('ts_incident_events').select('*').eq('incident_id', id).order('created_at', { ascending: false }),
    sb.from('ts_orders').select('code, total, status, customer_name, customer_phone, user_id').eq('id', inc.order_id).maybeSingle(),
    sb.from('ts_incident_offers').select('token, options, answered_at').eq('incident_id', id).order('created_at', { ascending: false }).limit(1),
  ]);

  const fotos = docs.data || [];
  const ev = events.data || [];
  const order = ord.data || {};
  const offer = (offers.data || [])[0] || null;
  const clientUrl = offer ? `${location.origin}${location.pathname.replace(/admin\.html$/, '')}contingencia.html?t=${offer.token}` : null;

  // si el reporte cubría varios productos, mostrarlos todos
  const hermanos = inc.group_id
    ? ((await sb.from('ts_incidents')
        .select('id, product_name, severity, status, discount_amount, customer_action')
        .eq('group_id', inc.group_id).order('created_at')).data || [])
    : [];

  const botones = [];
  const esAdmin = INC.isAdmin;
  if (inc.status === 'reportado' && !inc.requires_approval) botones.push('<button class="btn primary" data-act="offer">Enviar al cliente</button>');
  if (inc.status === 'reportado' && inc.requires_approval && esAdmin) botones.push('<button class="btn primary" data-act="authorize">Revisar y autorizar</button>');
  if (inc.status === 'autorizado' && esAdmin) botones.push('<button class="btn primary" data-act="offer">Enviar aviso al cliente</button>');
  if (inc.status === 'decidido' && esAdmin) botones.push('<button class="btn primary" data-act="resolve">Aplicar decisión</button>');
  if (!['resuelto', 'anulado'].includes(inc.status) && esAdmin) botones.push('<button class="btn ghost" data-act="void">Anular</button>');
  botones.push('<button class="btn ghost" data-act="close">Cerrar</button>');

  drawer({
    title: inc.code,
    subtitle: `<span class="badge incs-${inc.status}">${esc(INC_STATUS[inc.status])}</span>
      <span class="small muted" style="margin-left:.5rem">Pedido ${esc(order.code || '')}</span>`,
    body: `
      <div class="panel">
        <div class="inc-grid">
          <div><span>Producto</span><b>${esc(inc.product_name || '—')}</b></div>
          <div><span>SKU</span><b class="mono">${esc(inc.sku || '—')}</b></div>
          <div><span>Gravedad</span><b>${esc(SEV[inc.severity])}</b></div>
          <div><span>Fase</span><b>${esc(FASE[inc.phase] || 'sin acta')}</b></div>
          <div><span>Responsable</span><b>${esc(inc.area_responsable || '—')}</b></div>
          <div><span>Funcional</span><b>${inc.functional ? 'Sí' : 'No'}</b></div>
          <div><span>Valor</span><b>${money(inc.unit_price)} × ${inc.qty}</b></div>
          <div><span>Descuento</span><b>${Number(inc.discount_pct)}% · ${money(inc.discount_amount)}</b></div>
        </div>
        <p class="small" style="margin:.7rem 0 0"><b>Daño:</b> ${esc(inc.description)}</p>
        ${inc.expires_at ? `<p class="small muted" style="margin:.3rem 0 0">Responde antes de ${fmtDate(inc.expires_at)}</p>` : ''}
        ${inc.customer_action ? `<p class="small" style="margin:.3rem 0 0"><b>El cliente eligió:</b> ${esc(ACTION_LABEL[inc.customer_action] || inc.customer_action)}</p>` : ''}
        ${inc.coupon_code ? `<p class="small" style="margin:.3rem 0 0">Cupón emitido: <b class="mono">${esc(inc.coupon_code)}</b></p>` : ''}
        ${Number(inc.refund_amount) > 0 ? `<p class="small" style="margin:.3rem 0 0">Reembolso: <b>${money(inc.refund_amount)}</b></p>` : ''}
      </div>

      ${hermanos.length > 1 ? `<div class="panel">
        <h3 style="margin-top:0">Productos del mismo reporte</h3>
        ${hermanos.map((h) => `<div class="small" style="padding:.25rem 0;border-bottom:1px solid var(--border,#e5e5e5)">
          ${h.id === inc.id ? '▸ ' : ''}<b>${esc(h.product_name)}</b>
          <span class="inc-sev ${esc(h.severity)}">${esc(SEV[h.severity] || h.severity)}</span>
          <span class="muted">· ${esc(INC_STATUS[h.status] || h.status)}</span>
          ${h.id !== inc.id ? `<button class="btn sm ghost" data-hermano="${h.id}" type="button" style="margin-left:.4rem">Abrir</button>` : ''}
        </div>`).join('')}
      </div>` : ''}

      <div class="panel">
        <h3 style="margin-top:0">Lo que vería el cliente</h3>
        <div id="incOpts"><p class="small muted">Calculando…</p></div>
      </div>

      <div class="panel">
        <h3 style="margin-top:0">Pruebas del daño</h3>
        <div id="incDocs">${fotos.length ? fotos.map((d) => `
          <div class="rq-doc"><span>${esc(d.kind)}</span><b>${esc(d.file_name || d.file_path.split('/').pop())}</b>
          <button class="btn sm ghost" data-doc="${d.id}">Abrir</button></div>`).join('') : '<p class="small muted">Sin archivos.</p>'}</div>
      </div>

      ${clientUrl ? `<div class="panel">
        <h3 style="margin-top:0">Enlace para el cliente</h3>
        <p class="small muted" style="margin-top:0">Mándaselo por WhatsApp. Desde ahí elige una opción y queda registrado.</p>
        <div class="row" style="gap:.4rem">
          <input id="incLink" readonly value="${esc(clientUrl)}" style="flex:1;min-width:0;font-size:.74rem">
          <button class="btn sm" data-copy="${esc(clientUrl)}">Copiar</button>
          <a class="btn sm ghost" href="${esc(clientUrl)}" target="_blank" rel="noopener">Abrir</a>
        </div>
        ${offer?.answered_at ? '<p class="small" style="margin:.5rem 0 0">El cliente ya respondió.</p>' : ''}
      </div>` : ''}

      <div class="panel">
        <h3 style="margin-top:0">Historial</h3>
        ${ev.length ? ev.map((e) => `<div class="evline"><b>${esc(INC_STATUS[e.to_status] || e.to_status)}</b>
          <div>${esc(e.note || '')} · ${fmtDate(e.created_at)}</div></div>`).join('') : '<p class="small muted">Sin eventos.</p>'}
      </div>`,
    foot: botones.join(' '),
  });

  // qué opciones recibiría el cliente, calculadas en vivo
  sb.rpc('ts_incident_options', { p_incident_id: id }).then(({ data }) => {
    const box = document.getElementById('incOpts');
    if (!box) return;
    const o = data || {};
    const opts = Array.isArray(o.options) ? o.options : [];
    const reemplazo = o.reemplazo === 'hoy' ? 'hay stock · entrega inmediata'
      : o.reemplazo === 'espera' ? 'se repone con el proveedor'
      : 'sin fuente de reemplazo';
    box.innerHTML = `
      <p class="small" style="margin:.1rem 0 .5rem">
        Reemplazo: <b>${reemplazo}</b>
        · En juego: <b>${money(o.base)}</b>
        ${o.requires_approval ? ' · <span style="color:#b45309;font-weight:700">requiere tu aprobación</span>' : ' · se resuelve sin aprobación'}
      </p>
      ${opts.length ? opts.map((x, i) => `<div class="evline" data-opt="${i}">
        <label class="row" style="gap:.45rem;align-items:flex-start;cursor:pointer">
          <input type="checkbox" class="inc-opt-on" checked style="width:auto;margin-top:.2rem">
          <span style="min-width:0">
            <b>${esc(x.label)}</b>
            <div class="small muted">${esc(x.detalle || '')}</div>
          </span>
        </label>
        ${x.action === 'descuento' ? `<div class="row" style="gap:.4rem;margin:.35rem 0 0 1.5rem;flex-wrap:wrap">
          <label class="small" style="min-width:0">Descuento %<br>
            <input class="inc-pct" type="number" min="0" max="60" step="1" value="${Number(x.pct ?? o.pct ?? 0)}" style="width:5rem"></label>
          <label class="small" style="min-width:0">Monto $<br>
            <input class="inc-monto" type="number" min="0" step="0.01" value="${Number(x.monto ?? o.monto ?? 0)}" style="width:6.5rem"></label>
        </div>` : ''}
        <input type="hidden" class="inc-act" value="${esc(x.action)}">
        <input type="hidden" class="inc-lbl" value="${esc(x.label)}">
        <input type="hidden" class="inc-det" value="${esc(x.detalle || '')}">
      </div>`).join('') : '<p class="small muted">Sin opciones para este caso.</p>'}
      ${['reportado', 'autorizado'].includes(inc.status)
        ? `<button class="btn sm primary" id="incEnviar" type="button" style="margin-top:.6rem">Enviar al cliente con estos ajustes</button>
           <p class="small muted" style="margin:.35rem 0 0">Destildá lo que no quieras ofrecer. El descuento lo podés cambiar acá.</p>`
        : ''}`;

    // el gerente envía la oferta tal como quedó ajustada
    document.getElementById('incEnviar')?.addEventListener('click', async (ev) => {
      const b = ev.currentTarget;
      b.disabled = true;
      const lista = [];
      box.querySelectorAll('[data-opt]').forEach((el) => {
        if (!el.querySelector('.inc-opt-on')?.checked) return;
        const opt = {
          action: el.querySelector('.inc-act').value,
          label: el.querySelector('.inc-lbl').value,
          detalle: el.querySelector('.inc-det').value,
        };
        const pct = el.querySelector('.inc-pct');
        const monto = el.querySelector('.inc-monto');
        if (pct && monto) {
          opt.pct = Number(pct.value);
          opt.monto = Number(monto.value);
          opt.label = opt.label.replace(/\d+\s*%/, opt.pct + '%');
          opt.detalle = `$${opt.monto} a favor del cliente`;
        }
        lista.push(opt);
      });
      if (!lista.length) { b.disabled = false; return toast('Dejá al menos una opción', 'err'); }
      const { error } = await sb.rpc('ts_incident_offer', { p_id: id, p_options: lista });
      b.disabled = false;
      if (error) return toast(errMessage(error), 'err');
      toast('Opciones enviadas al cliente');
      INC.loaded = false;
      await loadIncidents(true);
      renderIncidents();
      return openIncident(id);
    });
  }).catch(() => {});

  // abrir documento con enlace firmado
  $('#incDocs').onclick = async (e) => {
    const b = e.target.closest('[data-doc]');
    if (!b) return;
    const doc = fotos.find((d) => d.id === b.dataset.doc);
    if (!doc) return;
    const { data, error } = await sb.storage.from('ts-documentos').createSignedUrl(doc.file_path, 300);
    if (error) return toast(errMessage(error), 'err');
    window.open(data.signedUrl, '_blank', 'noopener');
  };

  // copiar el enlace del cliente
  const copyBtn = document.querySelector('[data-copy]');
  if (copyBtn) copyBtn.onclick = async () => {
    try { await navigator.clipboard.writeText(copyBtn.dataset.copy); toast('Enlace copiado'); }
    catch { document.getElementById('incLink')?.select(); toast('Copia el enlace seleccionado', 'err'); }
  };

  // abrir otro producto del mismo reporte
  document.querySelectorAll('[data-hermano]').forEach((b) => {
    b.onclick = () => openIncident(b.dataset.hermano);
  });

  $('#dFoot').onclick = async (e) => {
    const b = e.target.closest('[data-act]');
    if (!b) return;
    const act = b.dataset.act;
    if (act === 'close') return closeDrawer();

    if (act === 'authorize') {
      const { error } = await sb.rpc('ts_incident_authorize', { p_id: inc.id });
      if (error) return toast(errMessage(error), 'err');
      toast('Contingencia autorizada');
    }
    if (act === 'offer') {
      b.disabled = true;
      const { data, error } = await sb.rpc('ts_incident_offer', { p_id: inc.id });
      b.disabled = false;
      if (error) return toast(errMessage(error), 'err');
      const url = `${location.origin}${location.pathname.replace(/admin\.html$/, '')}contingencia.html?t=${data.token}`;
      await navigator.clipboard?.writeText(url).catch(() => {});
      toast('Enlace del cliente copiado al portapapeles');
      await loadIncidents(true);
      renderIncidents();
      return openIncident(inc.id);
    }
    if (act === 'resolve') {
      if (!confirm('Se aplicará la decisión del cliente: cupón, sustitución o reembolso. ¿Continuar?')) return;
      b.disabled = true;
      const { error } = await sb.rpc('ts_incident_resolve', { p_id: inc.id });
      b.disabled = false;
      if (error) return toast(errMessage(error), 'err');
      toast('Contingencia resuelta');
    }
    if (act === 'void') {
      const motivo = prompt('Motivo de la anulación:');
      if (!motivo) return;
      const { error } = await sb.rpc('ts_incident_anular', { p_id: inc.id, p_reason: motivo });
      if (error) return toast(errMessage(error), 'err');
      toast('Contingencia anulada');
    }

    await loadIncidents(true);
    renderIncidents();
    openIncident(inc.id);
  };
}

/* ---------------- eventos de la vista ---------------- */
export function initIncidents(isAdmin) {
  INC.isAdmin = !!isAdmin;

  document.getElementById('incTabs')?.addEventListener('click', async (e) => {
    const b = e.target.closest('[data-incfilter]');
    if (!b) return;
    document.querySelectorAll('#incTabs .tab-btn').forEach((x) => x.classList.toggle('active', x === b));
    await loadIncidents(true, b.dataset.incfilter);
    renderIncidents();
  });

  document.getElementById('incRefresh')?.addEventListener('click', async () => {
    await loadIncidents(true);
    renderIncidents();
  });
}
