/* Portal de Transporte — usa las funciones de la base ya existentes.
 * Cada acción la valida el servidor: acá solo se muestra lo que corresponde.
 */
import { sb, money, esc, toast, getProfile, STATUS_LABEL } from '../js/core.js';

const S = { scope: 'today', ordenes: [], parada: null, slot: null, stream: null, loop: null, ordenando: false, me: null, scanEntrega: null, modoScan: 'carga' };
const TEMA_CLAVE = 'ts_tema';

const $ = (id) => document.getElementById(id);

const ESTADOS_OK = ['transportista', 'repartidor'];

/* ---------------- tema claro / oscuro ---------------- */
/* Estados en los que el pedido ya no admite acciones del transportista. */
const ESTADOS_CERRADOS = ['entregado', 'cancelado', 'devuelto'];

function aplicarTema(t) {
  document.documentElement.dataset.theme = t;
  try { localStorage.setItem(TEMA_CLAVE, t); } catch { /* modo privado */ }
  const meta = $('themeColor');
  if (meta) meta.setAttribute('content', t === 'dark' ? '#0b1020' : '#f8fafc');
  const b = $('btnTema');
  if (b) { b.textContent = t === 'dark' ? '☀️' : '🌙'; b.title = t === 'dark' ? 'Pasar a claro' : 'Pasar a oscuro'; }
}

function alternarTema() {
  const ahora = document.documentElement.dataset.theme === 'dark' ? 'light' : 'dark';
  aplicarTema(ahora);
}

/* ---------------- arranque ---------------- */
(async function init() {
  const perfil = await getProfile();
  if (!perfil) { location.replace('../staff.html'); return; }
  if (!ESTADOS_OK.includes(perfil.role)) { location.replace('../staff.html?no=transporte'); return; }
  S.me = perfil;

  const guardado = (() => { try { return localStorage.getItem(TEMA_CLAVE); } catch { return null; } })();
  aplicarTema(guardado || document.documentElement.dataset.theme || 'light');
  $('btnTema').onclick = alternarTema;

  $('btnSalir').onclick = cerrarSesion;

  $('quien').textContent = perfil.full_name || 'Transportista';
  $('hoy').textContent = new Date().toLocaleDateString('es-SV', { weekday: 'short', day: 'numeric', month: 'short' });

  document.querySelectorAll('.tab').forEach((t) => {
    t.onclick = () => {
      document.querySelectorAll('.tab').forEach((x) => x.classList.remove('on'));
      t.classList.add('on');
      S.scope = t.dataset.scope;
      cargar();
    };
  });

  $('cerrarParada').onclick = cerrarParada;
  $('btnEntregaCancel').onclick = () => $('mEntrega').classList.remove('on');
  $('btnCobroCancel').onclick = () => $('mCobro').classList.remove('on');
  $('btnReagendaCancel').onclick = () => $('mReagenda').classList.remove('on');
  $('btnEntregaOk').onclick = registrarEntrega;
  $('btnScanEntrega').onclick = () => {
    const c = ($('eCodigoManual').value || '').trim();
    if (c) { escanear(c, 'entrega'); $('eCodigoManual').value = ''; }
    else abrirScanner('entrega');
  };
  $('btnCobroOk').onclick = registrarCobro;
  $('btnReagendaOk').onclick = confirmarReagenda;
  $('scCerrar').onclick = cerrarScanner;
  $('btnFirmaLimpiar').onclick = () => limpiarFirma(true);
  prepararFirma();

  await cargar();
  rtIniciar();
})();

async function cerrarSesion() {
  const ok = confirm('¿Cerrar sesión en este teléfono?');
  if (!ok) return;
  try { await sb.auth.signOut(); } catch { /* seguimos igual */ }
  location.replace('../staff.html');
}

/* ---------------- tiempo real: la lista se actualiza sola ---------------- */
const RT = { canal: null, timer: null, conectado: false };

function rtProgramar() {
  if (RT.timer) return;
  RT.timer = setTimeout(async () => {
    RT.timer = null;
    await cargar();
    // si hay una parada abierta y ningún modal encima, refrescarla también
    if (S.parada && !document.querySelector('.modal.on, #scanner.on')) {
      abrirParada(S.parada.id);
    }
  }, 600);
}

function rtPintar(activo) {
  const el = $('rtDot');
  if (!el) return;
  el.dataset.estado = activo ? 'vivo' : 'caido';
  el.title = activo ? 'En vivo: los cambios llegan solos' : 'Sin conexión en vivo · recargá';
}

function rtIniciar() {
  if (RT.canal) return;
  RT.canal = sb
    .channel('transporte-vivo')
    .on('postgres_changes',
      { event: '*', schema: 'public', table: 'ts_orders' },
      () => rtProgramar())
    .subscribe((estado) => {
      if (estado === 'SUBSCRIBED') { RT.conectado = true; rtPintar(true); return; }
      if (estado === 'CHANNEL_ERROR' || estado === 'TIMED_OUT' || estado === 'CLOSED') {
        RT.conectado = false; rtPintar(false);
        setTimeout(() => { rtDetener(); rtIniciar(); }, 5000);
      }
    });
}

function rtDetener() {
  if (RT.canal) { try { sb.removeChannel(RT.canal); } catch { /* ya cerrado */ } RT.canal = null; RT.conectado = false; }
}

/* Diagnóstico desde la consola: __rtTransporte() */
window.__rtTransporte = () => ({
  conectado: RT.conectado,
  estadoCanal: RT.canal ? RT.canal.state : null,
});

/* Al volver a la pestaña, sincronizar por si se perdieron avisos. */
document.addEventListener('visibilitychange', () => {
  if (document.visibilityState !== 'visible') return;
  if (!RT.conectado) { rtDetener(); rtIniciar(); }
  rtProgramar();
});

/* ---------------- lista ---------------- */
async function ruta(scope) {
  // v2 añade el punto de entrega (lat/lng) elegido por el cliente
  let r = await sb.rpc('ts_courier_route_v2', { p_scope: scope });
  if (r.error) r = await sb.rpc('ts_courier_route', { p_scope: scope });
  return r;
}

async function cargar() {
  $('lista').innerHTML = '<div class="vacio">Cargando…</div>';
  const { data, error } = await ruta(S.scope);
  if (error) {
    $('lista').innerHTML = `<div class="vacio">${esc(error.message)}</div>`;
    return;
  }
  S.ordenes = data || [];
  pintarLista();
  refrescarContadores();
  refrescarJornada();
}

function pintarLista() {
  if (!S.ordenes.length) {
    $('lista').innerHTML = '<div class="vacio">No hay paradas en esta vista.<br>Buen trabajo 🐾</div>';
    return;
  }
  $('lista').innerHTML = S.ordenes.map((o) => {
    const cobrar = Number(o.saldo || 0);
    const etiqueta = STATUS_LABEL[o.status] || o.status;
    const pillEstado = o.status === 'en_ruta'
      ? `<span class="pill ruta">${esc(etiqueta)}</span>`
      : o.status === 'entregado' ? `<span class="pill ok">${esc(etiqueta)}</span>`
      : `<span class="pill">${esc(etiqueta)}</span>`;
    const bultos = (o.packages || []).length;
    const escaneados = (o.packages || []).filter((p) => p.scanned).length;
    const pillConfirm = o.client_confirm === 'confirmado'
      ? '<span class="pill ok">✓ Confirmó</span>'
      : o.client_confirm === 'no_asiste'
        ? '<span class="pill bad">✗ No asiste</span>'
        : '<span class="pill">… Sin responder</span>';
    return `<button class="parada" data-id="${o.id}">
      <div class="fila"><span class="code">${esc(o.code)}</span>
        <span class="hora">${esc(o.fecha || '')} ${esc(o.hora || '')}</span></div>
      <div class="cliente">${esc(o.customer_name || 'Cliente')}</div>
      <div class="dir">${o.pickup_point?.name
        ? '📦 ' + esc(o.pickup_point.name)
        : esc(o.ship_line1 || '') + (o.ship_city ? ' · ' + esc(o.ship_city) : '')}</div>
      <div class="pills">${pillEstado}${pillConfirm}
        ${o.pickup_point?.name ? '<span class="pill ruta">punto de entrega</span>' : ''}
        ${cobrar > 0 ? `<span class="pill cobro">cobrar ${money(cobrar)}</span>` : '<span class="pill ok">Pagado</span>'}
        ${bultos ? `<span class="pill">${escaneados}/${bultos} bultos</span>` : ''}
      </div>
    </button>`;
  }).join('');
  $('lista').querySelectorAll('.parada').forEach((b) => {
    b.onclick = () => abrirParada(b.dataset.id);
  });
}

async function refrescarContadores() {
  const [hoy, pend, done] = await Promise.all([
    ruta('today'),
    ruta('pending'),
    ruta('done'),
  ]);
  const h = hoy.data || [], p = pend.data || [], d = done.data || [];
  $('nPend').textContent = p.length;
  $('nRuta').textContent = h.filter((o) => o.status === 'en_ruta').length;
  $('nDone').textContent = d.length;
}

/* ---------------- jornada: regla de salida ---------------- */
function bloqueActual() {
  return new Date().getHours() < 12 ? 'manana' : 'tarde';
}

function hoySV() {
  const d = new Date();
  const m = String(d.getMonth() + 1).padStart(2, '0');
  const dd = String(d.getDate()).padStart(2, '0');
  return `${d.getFullYear()}-${m}-${dd}`;
}

async function refrescarJornada() {
  const el = $('jornada');
  if (!el) return;
  if (S.scope !== 'today') { el.style.display = 'none'; return; }
  el.style.display = 'block';
  el.innerHTML = '<div class="vacio">Calculando jornada…</div>';

  const { data, error } = await sb.rpc('ts_jornada_resumen', {
    p_courier_id: S.me.id,
    p_fecha: hoySV(),
    p_bloque: bloqueActual(),
  });
  if (error) {
    el.innerHTML = `<div class="vacio">${esc(error.message)}</div>`;
    return;
  }
  pintarJornada(data || {});
}

function pintarJornada(res) {
  const el = $('jornada');
  if (!el) return;
  const total = Number(res.total || 0);
  const conf = Number(res.confirmados || 0);
  const no = Number(res.no_asisten || 0);
  const sin = Number(res.sin_responder || 0);
  const sale = res.decision === 'sale';
  const bloque = bloqueActual();

  if (!total) { el.style.display = 'none'; return; }

  el.style.display = 'block';
  el.className = 'jornada ' + (sale ? 'sale' : 'nosale');
  el.innerHTML = `
    <div class="j-head">
      <span class="j-titulo">Jornada de hoy · ${bloque === 'manana' ? 'mañana' : 'tarde'}</span>
      <span class="j-decision">${sale ? '🟢 SALIR a repartir' : '🔴 NO salir'}</span>
    </div>
    <div class="j-detalle"><b>${conf}</b> de <b>${total}</b> confirmaron · <b>${no}</b> no asisten · <b>${sin}</b> sin responder</div>
    <div class="j-regla">Regla: el transportista sale si al menos 1 cliente confirma que llegará. Si nadie contesta, no sale.</div>
  `;
}

/* ---------------- parada ---------------- */
async function abrirParada(id) {
  $('pBody').innerHTML = '<div class="vacio">Abriendo…</div>';
  $('parada').classList.add('on');
  document.body.classList.add('no-scroll');
  $('acciones').classList.remove('on');

  const { data, error } = await sb.rpc('ts_courier_stop', { p_order: id });
  if (error) { $('pBody').innerHTML = `<div class="vacio">${esc(error.message)}</div>`; return; }
  S.parada = data;

  // Pedido cerrado: la ficha queda como constancia de la entrega, sin acciones.
  if (ESTADOS_CERRADOS.includes(data.status)) {
    const prueba = await cargarPrueba(id);
    pintarParadaCerrada(data, prueba);
    return;
  }
  pintarParada(data);
}

/* ---------------- ficha cerrada (solo lectura) ---------------- */
async function cargarPrueba(orderId) {
  try {
    const { data: p } = await sb.from('ts_delivery_proofs')
      .select('*').eq('order_id', orderId)
      .order('created_at', { ascending: false }).limit(1).maybeSingle();
    if (!p) return null;
    const url = async (path) => {
      if (!path) return null;
      const { data: s } = await sb.storage.from('ts_entregas').createSignedUrl(path, 3600);
      return s?.signedUrl || null;
    };
    return { ...p, firma: await url(p.signature_path), foto: await url(p.photo_path) };
  } catch { return null; }
}

function pintarParadaCerrada(o, prueba) {
  const st = STATUS_LABEL[o.status] || o.status;
  $('pCode').textContent = o.code;
  $('pEstado').textContent = st;

  const cuando = prueba?.created_at || o.delivered_at;
  const fecha = cuando ? new Date(cuando).toLocaleString('es-SV', {
    day: '2-digit', month: 'short', year: 'numeric', hour: '2-digit', minute: '2-digit',
  }) : '—';
  const saldo = Math.max(0, Number(o.cod_amount || 0) - Number(o.cobrado || 0));
  const pago = saldo > 0 ? `Quedó pendiente ${money(saldo)}` : `Cobrado ${money(o.cobrado || o.total || 0)}`;
  const bultos = o.packages || [];

  $('pBody').innerHTML = `
    <div class="sello">✓ Entrega cerrada</div>

    <div class="bloque">
      <h3>Constancia de entrega</h3>
      ${prueba ? '' : `<p class="nota-cierre" style="margin:0 0 10px">Este pedido se cerró antes de usar la constancia digital: no hay firma ni foto guardadas.</p>`}
      <div class="dato"><span class="ico">🧾</span><span class="val">${esc(o.code)}</span></div>
      <div class="dato"><span class="ico">🙋</span><span class="val">${esc(prueba?.received_by || 'Sin nombre registrado')}
        <small>Quién recibió</small></span></div>
      ${prueba?.doc_number ? `<div class="dato"><span class="ico">🪪</span><span class="val">${esc(prueba.doc_number)}<small>Documento</small></span></div>` : ''}
      <div class="dato"><span class="ico">🕒</span><span class="val">${esc(fecha)}<small>Fecha y hora de entrega</small></span></div>
      ${prueba ? `<div class="dato"><span class="ico">${prueba.conformidad ? '✅' : '⚠️'}</span><span class="val">${prueba.conformidad ? 'Recibió conforme' : 'Recibió con observaciones'}<small>Revisión del producto</small></span></div>` : ''}
      <div class="dato"><span class="ico">💰</span><span class="val">Total ${money(o.total)}<small>${esc(pago)}</small></span></div>
      ${prueba?.note ? `<div class="dato"><span class="ico">📝</span><span class="val">${esc(prueba.notes)}<small>Nota de la entrega</small></span></div>` : ''}
      ${o.customer_name ? `<div class="dato"><span class="ico">👤</span><span class="val">${esc(o.customer_name)}<small>Cliente</small></span></div>` : ''}
    </div>

    ${prueba?.firma ? `<div class="bloque">
      <h3>Firma del cliente</h3>
      <a href="${prueba.firma}" target="_blank" rel="noopener"><img class="firma-img" src="${prueba.firma}" alt="Firma de ${esc(prueba.received_by || 'cliente')}"></a>
    </div>` : ''}

    ${prueba?.foto ? `<div class="bloque">
      <h3>Foto de la entrega</h3>
      <a href="${prueba.foto}" target="_blank" rel="noopener"><img class="entrega-img" src="${prueba.foto}" alt="Foto del paquete entregado"></a>
    </div>` : ''}

    <div class="bloque">
      <h3>Qué llevaba</h3>
      <ul class="items">
        ${(o.items || []).map((i) => `<li><span>${esc(i.name)}</span><span class="q">×${i.qty}</span></li>`).join('') || '<li>Sin detalle</li>'}
      </ul>
      ${bultos.length ? `<div style="margin-top:10px">${bultos.map((p) => `<div class="bulto"><span>📦 ${esc(p.label)}</span>
        <span class="est si">entregado</span></div>`).join('')}</div>` : ''}
    </div>

    <p class="nota-cierre">Si el cliente pide algo más sobre este pedido, se gestiona desde administración con una entrega nueva.</p>
  `;

  pintarAcciones(o, 0);  // con estado cerrado solo pinta "Volver a la lista"
}

function pintarParada(o) {
  $('pCode').textContent = o.code;
  const st = STATUS_LABEL[o.status] || o.status;
  $('pEstado').textContent = st;
  // el escaneo/validación de bultos (retiro de bodega) solo existe una vez que
  // bodega terminó de embalar y marcó el pedido "listo" (o ya va en ruta).
  const operativo = ['listo', 'en_ruta'].includes(o.status);

  const tel = (o.phone || '').replace(/[^\d+]/g, '');
  const wa = tel.replace(/\D/g, '');
  const dir = [o.address, o.city, o.dept].filter(Boolean).join(', ');
  const punto = o.pickup_point || null;
  const tienePunto = !!(punto && punto.lat && punto.lng);
  const destino = tienePunto
    ? `${punto.lat},${punto.lng}`
    : encodeURIComponent(dir + ', El Salvador');
  const maps = tienePunto
    ? (punto.maps_url || `https://www.google.com/maps/dir/?api=1&destination=${punto.lat},${punto.lng}`)
    : 'https://www.google.com/maps/search/?api=1&query=' + destino;

  const saldo = Math.max(0, Number(o.cod_amount || 0) - Number(o.cobrado || 0));

  const confirmIco = o.client_confirm === 'confirmado' ? '✅' : o.client_confirm === 'no_asiste' ? '🚫' : '⏳';
  const confirmTxt = o.client_confirm === 'confirmado' ? 'Confirmó que llegará'
    : o.client_confirm === 'no_asiste' ? 'No podrá asistir (reagendando)'
    : 'Aún no responde';

  // bultos por fase: en "listo" se escanean (retiro de bodega); en "en_ruta" ya van cargados
  const puedeCamara = ('BarcodeDetector' in window) && ('mediaDevices' in navigator);
  const scanCarga = o.scan_carga || {};
  const reqCarga = Number(scanCarga.required || 0) || (o.packages || []).length;
  const doneCarga = Number(scanCarga.scanned || 0) || (o.packages || []).filter((p) => p.scanned).length;
  const cargaCompleta = reqCarga > 0 && doneCarga >= reqCarga;

  let bloqueBultos = '';
  if (o.status === 'listo' && (o.packages || []).length) {
    const filas = o.packages.map((p) => `<div class="bulto"><span>📦 ${esc(p.label)}</span>
      <span class="est ${p.scanned ? 'si' : 'no'}">${p.scanned ? 'escaneado' : 'pendiente'}</span></div>`).join('');
    // el campo manual siempre visible como respaldo (aunque haya cámara)
    const manual = (!cargaCompleta)
      ? `<div class="campo" style="margin-top:12px">
          <label>Código del bulto (si la cámara no lee)</label>
          <input id="codigoManual" placeholder="TEC-... / código del QR" autocapitalize="characters">
        </div>
        <button class="btn" id="btnManual">Validar código</button>`
      : '';
    const completado = cargaCompleta
      ? `<div style="margin-top:10px; padding:9px 12px; border-radius:10px; background:var(--ok-bg); color:var(--ok-tx); font-size:13px; font-weight:600">✅ Retiro completado: todos los bultos escaneados.</div>`
      : '';
    bloqueBultos = `<div class="bloque">
      <h3>Bultos</h3>
      ${filas}
      ${manual}
      ${completado}
    </div>`;
  } else if (o.status === 'en_ruta' && (o.packages || []).length) {
    bloqueBultos = `<div class="bloque">
      <h3>Bultos cargados</h3>
      ${o.packages.map((p) => `<div class="bulto"><span>📦 ${esc(p.label)}</span>
        <span class="est si">cargado</span></div>`).join('')}
    </div>`;
  } else if (!operativo) {
    bloqueBultos = `<p class="nota-cierre">⏳ Este pedido aún no está listo para entrega. Cuando bodega lo marque «listo», se habilita el escaneo de los bultos.</p>`;
  }

  $('pBody').innerHTML = `
    ${punto ? `<div class="punto">
      <span class="tag">Punto de entrega elegido por el cliente</span>
      <div class="nom">${esc(punto.name || 'Punto de entrega')}</div>
      ${punto.address ? `<div class="dir">${esc(punto.address)}</div>` : ''}
      ${tienePunto ? `<div class="mapa">
        <iframe title="Mapa del punto de entrega" loading="lazy"
          src="https://www.openstreetmap.org/export/embed.html?bbox=${punto.lng - 0.004}%2C${punto.lat - 0.003}%2C${punto.lng + 0.004}%2C${punto.lat + 0.003}&amp;layer=mapnik&amp;marker=${punto.lat}%2C${punto.lng}"></iframe>
      </div>
      <a class="btn acc ir" href="${maps}" target="_blank" rel="noopener">🧭 Cómo llegar al punto</a>`
      : `<div class="mapa"><div class="sin">Ese punto todavía no tiene coordenadas cargadas. Usá la dirección de abajo.</div></div>`}
    </div>` : ''}

    <div class="bloque">
      <h3>Cliente</h3>
      <div class="nombre">${esc(o.customer_name || 'Cliente')}</div>
      <div class="dato"><span class="ico">${confirmIco}</span><span class="val">${esc(confirmTxt)}<small>Asistencia (WhatsApp)</small></span></div>
      <div class="dato"><span class="ico">📞</span><span class="val">${esc(o.phone || 'sin teléfono')}</span></div>
      <div class="dato"><span class="ico">📍</span><span class="val">${esc(dir || 'sin dirección')}
        <small>${punto ? 'Dirección de contacto (no es el lugar de entrega)' : 'Dirección de entrega'}</small>
        ${o.notes ? `<small>${esc(o.notes)}</small>` : ''}</span></div>
      ${o.slot ? `<div class="dato"><span class="ico">🕒</span><span class="val">${esc(o.slot.hora)} a ${esc(o.slot.hora_fin || '')} · ${esc(String(o.slot.fecha))}</span></div>` : ''}
      <div class="contactos">
        <a class="btn" href="${tel ? 'tel:' + tel : '#'}" ${tel ? '' : 'disabled'}>📞 Llamar</a>
        <a class="btn" href="${wa ? 'https://wa.me/503' + wa.replace(/^503/, '') : '#'}" target="_blank" rel="noopener">💬 WhatsApp</a>
        <a class="btn" href="${maps}" target="_blank" rel="noopener">🗺️ Mapa</a>
        <button class="btn" type="button" onclick="window.TSChatFloat && TSChatFloat.open()">🗨️ Chat tienda</button>
      </div>
    </div>

    <div class="bloque">
      <h3>Qué lleva</h3>
      <ul class="items">
        ${(o.items || []).map((i) => `<li><span>${esc(i.name)}</span><span class="q">×${i.qty}</span></li>`).join('') || '<li>Sin detalle</li>'}
      </ul>
      <div class="dato" style="margin-top:10px"><span class="ico">💰</span>
        <span class="val">Total ${money(o.total)}${saldo > 0 ? `<small>Cobrar en la entrega: ${money(saldo)}</small>` : '<small>Ya pagado</small>'}</span></div>
    </div>

    ${bloqueBultos}
  `;

  if ($('btnManual')) {
    $('btnManual').onclick = () => {
      const c = ($('codigoManual').value || '').trim();
      if (c) escanear(c, 'carga');
    };
  }

  pintarAcciones(o, saldo);
}

function abrirModalEntrega() {
  const o = S.parada; if (!o) return;
  const scan = o.scan_entrega || {};
  S.scanEntrega = {
    required: Number(scan.required || 0) || (o.packages || []).length,
    scanned: Number(scan.scanned || 0),
  };

  $('eRecibio').value = '';
  $('eDoc').value = '';
  $('eFoto').value = '';
  $('eCodigoManual').value = '';
  $('eNota').value = '';
  $('eConforme').checked = true;
  const extra = document.querySelector('#mEntrega details');
  if (extra) extra.removeAttribute('open');
  limpiarFirma(false);
  avisoEntrega('', '');
  pintarScanEntrega();
  $('mEntrega').classList.add('on');
  $('mEntrega .caja').scrollTop = 0;
  prepararFirma();
}

function pintarScanEntrega() {
  const el = $('eScanEstado');
  const b = $('btnScanEntrega');
  if (!el) return;
  const r = S.scanEntrega?.required || 0;
  const s = S.scanEntrega?.scanned || 0;
  const ok = r > 0 && s >= r;
  el.textContent = ok ? `Escaneados ${s}/${r} bultos ✓` : (r > 0 ? `Escaneados ${s}/${r} bultos` : 'Sin bultos para escanear');
  el.dataset.ok = ok ? '1' : '0';
  if (b) b.textContent = ok ? '✅ Bultos escaneados' : '📷 Escanear bulto';
}

function pintarAcciones(o, saldo) {
  const a = $('acciones');

  // Solo se entrega lo que bodega ya dejó listo o lo que va en ruta.
  if (!['listo', 'en_ruta'].includes(o.status)) {
    a.innerHTML = '<button class="btn ghost full" id="accCerrar">Volver a la lista</button>';
    a.classList.add('on');
    $('accCerrar').onclick = cerrarParada;
    return;
  }

  // progreso del retiro de bodega (fase 'carga')
  const scanCarga = o.scan_carga || {};
  const req = Number(scanCarga.required || 0) || (o.packages || []).length;
  const done = Number(scanCarga.scanned || 0) || (o.packages || []).filter((p) => p.scanned).length;
  const cargaCompleta = req > 0 && done >= req;

  const partes = [];
  if (o.status === 'listo') {
    // primero siempre escanear el bulto; con todo escaneado, "Salí" solo si el cliente confirmó
    if (cargaCompleta) {
      if (o.client_confirm === 'confirmado') {
        partes.push('<button class="btn acc full" id="accSalir">🚚 Salí hacia el cliente</button>');
      } else if (o.client_confirm === 'no_asiste') {
        partes.push('<div style="padding:10px 12px;border-radius:10px;background:#3a1c1c;color:#e9a3a3;font-size:13px;text-align:center">🚫 El cliente avisó que no podrá asistir. Reagendá la entrega.</div>');
      } else {
        partes.push('<div style="padding:10px 12px;border-radius:10px;background:#3a331c;color:#e9d78a;font-size:13px;text-align:center">⏳ Esperando que el cliente confirme asistencia por WhatsApp…</div>');
      }
    } else {
      partes.push('<button class="btn acc full" id="accScan">📷 Escanear bulto</button>');
    }
  } else if (o.status === 'en_ruta') {
    partes.push('<button class="btn ok full" id="accEntregar">✅ Entregar</button>');
  }

  // "Cobrar" y "No estaba" solo después de recoger el bulto (carga completa) o ya en ruta
  const recogido = o.status === 'en_ruta' || cargaCompleta;
  if (recogido) {
    if (saldo > 0) partes.push('<button class="btn warn" id="accCobrar">💵 Cobrar ' + money(saldo) + '</button>');
    partes.push('<button class="btn bad" id="accReagendar">📅 No estaba</button>');
  }

  a.innerHTML = partes.join('');
  a.classList.add('on');

  if ($('accSalir')) $('accSalir').onclick = salir;
  if ($('accScan')) $('accScan').onclick = () => abrirScanner('carga');
  if ($('accEntregar')) $('accEntregar').onclick = abrirModalEntrega;
  if ($('accCobrar')) $('accCobrar').onclick = () => abrirCobro(saldo);
  if ($('accReagendar')) $('accReagendar').onclick = abrirReagenda;
}

function cerrarParada() {
  $('parada').classList.remove('on');
  $('acciones').classList.remove('on');
  document.body.classList.remove('no-scroll');
  S.parada = null;
  cargar();
}

/* ---------------- acciones ---------------- */
async function salir() {
  if (!S.parada) return;
  const b = $('accSalir');
  b.disabled = true; b.textContent = 'Marcando…';
  const { error } = await sb.rpc('ts_courier_set_status', { p_order_id: S.parada.id, p_status: 'en_ruta' });
  if (error) { toast(error.message, 'err'); b.disabled = false; b.textContent = '🚚 Salí hacia el cliente'; return; }
  toast('En ruta. El cliente puede ver el cambio.');
  await abrirParada(S.parada.id);
}

async function escanear(code, modo) {
  if (!S.parada) return;
  const { data, error } = await sb.rpc('ts_courier_scan', { p_order_id: S.parada.id, p_code: code.trim() });
  if (error) { toast(error.message, 'err'); return; }

  if (modo === 'entrega') {
    S.scanEntrega = { required: Number(data.required || 0), scanned: Number(data.scanned || 0) };
    pintarScanEntrega();
    toast(data.result === 'duplicate' ? 'Ese bulto ya estaba escaneado' : 'Bulto escaneado ✓');
    return;
  }

  // retiro de bodega (fase 'carga'): recargar para ver bultos y el botón "Salí"
  toast(data.complete ? 'Todos los bultos listos. Ya podés salir a ruta.' : 'Bulto validado ✓');
  await abrirParada(S.parada.id);
}

async function registrarEntrega() {
  const o = S.parada; if (!o) return;
  const recibio = ($('eRecibio').value || '').trim();
  if (recibio.length < 3) { avisoEntrega('Escribí quién recibió el pedido (nombre y apellido).', 'err'); $('eRecibio').focus(); return; }
  if (!F.hay) { avisoEntrega('Falta la firma: pedile al cliente que firme en el recuadro.', 'err'); $('eFirma').scrollIntoView({ block: 'center' }); return; }
  const foto = $('eFoto').files && $('eFoto').files[0];

  // escaneo de la etiqueta al entregar (fase 'entrega')
  const scanReq = S.scanEntrega?.required || 0;
  const scanHecho = S.scanEntrega?.scanned || 0;
  if (scanReq > 0 && scanHecho < scanReq) {
    avisoEntrega('Falta escanear los bultos al entregar.', 'err');
    $('eScanEstado').scrollIntoView({ block: 'center' });
    return;
  }
  // foto de prueba obligatoria
  if (!foto) {
    avisoEntrega('Falta la foto de la entrega (prueba).', 'err');
    $('eFoto').scrollIntoView({ block: 'center' });
    return;
  }

  const btn = $('btnEntregaOk');
  btn.disabled = true; btn.textContent = 'Guardando…';
  try {
    // 1) firma del cliente
    avisoEntrega('Guardando firma…', 'info');
    btn.textContent = 'Guardando firma…';
    const png = await firmaPng();
    if (!png) throw new Error('La firma salió vacía. Pedile que firme otra vez.');
    const sigPath = await subirABucket('ts_entregas', `${o.id}/firma-${Date.now()}.png`, png, 'image/png');

    // 2) foto de prueba (obligatoria, comprimida para que suba rápido)
    let photo_path = null;
    if (foto) {
      avisoEntrega('Subiendo foto…', 'info');
      btn.textContent = 'Subiendo foto…';
      const chica = await comprimirImagen(foto, 1600, 0.82);
      photo_path = await subirABucket('ts_entregas', `${o.id}/foto-${Date.now()}.jpg`, chica, 'image/jpeg');
    }

    // 3) cierre transaccional: prueba de entrega + estado del pedido
    avisoEntrega('Registrando la entrega…', 'info');
    btn.textContent = 'Registrando…';

    const { error } = await sb.rpc('ts_courier_deliver_full', {
      p_order_id: o.id,
      p_received_by: recibio,
      p_doc: ($('eDoc').value || '').trim() || null,
      p_conformidad: $('eConforme').checked,
      p_notes: ($('eNota').value || '').trim() || null,
      p_photo_path: photo_path,
      p_signature_path: sigPath,
    });
    if (error) throw new Error(error.message);

    $('mEntrega').classList.remove('on');
    toast('Entrega registrada ✓');
    cerrarParada();
  } catch (e) {
    const msg = e?.message || String(e);
    avisoEntrega(msg, 'err');
    toast('No se pudo registrar. Mirá el aviso rojo del formulario.', 'err');
  } finally {
    btn.disabled = false;
    btn.textContent = 'Registrar entrega';
  }
}

/* ---------------- firma del cliente ---------------- */
const F = { ctx: null, hay: false, listo: false };

function prepararFirma() {
  const cv = $('eFirma');
  if (!cv) return;
  const ctx = cv.getContext('2d');
  ctx.lineWidth = 3.2; ctx.lineCap = 'round'; ctx.lineJoin = 'round'; ctx.strokeStyle = '#0f172a';
  F.ctx = ctx;
  F.hay = false;
  if (F.listo) return;   // los listeners se enganchan una sola vez
  F.listo = true;
  let dibujando = false;

  const punto = (ev) => {
    const r = cv.getBoundingClientRect();
    return { x: (ev.clientX - r.left) * (cv.width / r.width), y: (ev.clientY - r.top) * (cv.height / r.height) };
  };

  cv.addEventListener('pointerdown', (ev) => {
    ev.preventDefault();
    dibujando = true;
    if (!F.hay) limpiarFirma(false);
    const p = punto(ev);
    ctx.beginPath(); ctx.moveTo(p.x, p.y);
    F.hay = true;
    $('eFirmaPista')?.classList.add('oculto');
  });
  cv.addEventListener('pointermove', (ev) => {
    if (!dibujando) return;
    ev.preventDefault();
    const p = punto(ev);
    ctx.lineTo(p.x, p.y); ctx.stroke();
  });
  const fin = () => { dibujando = false; };
  cv.addEventListener('pointerup', fin);
  cv.addEventListener('pointerleave', fin);
  cv.addEventListener('pointercancel', fin);
}

function limpiarFirma(avisar) {
  const cv = $('eFirma');
  if (!cv || !F.ctx) return;
  F.ctx.clearRect(0, 0, cv.width, cv.height);
  F.hay = false;
  $('eFirmaPista')?.classList.remove('oculto');
  if (avisar) avisoEntrega('Firma borrada: pedile que firme otra vez.', 'info');
}

function firmaPng() {
  const cv = $('eFirma');
  if (!cv || !F.hay) return Promise.resolve(null);
  return new Promise((res) => cv.toBlob((b) => res(b), 'image/png'));
}

function avisoEntrega(texto, tipo) {
  const el = $('eMsg');
  if (!el) return;
  el.className = 'aviso' + (texto ? ' on ' + (tipo || 'info') : '');
  el.textContent = texto || '';
}

/* achica la foto del teléfono para que suba rápido con datos móviles */
async function comprimirImagen(file, maxLado, calidad) {
  if (!file || !/^image\//.test(file.type)) return file;
  try {
    const bmp = await createImageBitmap(file);
    const esc = Math.min(1, maxLado / Math.max(bmp.width, bmp.height));
    const cv = document.createElement('canvas');
    cv.width = Math.round(bmp.width * esc);
    cv.height = Math.round(bmp.height * esc);
    cv.getContext('2d').drawImage(bmp, 0, 0, cv.width, cv.height);
    const blob = await new Promise((r) => cv.toBlob(r, 'image/jpeg', calidad));
    return blob || file;
  } catch { return file; }
}

async function subirABucket(bucket, path, blob, tipo) {
  const up = await sb.storage.from(bucket).upload(path, blob, { contentType: tipo, upsert: false });
  if (up.error) throw new Error('No se pudo subir el archivo: ' + up.error.message);
  return path;
}

function abrirCobro(saldo) {
  $('cobroTexto').textContent = `Pedido ${S.parada.code} · hay que cobrar ${money(saldo)} en efectivo.`;
  $('cMonto').value = Number(saldo).toFixed(2);
  $('cNota').value = '';
  $('mCobro').classList.add('on');
}

async function registrarCobro() {
  const o = S.parada; if (!o) return;
  const monto = Number(($('cMonto').value || '').replace(',', '.'));
  if (!monto || monto <= 0) { toast('Monto inválido', 'err'); return; }
  const btn = $('btnCobroOk');
  btn.disabled = true; btn.textContent = 'Registrando…';
  const { error } = await sb.rpc('ts_courier_collect', {
    p_order_id: o.id, p_amount: monto, p_note: ($('cNota').value || '').trim() || null,
  });
  btn.disabled = false; btn.textContent = 'Registrar cobro';
  if (error) { toast(error.message, 'err'); return; }
  $('mCobro').classList.remove('on');
  toast('Cobro registrado ✓');
  await abrirParada(o.id);
}

/* ---------------- reagendar ---------------- */
async function abrirReagenda() {
  S.slot = null;
  $('rSlots').innerHTML = '<div class="vacio">Cargando franjas…</div>';
  $('btnReagendaOk').disabled = true;
  $('mReagenda').classList.add('on');

  const { data, error } = await sb.rpc('ts_courier_slots');
  if (error) { $('rSlots').innerHTML = `<div class="vacio">${esc(error.message)}</div>`; return; }
  const slots = data || [];
  if (!slots.length) { $('rSlots').innerHTML = '<div class="vacio">No hay franjas con cupo.</div>'; return; }

  $('rSlots').innerHTML = slots.slice(0, 40).map((s) => `
    <button class="slot" data-id="${s.id}">
      <span>${String(s.fecha).split('-').reverse().join('/')} · ${esc(s.hora)}</span>
      <span class="cupo">${s.cupo} cupos</span>
    </button>`).join('');

  $('rSlots').querySelectorAll('.slot').forEach((b) => {
    b.onclick = () => {
      $('rSlots').querySelectorAll('.slot').forEach((x) => x.classList.remove('on'));
      b.classList.add('on');
      S.slot = b.dataset.id;
      $('btnReagendaOk').disabled = false;
    };
  });
}

async function confirmarReagenda() {
  if (!S.parada || !S.slot) return;
  const btn = $('btnReagendaOk');
  btn.disabled = true; btn.textContent = 'Cambiando…';
  const { error } = await sb.rpc('ts_courier_reschedule', {
    p_order_id: S.parada.id, p_slot_id: S.slot, p_reason: $('rMotivo').value,
  });
  btn.disabled = false; btn.textContent = 'Confirmar cambio';
  if (error) { toast(error.message, 'err'); return; }
  $('mReagenda').classList.remove('on');
  toast('Entrega reagendada');
  cerrarParada();
}

/* ---------------- escáner QR ---------------- */
async function abrirScanner(modo) {
  S.modoScan = modo || 'carga';
  if (!('mediaDevices' in navigator)) {
    toast('Este teléfono no abre la cámara aquí; escribí el código', 'err');
    (S.modoScan === 'entrega' ? $('eCodigoManual') : $('codigoManual'))?.focus();
    return;
  }
  if (!('BarcodeDetector' in window)) {
    toast('Tu navegador no lee QR. Escribí el código del bulto.', 'err');
    (S.modoScan === 'entrega' ? $('eCodigoManual') : $('codigoManual'))?.focus();
    return;
  }
  try {
    S.stream = await navigator.mediaDevices.getUserMedia({ video: { facingMode: 'environment' } });
  } catch {
    toast('No dio permiso de cámara. Escribí el código.', 'err');
    return;
  }
  const v = $('scVideo');
  v.srcObject = S.stream;
  await v.play();
  $('scanner').classList.add('on');

  const det = new BarcodeDetector({ formats: ['qr_code'] });
  S.loop = setInterval(async () => {
    try {
      const found = await det.detect(v);
      if (found && found.length) {
        const code = found[0].rawValue;
        cerrarScanner();
        escanear(code, S.modoScan);
      }
    } catch { /* frames sin código */ }
  }, 350);
}

function cerrarScanner() {
  clearInterval(S.loop); S.loop = null;
  if (S.stream) { S.stream.getTracks().forEach((t) => t.stop()); S.stream = null; }
  $('scanner').classList.remove('on');
}
