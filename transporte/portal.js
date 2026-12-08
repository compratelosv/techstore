/* Portal de Transporte — usa las funciones de la base ya existentes.
 * Cada acción la valida el servidor: acá solo se muestra lo que corresponde.
 */
import { sb, money, esc, toast, getProfile, STATUS_LABEL } from '../js/core.js';

const S = { scope: 'today', ordenes: [], parada: null, slot: null, stream: null, loop: null, ordenando: false };

const $ = (id) => document.getElementById(id);

const ESTADOS_OK = ['transportista', 'repartidor'];

/* ---------------- arranque ---------------- */
(async function init() {
  const perfil = await getProfile();
  if (!perfil) { location.replace('../staff.html'); return; }
  if (!ESTADOS_OK.includes(perfil.role)) { location.replace('../staff.html?no=transporte'); return; }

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
  $('btnCobroOk').onclick = registrarCobro;
  $('btnReagendaOk').onclick = confirmarReagenda;
  $('scCerrar').onclick = cerrarScanner;

  await cargar();
})();

/* ---------------- lista ---------------- */
async function cargar() {
  $('lista').innerHTML = '<div class="vacio">Cargando…</div>';
  const { data, error } = await sb.rpc('ts_courier_route', { p_scope: S.scope });
  if (error) {
    $('lista').innerHTML = `<div class="vacio">${esc(error.message)}</div>`;
    return;
  }
  S.ordenes = data || [];
  pintarLista();
  refrescarContadores();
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
    return `<button class="parada" data-id="${o.id}">
      <div class="fila"><span class="code">${esc(o.code)}</span>
        <span class="hora">${esc(o.fecha || '')} ${esc(o.hora || '')}</span></div>
      <div class="cliente">${esc(o.customer_name || 'Cliente')}</div>
      <div class="dir">${esc(o.ship_line1 || '')}${o.ship_city ? ' · ' + esc(o.ship_city) : ''}</div>
      <div class="pills">${pillEstado}
        ${cobrar > 0 ? `<span class="pill cobro">cobrar ${money(cobrar)}</span>` : '<span class="pill ok">pagado</span>'}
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
    sb.rpc('ts_courier_route', { p_scope: 'today' }),
    sb.rpc('ts_courier_route', { p_scope: 'pending' }),
    sb.rpc('ts_courier_route', { p_scope: 'done' }),
  ]);
  const h = hoy.data || [], p = pend.data || [], d = done.data || [];
  $('nPend').textContent = p.length;
  $('nRuta').textContent = h.filter((o) => o.status === 'en_ruta').length;
  $('nDone').textContent = d.length;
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
  pintarParada(data);
}

function pintarParada(o) {
  $('pCode').textContent = o.code;
  const st = STATUS_LABEL[o.status] || o.status;
  $('pEstado').textContent = st;

  const tel = (o.phone || '').replace(/[^\d+]/g, '');
  const wa = tel.replace(/\D/g, '');
  const dir = [o.address, o.city, o.dept].filter(Boolean).join(', ');
  const maps = 'https://www.google.com/maps/search/?api=1&query=' + encodeURIComponent(dir + ', El Salvador');

  const saldo = Math.max(0, Number(o.cod_amount || 0) - Number(o.cobrado || 0));

  $('pBody').innerHTML = `
    <div class="bloque">
      <h3>Cliente</h3>
      <div class="nombre">${esc(o.customer_name || 'Cliente')}</div>
      <div class="dato"><span class="ico">📞</span><span class="val">${esc(o.phone || 'sin teléfono')}</span></div>
      <div class="dato"><span class="ico">📍</span><span class="val">${esc(dir || 'sin dirección')}
        ${o.notes ? `<small>${esc(o.notes)}</small>` : ''}</span></div>
      ${o.slot ? `<div class="dato"><span class="ico">🕒</span><span class="val">${esc(o.slot.hora)} a ${esc(o.slot.hora_fin || '')} · ${esc(String(o.slot.fecha))}</span></div>` : ''}
      <div class="contactos">
        <a class="btn" href="${tel ? 'tel:' + tel : '#'}" ${tel ? '' : 'disabled'}>📞 Llamar</a>
        <a class="btn" href="${wa ? 'https://wa.me/503' + wa.replace(/^503/, '') : '#'}" target="_blank" rel="noopener">💬 WhatsApp</a>
        <a class="btn" href="${maps}" target="_blank" rel="noopener">🗺️ Mapa</a>
        <a class="btn" href="../chat.html" target="_blank" rel="noopener">🗨️ Chat tienda</a>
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

    ${(o.packages || []).length ? `<div class="bloque">
      <h3>Bultos</h3>
      ${o.packages.map((p) => `<div class="bulto"><span>📦 ${esc(p.label)}</span>
        <span class="est ${p.scanned ? 'si' : 'no'}">${p.scanned ? 'escaneado' : 'pendiente'}</span></div>`).join('')}
      <div class="campo" style="margin-top:12px">
        <label>Código del bulto (si la cámara no lee)</label>
        <input id="codigoManual" placeholder="TEC-... / código del QR" autocapitalize="characters">
      </div>
      <button class="btn" id="btnManual">Validar código</button>
    </div>` : ''}
  `;

  if ($('btnManual')) {
    $('btnManual').onclick = () => {
      const c = ($('codigoManual').value || '').trim();
      if (c) escanear(c);
    };
  }

  pintarAcciones(o, saldo);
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

  if (o.status === 'entregado') {
    a.innerHTML = '<button class="btn ghost full" id="accCerrar">Volver a la lista</button>';
    a.classList.add('on');
    $('accCerrar').onclick = cerrarParada;
    return;
  }

  const partes = [];
  if (o.status === 'listo') {
    partes.push('<button class="btn acc full" id="accSalir">🚚 Salí hacia el cliente</button>');
  }
  partes.push('<button class="btn" id="accScan">📷 Escanear bulto</button>');
  partes.push('<button class="btn ok" id="accEntregar">✅ Entregar</button>');
  if (saldo > 0) partes.push('<button class="btn warn" id="accCobrar">💵 Cobrar ' + money(saldo) + '</button>');
  partes.push('<button class="btn bad" id="accReagendar">📅 No estaba</button>');

  a.innerHTML = partes.join('');
  a.classList.add('on');

  if ($('accSalir')) $('accSalir').onclick = salir;
  $('accScan').onclick = abrirScanner;
  $('accEntregar').onclick = () => {
    $('eRecibio').value = '';
    $('eDoc').value = '';
    $('eFoto').value = '';
    $('eNota').value = '';
    $('eConforme').checked = true;
    $('mEntrega').classList.add('on');
  };
  if ($('accCobrar')) $('accCobrar').onclick = () => abrirCobro(saldo);
  $('accReagendar').onclick = abrirReagenda;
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

async function escanear(code) {
  if (!S.parada) return;
  const { data, error } = await sb.rpc('ts_courier_scan', { p_order_id: S.parada.id, p_code: code.trim() });
  if (error) { toast(error.message, 'err'); return; }
  toast('Bulto validado ✓');
  const id = S.parada.id;
  const paso = S.parada.status;
  await abrirParada(id);
  // el estado puede haber cambiado al escanear el último bulto
  if (S.parada && S.parada.status !== paso) { /* refrescado */ }
  void data;
}

async function registrarEntrega() {
  const o = S.parada; if (!o) return;
  const recibio = ($('eRecibio').value || '').trim();
  if (recibio.length < 3) { toast('Escribí quién recibió', 'err'); return; }
  const foto = $('eFoto').files && $('eFoto').files[0];
  if (!foto) {
    const seguir = confirm('No adjuntaste foto de la entrega.\n\n¿Registrar la entrega sin foto?');
    if (!seguir) return;
  }

  const btn = $('btnEntregaOk');
  btn.disabled = true; btn.textContent = 'Guardando…';
  try {
    let photo_path = null;
    if (foto) {
      const ext = (foto.name.split('.').pop() || 'jpg').toLowerCase();
      const path = `${o.id}/foto-${Date.now()}.${ext}`;
      const up = await sb.storage.from('ts_entregas').upload(path, foto, { contentType: foto.type || 'image/jpeg' });
      if (up.error) throw up.error;
      photo_path = path;
    }

    const { data: proof, error: insErr } = await sb.from('ts_delivery_proofs').insert({
      order_id: o.id,
      courier_id: (await getProfile()).id,
      received_by: recibio,
      doc_number: ($('eDoc').value || '').trim() || null,
      conformidad: $('eConforme').checked,
      notes: ($('eNota').value || '').trim() || null,
      photo_path,
      signature_path: null,
    }).select().single();
    if (insErr) throw insErr;

    const { error } = await sb.rpc('ts_courier_deliver', { p_order_id: o.id });
    if (error) {
      await sb.from('ts_delivery_proofs').delete().eq('id', proof.id);
      throw error;
    }

    $('mEntrega').classList.remove('on');
    toast('Entrega registrada. Comprobante enviado.');
    cerrarParada();
  } catch (e) {
    toast(e.message || String(e), 'err');
  } finally {
    btn.disabled = false; btn.textContent = 'Registrar entrega';
  }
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
async function abrirScanner() {
  if (!('mediaDevices' in navigator)) { toast('Este teléfono no abre la cámara aquí; escribí el código', 'err'); return; }
  if (!('BarcodeDetector' in window)) {
    toast('Tu navegador no lee QR. Escribí el código del bulto abajo.', 'err');
    $('codigoManual')?.focus();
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
        escanear(code);
      }
    } catch { /* frames sin código */ }
  }, 350);
}

function cerrarScanner() {
  clearInterval(S.loop); S.loop = null;
  if (S.stream) { S.stream.getTracks().forEach((t) => t.stop()); S.stream = null; }
  $('scanner').classList.remove('on');
}
