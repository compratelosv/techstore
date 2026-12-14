/**
 * pos-page.js — arranque del panel de punto de venta (pos.html).
 *
 * Responsabilidades:
 *  1. exigir sesión y rol de mostrador;
 *  2. pintar el estado de caja (abrir / mover / cerrar);
 *  3. montar el POS (js/pos.js) con las dependencias de core.js.
 *
 * El POS no cobra sin caja abierta: ts_place_order/ts_confirm_payment necesitan
 * una sesión de caja para arquear el efectivo. Por eso la caja vive en la barra
 * superior, siempre visible, y no dentro de un menú.
 */
import { sb, money, esc, toast, errMessage, getUser, getProfile, requireLogin, loadCurrency } from './core.js?v=765845e7';
import { initPos } from './pos.js?v=c562ce47';

const ROLES_POS = ['admin', 'cajero', 'vendedor', 'operador'];
const $ = (s) => document.querySelector(s);

let caja = null;          // { session, summary, orders, movements } | null
let ocupado = false;

/* ---------- arranque ---------- */

(async function boot() {
  const user = await requireLogin();
  if (!user) return;

  const perfil = await getProfile().catch(() => null);
  const rol = perfil?.role || '';

  if (!ROLES_POS.includes(rol)) {
    document.body.innerHTML = `
      <main style="padding:2rem;max-width:520px;margin:0 auto">
        <div class="panel">
          <h2 style="margin-top:0">Esta pantalla es del mostrador</h2>
          <p class="small muted">Tu cuenta tiene el rol <b>${esc(rol || 'sin rol')}</b> y no opera caja.
          Si necesitás vender, pedile al administrador que te asigne <b>cajero</b> o <b>vendedor</b>.</p>
          <p><a class="btn sm ghost" href="admin.html">Ir al panel</a></p>
        </div>
      </main>`;
    return;
  }

  $('#posUser').textContent = perfil?.full_name || user.email || '';

  await loadCurrency().catch(() => {});
  initPos({ sb, money, esc, toast, errMessage });

  await cargarCaja();
  cada(15000, cargarCaja);
  window.addEventListener('focus', cargarCaja);
  document.addEventListener('visibilitychange', () => { if (!document.hidden) cargarCaja(); });

  $('#cajaBtn').onclick = () => (caja ? modalCerrar() : modalAbrir());
  $('#cajaReportBtn').onclick = modalReporte;
})();

function cada(ms, fn) {
  let t = setInterval(fn, ms);
  document.addEventListener('visibilitychange', () => {
    clearInterval(t);
    if (!document.hidden) t = setInterval(fn, ms);
  });
}

/* ---------- estado de caja ---------- */

async function cargarCaja() {
  const { data, error } = await sb.rpc('ts_cash_current');
  if (error) {
    $('#cajaChip').textContent = 'Caja: sin acceso';
    $('#cajaChip').className = 'caja-chip cerrada';
    return;
  }
  caja = data || null;
  pintarCaja();
}

function pintarCaja() {
  const chip = $('#cajaChip');
  const btn = $('#cajaBtn');

  if (!caja) {
    chip.textContent = 'Caja cerrada';
    chip.className = 'caja-chip cerrada';
    btn.textContent = 'Abrir caja';
    return;
  }

  const s = caja.session || {};
  const sum = caja.summary || {};
  const ventas = Number(sum.sales_total || 0);
  const esperado = Number(sum.expected || 0);
  const n = Number(sum.sales_count || 0);

  chip.textContent = `${s.code || 'Caja'} · ${n} venta${n === 1 ? '' : 's'} · ${money(ventas)}`;
  chip.className = 'caja-chip abierta';
  chip.title = `Fondo ${money(s.opening_amount || 0)} · efectivo esperado ${money(esperado)}`;
  btn.textContent = 'Cerrar caja';
}

/* ---------- modal ---------- */

function abrirModal({ titulo, pista, cuerpo, onOk, textoOk = 'Confirmar' }) {
  $('#cajaModalTitle').textContent = titulo;
  $('#cajaModalHint').textContent = pista || '';
  $('#cajaModalBody').innerHTML = cuerpo;
  $('#cajaOk').textContent = textoOk;
  $('#cajaModal').hidden = false;

  const cerrar = () => { $('#cajaModal').hidden = true; $('#cajaOk').onclick = null; };
  $('#cajaCancel').onclick = cerrar;
  $('#cajaModal').onclick = (e) => { if (e.target.id === 'cajaModal') cerrar(); };

  $('#cajaOk').onclick = async () => {
    if (ocupado) return;
    ocupado = true;
    $('#cajaOk').disabled = true;
    try {
      const ok = await onOk();
      if (ok !== false) cerrar();
    } finally {
      ocupado = false;
      $('#cajaOk').disabled = false;
    }
  };

  const primero = $('#cajaModalBody').querySelector('input,select');
  if (primero) setTimeout(() => primero.focus(), 60);
}

function modalAbrir() {
  abrirModal({
    titulo: 'Abrir caja',
    pista: 'El fondo es el efectivo con el que arrancás el turno.',
    cuerpo: `
      <div class="field"><label for="cjFondo">Fondo inicial</label>
        <input id="cjFondo" inputmode="decimal" placeholder="0.00" value="0.00"></div>
      <div class="field"><label for="cjNota">Nota (opcional)</label>
        <input id="cjNota" placeholder="Turno de la mañana"></div>`,
    textoOk: 'Abrir',
    onOk: async () => {
      const fondo = Number(String($('#cjFondo').value || '0').replace(',', '.'));
      if (!(fondo >= 0)) return toast('El fondo no puede ser negativo', 'err'), false;
      const { error } = await sb.rpc('ts_cash_open', {
        p_opening: fondo,
        p_notes: $('#cjNota').value.trim() || null,
      });
      if (error) return toast(errMessage(error), 'err'), false;
      toast('Caja abierta');
      await cargarCaja();
    },
  });
}

const BILLS = [
  [100, 'Billete $100'], [50, 'Billete $50'], [20, 'Billete $20'],
  [10, 'Billete $10'], [5, 'Billete $5'], [2, 'Billete $2'], [1, 'Billete $1'],
  [0.5, 'Moneda 50¢'], [0.25, 'Moneda 25¢'], [0.1, 'Moneda 10¢'],
  [0.05, 'Moneda 5¢'], [0.01, 'Moneda 1¢'],
];

// suma el conteo por denominación y devuelve { total, breakdown }
function recalcBills() {
  let total = 0;
  const breakdown = {};
  document.querySelectorAll('#cjBills [data-bill]').forEach((el) => {
    const v = Number(el.dataset.bill);
    const n = Math.max(0, Math.floor(Number(el.value) || 0));
    el.value = n;
    breakdown[v] = n;
    total += n * v;
    const sub = el.closest('.bill-row')?.querySelector('[data-sub]');
    if (sub) sub.textContent = n ? money(n * v) : '—';
  });
  total = Math.round(total * 100) / 100;
  const ct = $('#cjCountedTotal');
  if (ct) ct.textContent = money(total);
  return { total, breakdown };
}

function modalCerrar() {
  const sum = caja?.summary || {};
  const esperado = Number(sum.expected || 0);
  abrirModal({
    titulo: `Cerrar caja ${caja?.session?.code || ''}`,
    pista: `Ventas ${money(sum.sales_total || 0)} · efectivo esperado ${money(esperado)}. Contá por denominación.`,
    cuerpo: `
      <div class="field"><label>Conteo por denominación</label>
        <div id="cjBills">
          ${BILLS.map(([v, label]) => `
            <div class="bill-row">
              <span class="small">${label}</span>
              <input type="number" min="0" step="1" value="0" data-bill="${v}" inputmode="numeric" aria-label="${label}">
              <span class="small muted bill-sub" data-sub="${v}">—</span>
            </div>`).join('')}
        </div>
        <div class="pos-total" style="margin-top:.5rem"><span>Total contado</span><span id="cjCountedTotal">$0.00</span></div>
        <div class="small" id="cjDiff" style="margin-top:.3rem"></div>
      </div>
      <div class="field"><label for="cjNota">Nota (opcional)</label>
        <input id="cjNota" placeholder="Faltó cambio, etc."></div>`,
    textoOk: 'Cerrar caja',
    onOk: async () => {
      const { total, breakdown } = recalcBills();
      const { data, error } = await sb.rpc('ts_cash_close', {
        p_counted: total,
        p_breakdown: breakdown,
        p_notes: $('#cjNota').value.trim() || null,
      });
      if (error) return toast(errMessage(error), 'err'), false;
      const dif = Number(data?.difference || 0);
      toast(dif === 0 ? 'Caja cerrada. Cuadra exacto.' : `Caja cerrada. Diferencia ${money(dif)}`, dif === 0 ? 'ok' : 'err');
      await cargarCaja();
    },
  });

  // diferencia en vivo mientras el cajero cuenta
  const upd = () => {
    const { total } = recalcBills();
    const d = Math.round((total - esperado) * 100) / 100;
    const el = $('#cjDiff');
    if (el) el.innerHTML = d === 0
      ? '<span style="color:var(--ok,#4ec9a5)">Cuadra exacto ✓</span>'
      : `<span style="color:${d > 0 ? 'var(--warn,#e3b341)' : 'var(--bad,#f06b6b)'}">${d > 0 ? 'Sobrante' : 'Faltante'} de ${money(Math.abs(d))}</span>`;
  };
  $('#cjBills').addEventListener('input', upd);
  upd();
}

// reporte de ventas del día (hoy) en el mostrador
async function modalReporte() {
  abrirModal({
    titulo: 'Ventas de hoy',
    pista: new Date().toLocaleDateString('es-SV', { weekday: 'long', day: 'numeric', month: 'long' }),
    cuerpo: '<div class="small muted" style="padding:1rem 0;text-align:center">Cargando…</div>',
    textoOk: 'Cerrar',
    onOk: () => true,
  });
  const { data, error } = await sb.rpc('ts_sales_summary', { p_days: 1 });
  if (error) {
    $('#cajaModalBody').innerHTML = `<p class="small muted">${esc(errMessage(error))}</p>`;
    return;
  }
  const t = data.totals || {};
  const pay = data.by_payment || [];
  $('#cajaModalBody').innerHTML = `
    <div class="report-grid">
      <div class="report-cell"><span class="small muted">Ingresos</span><b>${money(t.revenue)}</b></div>
      <div class="report-cell"><span class="small muted">Pedidos</span><b>${t.orders || 0}</b></div>
      <div class="report-cell"><span class="small muted">Ticket prom.</span><b>${money(t.avg_ticket)}</b></div>
      <div class="report-cell"><span class="small muted">Unidades</span><b>${t.units || 0}</b></div>
    </div>
    <div class="small muted" style="margin:.7rem 0 .3rem">Por forma de pago</div>
    ${pay.length
      ? pay.map((p) => `
          <div class="line" style="grid-template-columns:1fr auto;padding:.35rem 0">
            <span>${esc(String(p.provider))}</span><b>${money(p.revenue)}</b>
          </div>`).join('')
      : '<p class="small muted">Sin pagos registrados hoy.</p>'}
  `;
}

/* ---------- movimientos de caja (ingreso, retiro, egreso) ---------- */

document.addEventListener('keydown', (e) => {
  if (e.key === 'F2' && caja) { e.preventDefault(); modalMovimiento(); }
});

function modalMovimiento() {
  abrirModal({
    titulo: 'Movimiento de caja',
    pista: 'Ingreso: entra efectivo. Egreso: sale por un gasto. Retiro: va al banco o a la caja fuerte.',
    cuerpo: `
      <div class="field"><label for="mvKind">Tipo</label>
        <select id="mvKind">
          <option value="ingreso">Ingreso</option>
          <option value="egreso">Egreso</option>
          <option value="retiro">Retiro</option>
        </select></div>
      <div class="field"><label for="mvMonto">Monto *</label>
        <input id="mvMonto" inputmode="decimal" placeholder="0.00"></div>
      <div class="field"><label for="mvRazon">Motivo</label>
        <input id="mvRazon" placeholder="Compra de bolsas"></div>`,
    textoOk: 'Registrar',
    onOk: async () => {
      const monto = Number(String($('#mvMonto').value || '').replace(',', '.'));
      if (!Number.isFinite(monto) || monto <= 0) return toast('El monto debe ser mayor que cero', 'err'), false;
      const { error } = await sb.rpc('ts_cash_movement', {
        p_kind: $('#mvKind').value,
        p_amount: monto,
        p_reason: $('#mvRazon').value.trim() || null,
      });
      if (error) return toast(errMessage(error), 'err'), false;
      toast('Movimiento registrado');
      await cargarCaja();
    },
  });
}

// el POS no emite eventos: se engancha el botón de movimiento por teclado y
// por un botón flotante discreto (solo aparece con caja abierta)
function montarBotonMovimiento() {
  const b = document.createElement('button');
  b.type = 'button';
  b.className = 'btn sm ghost';
  b.textContent = 'Movimiento';
  b.id = 'cajaMovBtn';
  b.style.marginLeft = '.2rem';
  b.onclick = modalMovimiento;
  $('#cajaBtn').before(b);
}
montarBotonMovimiento();
