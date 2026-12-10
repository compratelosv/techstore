/* ficha-entrega.js — constancia de entrega de paquetes al transportista (bodega -> courier) */
import { sb, esc, getUser, fmtDate, toast } from './core.js?v=765845e7';

const qs = new URLSearchParams(location.search);
const todayISO = () => {
  const d = new Date();
  return new Date(d.getTime() - d.getTimezoneOffset() * 60000).toISOString().slice(0, 10);
};
let date = qs.get('date') || todayISO();
let courier = qs.get('courier') || '';

const sheet = document.getElementById('sheet');
const selC = document.getElementById('fCourier');
const inDate = document.getElementById('fDate');

function pintar(data) {
  const rows = (data && data.orders) || [];
  const fecha = fmtDate(`${date}T12:00:00`);
  const couriers = [...new Set(rows.map((r) => r.courier_name).filter(Boolean))];
  const quien = courier
    ? (rows[0]?.courier_name || (selC.selectedOptions[0]?.textContent || ''))
    : (couriers.length ? couriers.join(', ') : '—');
  const totalBultos = rows.reduce((a, r) => a + Number(r.scanned_bultos || 0), 0);
  const bodegaNombres = [...new Set(((data && data.bodegas) || []).map((b) => b.bodega_name).filter(Boolean))].join(', ') || '—';

  const filas = rows.length
    ? rows.map((r) => `
      <tr>
        <td><b>${esc(r.order_code)}</b><div class="sub" style="margin:1px 0 0">${esc(r.courier_name || '')}</div></td>
        <td>${esc(r.customer || '')}</td>
        <td><span class="tag">${esc(String(r.scanned_bultos || 0))}/${esc(String(r.total_bultos || 0))}</span></td>
        <td class="bultos">${(r.bultos || []).map((b) => `B${esc(String(b.seq))} · ${esc(b.scanned_at || '')}`).join('<br>')}</td>
      </tr>`).join('')
    : `<tr><td colspan="4"><div class="empty">No hay bultos escaneados (fase carga) para esta fecha${courier ? ' y transportista' : ''}.</div></td></tr>`;

  sheet.innerHTML = `
    <div class="brand">COMPRATELOSV</div>
    <div class="sub">Constancia de entrega de paquetes · bodega → transportista</div>
    <h1>Ficha de entrega al transportista</h1>
    <div class="meta">
      <div><b>Fecha:</b> ${esc(fecha)}</div>
      <div><b>Transportista:</b> ${esc(quien)}</div>
      <div><b>Pedidos:</b> ${rows.length}</div>
      <div><b>Bultos verificados:</b> ${totalBultos}</div>
      <div><b>Entregó (bodega):</b> <span id="bodegaName">${esc(bodegaNombres)}</span></div>
    </div>
    <table>
      <thead><tr><th>Pedido</th><th>Cliente</th><th>Bultos</th><th>Escaneado (hora)</th></tr></thead>
      <tbody>${filas}</tbody>
    </table>
    <div class="total">Total bultos verificados: ${totalBultos}</div>
    <p class="sub" style="margin-top:14px">Se deja constancia de que la bodega de Compratelosv entregó al transportista los paquetes indicados, verificados bulto por bulto mediante escaneo del QR de cada etiqueta.</p>
    <div class="firma"><div>Entregó (bodega)</div><div>Recibió (transportista)</div></div>
  `;
}

async function cargarCouriers() {
  try {
    const { data } = await sb.rpc('ts_list_couriers');
    const activos = (data || []).filter((c) => c.active !== false);
    selC.innerHTML = '<option value="">Todos</option>' + activos
      .map((c) => `<option value="${c.id}" ${c.id === courier ? 'selected' : ''}>${esc(c.full_name || 'Transportista')}</option>`)
      .join('');
  } catch { /* sin lista: queda "Todos" */ }
}

async function cargar() {
  inDate.value = date;
  selC.value = courier || '';
  sheet.innerHTML = '<p class="empty">Cargando…</p>';
  const { data, error } = await sb.rpc('ts_handover_sheet', {
    p_date: date,
    p_courier: courier || null,
  });
  if (error) { sheet.innerHTML = `<p class="empty">Error: ${esc(error.message)}</p>`; return; }
  pintar(data);
}

async function init() {
  const u = await getUser();
  if (!u) { location.replace('admin.html'); return; }
  await cargarCouriers();
  await cargar();
  document.getElementById('printBtn').onclick = () => window.print();
  document.getElementById('reloadBtn').onclick = () => {
    date = inDate.value || todayISO();
    courier = selC.value || '';
    history.replaceState(null, '', `?date=${date}${courier ? '&courier=' + courier : ''}`);
    cargar();
  };
  document.getElementById('regBtn').onclick = async (e) => {
    const btn = e.currentTarget;
    const c = selC.value || '';
    if (!c) return toast('Elegí un transportista primero', 'err');
    btn.disabled = true;
    const { data, error } = await sb.rpc('ts_handover_register', { p_courier: c, p_date: date });
    btn.disabled = false;
    if (error) return toast(error.message, 'err');
    toast(`Entrega registrada: ${data?.bodega_name || 'bodega'}`);
    cargar();
  };
}

init();
