import { sb, esc, toast, mountHeader, getUser, errMessage } from './core.js?v=c15f924a';

const P = new URLSearchParams(location.search);
const ID = P.get('id');
const $ = (id) => document.getElementById(id);

let REPL = null;
let SLOTS = [];

function fmtDia(d) {
  if (!d) return '';
  const p = String(d).slice(0, 10).split('-').map(Number);
  if (p.length !== 3 || !p[0]) return String(d);
  return new Date(p[0], p[1] - 1, p[2])
    .toLocaleDateString('es-SV', { weekday: 'short', day: '2-digit', month: 'short' });
}
const fmtHora = (t) => String(t || '').slice(0, 5);

async function boot() {
  mountHeader();

  const user = await getUser();
  if (!user) {
    location.replace('cuenta.html?next=' + encodeURIComponent('reemplazo.html' + location.search));
    return;
  }

  const { data, error } = await sb.rpc('ts_my_replacements');
  const list = Array.isArray(data) ? data : [];
  const r = (ID && list.find((x) => x.id === ID)) || (list.length === 1 ? list[0] : null);
  if (error || !r || r.status === 'cancelado') {
    $('replEmpty').hidden = false;
    return;
  }

  REPL = r;
  $('replWrap').hidden = false;
  pintar(r);
  construirPasos();
  await cargarSlots();
}

function pintar(r) {
  $('rProduct').textContent = r.product_name || 'Producto';
  $('rOrder').textContent = r.order_code || '—';
  $('rQty').textContent = r.qty > 1 ? r.qty + ' unidades' : '1 unidad';

  $('rLines').innerHTML =
    `<div class="acc-row"><span>${esc(r.product_name || 'Producto')}</span><b>$0.00</b></div>`;

  $('rTotals').innerHTML = `
    <div class="acc-row"><span>Reemplazo</span><b>$0.00</b></div>
    <div class="acc-row" style="border-top:1px solid var(--line);padding-top:.6rem;margin-top:.4rem">
      <span><b>Total a pagar</b></span><b>$0.00</b>
    </div>
    <p class="small muted" style="margin:.5rem 0 0">
      Ya pagaste el pedido ${esc(r.order_code)}. Esta sustitución no genera cobro.
    </p>`;

  if (r.status === 'agendado' && r.slot_date) {
    $('rSubmit').textContent = 'Cambiar día y hora';
  }
}

async function cargarSlots() {
  const { data } = await sb.rpc('ts_slots_available', { p_point: null, p_days: 28 });
  SLOTS = (Array.isArray(data) ? data : []).filter((s) => !s.locked);

  if (!SLOTS.length) {
    $('rPoint').innerHTML = '<option value="">No hay horarios disponibles por ahora</option>';
    $('rSubmit').disabled = true;
    return;
  }

  const puntos = [...new Set(SLOTS.map((s) => s.point_name))];
  $('rPoint').innerHTML = '<option value="">Elegí un punto…</option>' +
    puntos.map((p) => `<option value="${esc(p)}">${esc(p)}</option>`).join('');
  $('rDate').innerHTML = '<option value="">Elegí un día…</option>';
  $('rSlot').innerHTML = '<option value="">Elegí una hora…</option>';

  if (REPL.point_name && puntos.includes(REPL.point_name)) {
    $('rPoint').value = REPL.point_name;
    llenarFechas();
    if (REPL.slot_date) {
      const d = String(REPL.slot_date).slice(0, 10);
      if ([...$('rDate').options].some((o) => o.value === d)) {
        $('rDate').value = d;
        llenarHoras();
        if (REPL.slot_id) $('rSlot').value = REPL.slot_id;
      }
    }
  }

  $('rPoint').onchange = llenarFechas;
  $('rDate').onchange = llenarHoras;
}

function llenarFechas() {
  const punto = $('rPoint').value;
  const fechas = [...new Set(SLOTS.filter((s) => s.point_name === punto).map((s) => s.date))];
  $('rDate').innerHTML = '<option value="">Elegí un día…</option>' +
    fechas.map((d) => `<option value="${d}">${fmtDia(d)}</option>`).join('');
  $('rSlot').innerHTML = '<option value="">Elegí una hora…</option>';
}

function llenarHoras() {
  const punto = $('rPoint').value;
  const dia = $('rDate').value;
  const arr = SLOTS.filter((s) => s.point_name === punto && s.date === dia);
  $('rSlot').innerHTML = '<option value="">Elegí una hora…</option>' +
    arr.map((s) => `<option value="${s.id}">${fmtHora(s.start)}–${fmtHora(s.end)}</option>`).join('');
  if (arr.length === 1) $('rSlot').value = arr[0].id;
}

/* misma mecánica de pasos que el checkout */
function construirPasos() {
  const form = $('replForm');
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
      b.textContent = 'Continuar';
      b.onclick = () => {
        if (n === 2 && (!$('rPoint').value || !$('rDate').value || !$('rSlot').value)) {
          return toast('Elegí punto, día y hora para seguir', 'err');
        }
        abrir(n + 1, true);
      };
      p.body.appendChild(b);
    }
  });

  abrir(1, false);
}

$('replForm').addEventListener('submit', async (e) => {
  e.preventDefault();

  if (!$('rPoint').value) return toast('Elegí el punto de entrega', 'err');
  if (!$('rDate').value) return toast('Elegí el día', 'err');
  const slotId = $('rSlot').value;
  if (!slotId) return toast('Elegí la hora', 'err');

  const btn = $('rSubmit');
  const textoBtn = btn.textContent;
  btn.disabled = true;
  btn.textContent = 'Reservando…';

  const { data, error } = await sb.rpc('ts_reschedule_replacement', { p_id: REPL.id, p_slot_id: slotId });

  btn.disabled = false;
  btn.textContent = textoBtn;
  if (error) return toast(errMessage(error), 'err');

  const hora = $('rSlot').selectedOptions[0]?.textContent || '';
  $('replWrap').hidden = true;
  $('replDone').hidden = false;
  $('doneCita').textContent = data?.mensaje
    ? String(data.mensaje)
    : `Quedó agendado para ${fmtDia($('rDate').value)} · ${hora}`;
  window.scrollTo({ top: 0, behavior: 'smooth' });
});

boot();
