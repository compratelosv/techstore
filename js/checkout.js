/* checkout.js — crea el pedido (pendiente_pago) con cupón, cita y aceptación de términos */
import { esPersonal, sb, money, esc, toast, mountHeader, getProfile, requireLogin, errMessage } from './core.js?v=d22a67b6';
import { getCart, cartTotal, clearCart } from './cart.js?v=213c08d9';

const items = getCart();
const zonesEl = document.getElementById('cZone');
const totalsEl = document.getElementById('totals');
const linesEl = document.getElementById('orderLines');
const shipFields = document.getElementById('shippingFields');
const pickupFields = document.getElementById('pickupFields');
const pointEl = document.getElementById('cPoint');
const dateEl = document.getElementById('cDate');
const slotEl = document.getElementById('cSlot');
const form = document.getElementById('checkoutForm');
const submitBtn = document.getElementById('submitBtn');
const promoInput = document.getElementById('cPromo');
const promoState = document.getElementById('promoState');

let zones = [];
let slots = [];
let promo = null; // { code, discount, message }

function pintarBotonCupon() {
  const b = document.getElementById('coNext3');
  if (!b) return;
  b.textContent = promo ? 'Continuar con descuento' : 'Continuar sin cupón';
}
let submitting = false;

function fulfillment() {
  return form.querySelector('input[name="fulfillment"]:checked').value;
}

const isPickup = () => fulfillment() === 'punto';

function shippingCost() {
  if (isPickup()) return 0;
  const z = zones.find((x) => x.id === zonesEl.value);
  if (!z) return 0;
  const sub = cartTotal();
  if (z.free_over !== null && sub >= Number(z.free_over)) return 0;
  return Number(z.cost);
}

function renderTotals() {
  const sub = cartTotal();
  const ship = shippingCost();
  const disc = promo ? Number(promo.discount) : 0;
  totalsEl.innerHTML = `
    <div class="summary-row"><span>Subtotal</span><span>${money(sub)}</span></div>
    ${disc > 0 ? `<div class="summary-row"><span>Descuento ${esc(promo.code)}</span><span style="color:var(--ok,#4ec9a5)">−${money(disc)}</span></div>` : ''}
    <div class="summary-row">
      <span>Entrega</span>
      <span>${isPickup() ? 'Punto de entrega · gratis' : ship === 0 ? 'Gratis' : money(ship)}</span>
    </div>
    <div class="summary-row total"><span>Total</span><span>${money(Math.max(sub - disc, 0) + ship)}</span></div>`;
}

function renderLines() {
  linesEl.innerHTML = items
    .map(
      (i) => `<div class="summary-row">
        <span>${esc(i.name)} <span class="muted small">×${i.qty}</span></span>
        <span>${money(i.price * i.qty)}</span>
      </div>`
    )
    .join('');
}

/* ---------- franjas de entrega ---------- */
function formatDay(iso) {
  const [y, m, d] = iso.split('-').map(Number);
  const dt = new Date(y, m - 1, d, 12);
  const txt = dt.toLocaleDateString('es-SV', { weekday: 'long', day: 'numeric', month: 'long' });
  return txt.charAt(0).toUpperCase() + txt.slice(1);
}

function renderSlotsForDate() {
  const day = dateEl.value;
  const list = slots.filter((s) => s.date === day);
  slotEl.innerHTML = list
    .map((s) => `<option value="${s.id}">${s.start} – ${s.end} · ${s.left} lugar(es)</option>`)
    .join('');
  if (list.length) slotEl.value = list[0].id;
}

function renderDates() {
  const dates = [...new Set(slots.map((s) => s.date))];
  dateEl.innerHTML = dates.map((d) => `<option value="${d}">${formatDay(d)}</option>`).join('');
  renderSlotsForDate();
}

async function loadSlots(pointId) {
  const { data, error } = await sb.rpc('ts_slots_available', { p_point: pointId || null, p_days: 28 });
  if (error) return toast(errMessage(error), 'err');
  slots = (data || []).filter((s) => s.left > 0);
  if (!slots.length) {
    dateEl.innerHTML = '<option value="">Sin franjas libres</option>';
    slotEl.innerHTML = '<option value="">—</option>';
    return toast('No hay franjas libres en las próximas 4 semanas', 'err');
  }
  renderDates();
}

async function boot() {
  await mountHeader({ active: 'cart' });
  const user = await requireLogin('checkout.html');
  if (await esPersonal()) { toast('Tu cuenta es de personal: no tiene carrito'); location.href = 'cuenta.html'; return; }
  if (!user) return;

  if (!items.length) {
    location.replace('carrito.html');
    return;
  }

  const [profile, zoneRes, pointsRes] = await Promise.all([
    getProfile(),
    sb.from('ts_shipping_zones').select('*').eq('active', true).order('cost'),
    sb.from('ts_pickup_points').select('*').eq('active', true).order('sort'),
  ]);

  zones = zoneRes.data || [];
  zonesEl.innerHTML = zones
    .map((z) => `<option value="${z.id}">${esc(z.name)} — ${money(z.cost)}${z.free_over ? ` (gratis desde ${money(z.free_over)})` : ''}</option>`)
    .join('');

  const points = pointsRes.data || [];
  pointEl.innerHTML = points.map((p) => `<option value="${p.id}">${esc(p.name)}</option>`).join('');
  if (points.length) await loadSlots(points[0].id);

  document.getElementById('cEmail').value = user.email || '';
  document.getElementById('cName').value = profile?.full_name || user.user_metadata?.full_name || '';

  const phoneEl = document.getElementById('cPhone');
  const stateEl = document.getElementById('phoneState');
  phoneEl.value = profile?.phone || '';

  // datos como texto, no como formulario editable
  const txt = (id, v) => { const el = document.getElementById(id); if (el) el.textContent = v || '—'; };
  txt('coName', profile?.full_name || user.user_metadata?.full_name);
  txt('coPhone', profile?.phone ? `${profile.phone}${profile.phone_verified ? ' ✓' : ' (sin verificar)'}` : 'sin número');
  txt('coEmail', user.email);
  txt('coPhoneConfirm', profile?.phone || 'sin número');
  if (stateEl) stateEl.textContent = '';
  window.__profile = profile;

  // Precargar los datos fiscales del perfil (CCF): se llenan una vez en la cuenta
  const prefillF = (id, v) => { const el = document.getElementById(id); if (el && v) el.value = v; };
  prefillF('cFactName', profile?.billing_name || profile?.full_name || '');
  prefillF('cDui', profile?.dui || '');
  prefillF('cNrc', profile?.nrc || '');
  prefillF('cFactAddr', profile?.address || '');
  prefillF('cNit', profile?.nit || '');

  if (profile?.phone_verified) {
    document.getElementById('waBlock')?.remove();
    submitBtn.disabled = false;
    submitBtn.textContent = 'Confirmar pedido';
  } else {
    try { sessionStorage.setItem('ts_return', 'checkout'); } catch {}
    if (!document.getElementById('waBlock')) {
      const box = document.createElement('div');
      box.id = 'waBlock';
      box.style.cssText = 'margin:.6rem 0 0;padding:.7rem .8rem;border:1px solid var(--bad,#f06b6b);border-radius:8px;background:rgba(240,107,107,.08)';
      box.innerHTML = '<p class="small" style="margin:0 0 .5rem"><strong>Falta verificar tu WhatsApp.</strong> Es el número por donde te avisamos el día de la entrega.</p>'
        + '<a class="btn sm primary" href="cuenta.html#whatsapp" id="waGo">Verificar mi WhatsApp ahora</a>';
      (document.getElementById('coRead') || stateEl?.parentElement || submitBtn.parentElement).after(box);
    }
    submitBtn.disabled = true;
    submitBtn.textContent = 'Verifica tu WhatsApp para comprar';
  }

  renderLines();
  renderTotals();
}

form.addEventListener('change', (e) => {
  if (e.target.name === 'fulfillment') {
    const pickup = isPickup();
    pickupFields.hidden = !pickup;
    shipFields.hidden = pickup;
    document.getElementById('cAddress').required = !pickup;
    document.getElementById('cCity').required = !pickup;
    zonesEl.required = !pickup;
  }
  renderTotals();
});

pointEl.addEventListener('change', () => loadSlots(pointEl.value));
dateEl.addEventListener('change', () => { renderSlotsForDate(); renderTotals(); });
slotEl.addEventListener('change', renderTotals);
zonesEl.addEventListener('change', renderTotals);

promoInput.addEventListener('input', () => {
  if (promo) {
    promo = null;
    promoState.textContent = '';
    renderTotals();
    pintarBotonCupon();
  }
});

/* ---- cupones disponibles del usuario (desplegable) ---- */
(async () => {
  try {
    const { data: { user } } = await sb.auth.getUser();
    if (!user) return;
    const { data } = await sb.rpc('ts_promo_options', {
      p_items: items.map((i) => ({ product_id: i.id, qty: i.qty })),
      p_uid: user.id,
    });
    const todas = Array.isArray(data) ? data : [];
    if (!todas.length) return;

    // El cupón de bienvenida es un regalo: se aplica solo, sin elegir nada.
    const auto = todas.find((o) => o.auto === true);
    const elegibles = todas.filter((o) => o.auto !== true);

    if (auto) {
      promoInput.value = auto.code;
      document.getElementById('promoApply').click();
      const aviso = document.getElementById('promoAuto');
      if (aviso) {
        aviso.hidden = false;
        aviso.innerHTML = `🎁 <b>Se aplicó tu cupón de bienvenida</b> · ${esc(auto.message || '')}`;
      }
    }

    const sel = document.getElementById('cPromoPick');
    const wrap = document.getElementById('promoPickWrap');
    const none = document.getElementById('promoNone');
    if (none) none.hidden = true;

    if (!sel || !wrap) return;
    if (!elegibles.length) { wrap.hidden = true; return; }

    sel.innerHTML = '<option value="">— elegí una promo —</option>' + elegibles.map((o) => {
      const desc = o.discount ? ` (−${money(o.discount)})` : '';
      const nom = o.name ? ` · ${o.name}` : '';
      return `<option value="${esc(o.code)}">${esc(o.code)}${esc(nom)} · ${esc(o.message || '')}${desc}</option>`;
    }).join('');
    wrap.hidden = false;
    sel.addEventListener('change', () => {
      if (!sel.value) return;
      promoInput.value = sel.value;
      document.getElementById('promoApply').click();
    });
  } catch (_) { /* sin sesión o sin cupones: queda el campo manual */ }
})();

document.getElementById('promoApply').addEventListener('click', async () => {
  const code = promoInput.value.trim();
  if (!code) return toast('Escribe un código', 'err');
  const { data, error } = await sb.rpc('ts_promo_check', {
    p_code: code,
    p_items: items.map((i) => ({ product_id: i.id, qty: i.qty, total: i.price * i.qty })),
  });
  if (error) return toast(errMessage(error), 'err');
  if (!data?.ok) {
    promo = null;
    promoState.textContent = data?.message || 'Cupón inválido';
    promoState.style.color = 'var(--bad,#f06b6b)';
    renderTotals();
    pintarBotonCupon();
    return;
  }
  promo = { code: data.code, discount: data.discount, message: data.message };
  promoState.textContent = `✓ ${data.code} · ${data.message} (−${money(data.discount)})`;
  promoState.style.color = 'var(--ok,#4ec9a5)';
  renderTotals();
  pintarBotonCupon();
});

/* --- factura: solo se despliegan los campos si la pide --- */
const cFact = document.getElementById('cFact');
const factBox = document.getElementById('factBox');
if (cFact) {
  cFact.addEventListener('change', () => {
    factBox.hidden = cFact.value !== 'ccf';
    if (cFact.value === 'ccf') document.getElementById('cFactName')?.focus();
  });
}

function datosFactura() {
  const v = (id) => document.getElementById(id)?.value.trim() || '';
  return {
    tipo: cFact?.value || 'ninguna',
    nombre: v('cFactName'),
    dui: v('cDui'),
    nrc: v('cNrc'),
    direccion: v('cFactAddr'),
    nit: v('cNit'),
  };
}

form.addEventListener('submit', async (e) => {
  e.preventDefault();
  if (submitting) return;

  if (!document.getElementById('cTerms').checked) {
    return toast('Debes aceptar los términos y la política de privacidad', 'err');
  }
  const name = document.getElementById('cName').value.trim();
  const phone = document.getElementById('cPhone').value.trim();
  if (!name || !phone) return toast('Falta tu nombre o WhatsApp', 'err');

  const pickup = isPickup();
  if (pickup && !slotEl.value) return toast('Elige día y hora de entrega', 'err');

  const fac = datosFactura();
  if (fac.tipo === 'ccf') {
    const esEmpresa = !!fac.nit; // con NIT se factura a nombre de una empresa (sin DUI)
    const faltan = [];
    if (!fac.nombre) faltan.push(esEmpresa ? 'razón social' : 'nombre según DUI');
    if (!fac.nrc) faltan.push('NRC');
    if (!fac.direccion) faltan.push('dirección');
    if (!fac.dui && !fac.nit) faltan.push('DUI o NIT (uno de los dos)');
    if (faltan.length) {
      factBox.hidden = false;
      const m = document.getElementById('factMsg');
      if (m) { m.textContent = 'Para emitir la factura hace falta: ' + faltan.join(', ') + '.'; m.className = 'fact-msg show err'; }
      return toast('Completá los datos de la factura', 'err');
    }
    if (fac.dui && !/^\d{8}-?\d$/.test(fac.dui.replace(/\s/g, ''))) {
      return toast('El DUI debe tener el formato 00000000-0', 'err');
    }
    if (fac.nit && !/^\d{4}-\d{6}-\d{3}-\d{1}$/.test(fac.nit.replace(/\s/g, ''))) {
      return toast('El NIT debe tener el formato 0614-000000-000-0', 'err');
    }
  }

  submitting = true;
  submitBtn.disabled = true;
  submitBtn.textContent = 'Creando pedido…';

  const payload = {
    p_items: items.map((i) => ({ product_id: i.id, qty: i.qty })),
    p_fulfillment: pickup ? 'retiro' : 'envio',
    p_customer: {
      name: fac.tipo === 'ccf' && fac.nombre ? fac.nombre : name,
      email: document.getElementById('cEmail').value.trim(),
      phone,
      terms: true,
      nit: fac.tipo === 'ccf' ? (fac.nit || null) : null,
      nrc: fac.tipo === 'ccf' ? fac.nrc : null,
      dui: fac.tipo === 'ccf' ? fac.dui : null,
      address: fac.tipo === 'ccf' ? fac.direccion : null,
    },
    p_shipping: pickup
      ? {}
      : {
          zone_id: zonesEl.value,
          line1: document.getElementById('cAddress').value.trim(),
          city: document.getElementById('cCity').value.trim(),
          department: document.getElementById('cDept').value.trim(),
          notes: document.getElementById('cNotes').value.trim(),
        },
    p_channel: 'online',
    p_promo: promo ? promo.code : null,
    p_slot: pickup ? slotEl.value : null,
    p_point: pickup ? pointEl.value : null,
  };

  const { data, error } = await sb.rpc('ts_place_order', payload);

  if (error) {
    toast(errMessage(error), 'err');
    submitting = false;
    submitBtn.disabled = false;
    submitBtn.textContent = 'Confirmar pedido';
    return;
  }

  clearCart();
  location.href = `pago.html?order=${data.id}`;
});

boot().catch((err) => toast(errMessage(err), 'err'));

/* ---- confirmar o cambiar el WhatsApp desde el checkout ---- */
document.getElementById('coChange')?.addEventListener('click', (e) => {
  e.preventDefault();
  document.getElementById('coConfirmPhone').hidden = false;
  document.getElementById('coReadNote').hidden = true;
});
document.getElementById('coPhoneOk')?.addEventListener('click', () => {
  document.getElementById('coConfirmPhone').hidden = true;
  document.getElementById('coReadNote').hidden = false;
});
document.getElementById('coPhoneNo')?.addEventListener('click', () => {
  try { sessionStorage.setItem('ts_return', 'checkout'); } catch {}
  location.href = 'cuenta.html#datos';
});

/* si vuelve del perfil con el número cambiado, refrescar la vista */
window.addEventListener('pageshow', () => {
  const p = window.__profile;
  if (p && typeof p === 'object') {
    const txt = (id, v) => { const el = document.getElementById(id); if (el) el.textContent = v || '—'; };
    txt('coPhone', p.phone ? `${p.phone}${p.phone_verified ? ' ✓' : ' (sin verificar)'}` : 'sin número');
    txt('coPhoneConfirm', p.phone || 'sin número');
  }
});

/* ================= checkout por pasos ================= */
(function construirPasosCheckout() {
  const form = document.getElementById('checkoutForm');
  if (!form) return;
  const hs = Array.from(form.querySelectorAll(':scope > h3'));
  if (hs.length < 2) return;

  const pasos = [];
  hs.forEach((h, i) => {
    const sec = document.createElement('section');
    sec.className = 'co-step';
    sec.dataset.paso = String(i + 1);

    const head = document.createElement('button');
    head.type = 'button';
    head.className = 'co-head';
    head.setAttribute('aria-expanded', 'false');
    const num = document.createElement('span'); num.className = 'co-num'; num.textContent = String(i + 1);
    const ttl = document.createElement('span'); ttl.className = 'co-ttl';
    ttl.textContent = h.textContent.replace(/^\s*\d+\s*·\s*/, '').trim();
    const st = document.createElement('span'); st.className = 'co-state';
    head.append(num, ttl, st);

    const body = document.createElement('div');
    body.className = 'co-body';

    h.replaceWith(sec);
    sec.append(head, body);

    let el = sec.nextSibling;
    while (el && !(el.nodeType === 1 && el.tagName === 'H3')) {
      const nx = el.nextSibling;
      body.appendChild(el);
      el = nx;
    }
    pasos.push({ sec, head, body });
  });

  const total = pasos.length;
  const val = (id) => (document.getElementById(id)?.value || '').trim();
  const formaActual = () => document.querySelector('input[name="fulfillment"]:checked')?.value;

  let maxPaso = 1;
  function abrir(n, conScroll) {
    maxPaso = Math.max(maxPaso, n);
    pasos.forEach((p, i) => {
      const idx = i + 1;
      p.sec.classList.toggle('open', idx === n);
      p.sec.classList.toggle('done', idx < maxPaso && idx !== n);
      p.sec.classList.toggle('locked', idx > maxPaso);
      p.head.setAttribute('aria-expanded', idx === n ? 'true' : 'false');
    });
    if (conScroll) {
      const y = pasos[n - 1].sec.getBoundingClientRect().top + window.scrollY - 14;
      window.scrollTo({ top: y, behavior: 'smooth' });
    }
  }

  function paso1Ok() {
    const c = document.getElementById('coConfirmPhone');
    return !c || c.hidden;
  }
  function paso2Ok() {
    if (formaActual() === 'envio') {
      return !!(val('cZone') && val('cAddress') && val('cCity'));
    }
    return !!(val('cPoint') && val('cDate') && val('cSlot'));
  }
  function paso4Ok() {
    if (val('cFact') !== 'ccf') return true;
    const dui = val('cDui'), nit = val('cNit');
    return !!(val('cFactName') && val('cNrc') && val('cFactAddr') && (dui || nit));
  }

  function avanzar(n) {
    if (n === 1 && !paso1Ok()) {
      document.getElementById('coConfirmPhone').hidden = false;
      document.getElementById('coReadNote').hidden = true;
      return toast('Confirmá tu número de WhatsApp para seguir', 'err');
    }
    if (n === 2 && !paso2Ok()) {
      return toast(formaActual() === 'envio'
        ? 'Elegí zona, dirección y municipio'
        : 'Elegí punto, día y hora', 'err');
    }
    if (n === 4 && !paso4Ok()) {
      return toast('Completá los datos de la factura', 'err');
    }
    abrir(Math.min(n + 1, total), true);
  }

  pasos.forEach((p, i) => {
    const n = i + 1;
    p.head.onclick = () => {
      if (p.sec.classList.contains('locked')) return;
      abrir(n, false);
    };
    if (n < total) {
      const b = document.createElement('button');
      b.type = 'button';
      b.className = 'btn primary block co-next';
      b.id = 'coNext' + n;
      b.textContent = n === 3 ? 'Continuar sin cupón' : 'Continuar';
      b.onclick = () => avanzar(n);
      p.body.appendChild(b);
    }
  });

  abrir(1, false);
  pintarBotonCupon();
})();
