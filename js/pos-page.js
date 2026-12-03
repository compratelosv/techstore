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

function modalCerrar() {
  const sum = caja?.summary || {};
  abrirModal({
    titulo: `Cerrar caja ${caja?.session?.code || ''}`,
    pista: `Ventas ${money(sum.sales_total || 0)} · efectivo esperado ${money(sum.expected || 0)}. Contá el efectivo y escribí el total.`,
    cuerpo: `
      <div class="field"><label for="cjContado">Efectivo contado *</label>
        <input id="cjContado" inputmode="decimal" placeholder="0.00"></div>
      <div class="field"><label for="cjNota">Nota (opcional)</label>
        <input id="cjNota" placeholder="Faltó cambio, etc."></div>`,
    textoOk: 'Cerrar caja',
    onOk: async () => {
      const contado = Number(String($('#cjContado').value || '').replace(',', '.'));
      if (!Number.isFinite(contado) || contado < 0) return toast('Escribí el efectivo contado', 'err'), false;
      const { data, error } = await sb.rpc('ts_cash_close', {
        p_counted: contado,
        p_notes: $('#cjNota').value.trim() || null,
      });
      if (error) return toast(errMessage(error), 'err'), false;
      const dif = Number(data?.difference || 0);
      toast(dif === 0 ? 'Caja cerrada. Cuadra exacto.' : `Caja cerrada. Diferencia ${money(dif)}`, dif === 0 ? 'ok' : 'err');
      await cargarCaja();
    },
  });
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
