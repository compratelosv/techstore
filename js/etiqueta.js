/* Etiqueta de entrega con el QR del paquete */
import { sb, esc, errMessage, getUser } from './core.js?v=c15f924a';

const orderId = new URLSearchParams(location.search).get('order');
const wrap = document.getElementById('lblWrap');

async function cargar() {
  if (!orderId) { wrap.innerHTML = '<p class="empty">Falta el pedido.</p>'; return; }

  const user = await getUser();
  if (!user) {
    location.href = 'cuenta.html?next=' + encodeURIComponent(location.pathname + location.search);
    return;
  }

  const { data: d, error } = await sb.rpc('ts_order_label', { p_order_id: orderId });
  if (error) { wrap.innerHTML = `<p class="empty">${esc(errMessage(error))}</p>`; return; }

  const dir = d.fulfillment === 'retiro'
    ? 'RETIRO EN TIENDA'
    : [d.address, d.city].filter(Boolean).join(', ') || 'ENVÍO A DOMICILIO';

  wrap.innerHTML = `
    <article class="lbl">
      <div class="lbl-top">
        <div class="lbl-brand">
          <div class="lbl-logo">TS</div>
          <div>
            <div class="lbl-co">TECHSTORE SV</div>
            <div class="lbl-small">Etiqueta de entrega</div>
          </div>
        </div>
        <div class="lbl-order">${esc(d.order_code)}</div>
      </div>

      <div class="lbl-qr" id="lblQr"></div>

      <div class="lbl-code mono" id="lblCode">${esc(d.qr_code)}</div>
      <div class="lbl-hint">Escanear este código al recibir en bodega y al entregar</div>

      <div class="lbl-sep"></div>

      <div class="lbl-cli">
        <div class="lbl-name">${esc(d.customer_name || '—')}</div>
        ${d.customer_dui ? `<div class="lbl-small">DUI: <b>${esc(d.customer_dui)}</b></div>` : ''}
        ${d.customer_phone ? `<div class="lbl-small">Tel: ${esc(d.customer_phone)}</div>` : ''}
        <div class="lbl-dir">${esc(dir)}</div>
        ${d.notes ? `<div class="lbl-small">Nota: ${esc(d.notes)}</div>` : ''}
      </div>

      <div class="lbl-sep"></div>

      <div class="lbl-items">
        ${(d.items || []).map((i) => `<div>${i.qty} × ${esc(i.name)}</div>`).join('')}
      </div>
    </article>`;

  new QRCode(document.getElementById('lblQr'), {
    text: d.qr_code,
    width: 300,
    height: 300,
    correctLevel: QRCode.CorrectLevel.M,
  });

  document.title = `Etiqueta ${d.qr_code} · TechStore SV`;
}

document.getElementById('lblPrint').onclick = () => window.print();
document.getElementById('lblBack').onclick = () => {
  if (history.length > 1) history.back();
  else location.href = 'staff.html';
};

cargar();
