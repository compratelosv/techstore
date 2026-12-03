/* Documento imprimible: ticket de compra y factura (CCF) */
import { sb, money, esc, errMessage, fmtDate, getUser } from './core.js?v=765845e7';

const params = new URLSearchParams(location.search);
const orderId = params.get('order');
const tipo = (params.get('tipo') || 'ccf') === 'ticket' ? 'ticket' : 'ccf';

const wrap = document.getElementById('docWrap');
const barTitle = document.getElementById('docBarTitle');

window.addEventListener('error', (e) => {
  wrap.innerHTML = `<p class="empty">Error: ${esc(String(e.message || e))}</p>`;
});
window.addEventListener('unhandledrejection', (e) => {
  wrap.innerHTML = `<p class="empty">Error: ${esc(String(e.reason?.message || e.reason || ''))}</p>`;
});

const TITULOS = {
  ticket: 'Ticket de compra',
  ccf: 'Factura de consumidor final',
};

function fechaHora(iso) {
  if (!iso) return '—';
  const d = new Date(iso);
  return d.toLocaleDateString('es-SV', { day: '2-digit', month: '2-digit', year: 'numeric' }) +
    ' · ' + d.toLocaleTimeString('es-SV', { hour: '2-digit', minute: '2-digit' });
}

async function cargar() {
  if (!orderId) {
    wrap.innerHTML = '<p class="empty">Falta el pedido en el enlace.</p>';
    return;
  }

  const user = await getUser();
  if (!user) {
    location.href = 'cuenta.html?next=' + encodeURIComponent(location.pathname + location.search);
    return;
  }

  const { data: d, error } = await sb.rpc('ts_order_document', { p_order_id: orderId, p_kind: tipo });
  if (error) {
    wrap.innerHTML = `<p class="empty">${esc(errMessage(error))}</p>`;
    return;
  }

  document.title = `${TITULOS[tipo]} ${d.folio} · TechStore SV`;
  barTitle.textContent = TITULOS[tipo];

  const em = d.issuer || {};
  const esTicket = tipo === 'ticket';
  const titulo = esTicket ? 'TICKET DE COMPRA' : 'FACTURA DE CONSUMIDOR FINAL';
  const nota = esTicket
    ? 'Este ticket es su comprobante de compra. Consérvelo: lo necesita para cualquier cambio o reclamo de garantía.'
    : 'Documento de consumidor final. Consérvelo: lo necesita para cualquier cambio o reclamo de garantía.';

  wrap.innerHTML = `
    <article class="doc">
      <header class="doc-head">
        <div class="doc-brand">
          <div class="doc-logo">TS</div>
          <div>
            <div class="doc-legal">${esc(em.trade_name || 'TechStore SV')}</div>
            <div class="doc-sub">${esc(em.legal_name || '')}</div>
          </div>
        </div>
        <div class="doc-meta">
          <div class="doc-kind">${esc(titulo)}</div>
          <div class="doc-folio mono">${esc(d.folio)}</div>
          <div class="doc-sub">${esc(fechaHora(d.issued_at))}</div>
        </div>
      </header>

      <section class="doc-two">
        <div>
          <div class="doc-lbl">Emisor</div>
          <div class="doc-line">NIT: <b>${esc(em.nit || '—')}</b></div>
          <div class="doc-line">NRC: <b>${esc(em.nrc || '—')}</b></div>
          <div class="doc-line">Giro: ${esc(em.activity || '—')}</div>
          <div class="doc-line">${esc([em.address, em.municipality, em.department].filter(Boolean).join(', '))}</div>
          <div class="doc-line">Tel. ${esc(em.phone || '—')}</div>
        </div>
        <div>
          <div class="doc-lbl">Cliente</div>
          <div class="doc-line"><b>${esc(d.customer_name || '—')}</b></div>
          ${d.customer_dui ? `<div class="doc-line">DUI: ${esc(d.customer_dui)}</div>` : ''}
          ${d.customer_phone ? `<div class="doc-line">Tel: ${esc(d.customer_phone)}</div>` : ''}
          ${d.customer_email ? `<div class="doc-line">${esc(d.customer_email)}</div>` : ''}
          <div class="doc-line">${esc([d.customer_address, d.customer_city].filter(Boolean).join(', ') || '—')}</div>
        </div>
      </section>

      <section class="doc-info">
        <span>Pedido: <b>${esc(d.order_code)}</b></span>
        <span>Entrega: <b>${d.fulfillment === 'retiro' ? 'Retiro en tienda' : 'Envío a domicilio'}</b></span>
        <span>Pagado: <b>${esc(fechaHora(d.paid_at))}</b></span>
        ${d.delivered_at ? `<span>Entregado: <b>${esc(fechaHora(d.delivered_at))}</b></span>` : ''}
      </section>

      <table class="doc-items">
        <thead>
          <tr><th>Cant.</th><th>Descripción</th><th class="r">Precio</th><th class="r">Total</th></tr>
        </thead>
        <tbody>
          ${(d.items || []).map((i) => `
            <tr>
              <td class="c">${i.qty}</td>
              <td>${esc(i.name)}<div class="doc-sku mono">${esc(i.sku || '')}</div></td>
              <td class="r">${money(i.unit_price)}</td>
              <td class="r">${money(i.line_total)}</td>
            </tr>`).join('')}
        </tbody>
      </table>

      <section class="doc-totals">
        <div><span>Subtotal</span><span>${money(d.subtotal)}</span></div>
        ${Number(d.discount) > 0 ? `<div><span>Descuento</span><span>−${money(d.discount)}</span></div>` : ''}
        <div><span>Envío</span><span>${Number(d.shipping_cost) > 0 ? money(d.shipping_cost) : 'Gratis'}</span></div>
        <div class="doc-total"><span>TOTAL</span><span>${money(d.total)}</span></div>
      </section>

      ${esTicket ? '' : `
        <section class="doc-ccf">
          <div class="doc-lbl">Resumen fiscal</div>
          <div class="doc-line">Operación: <b>Venta a consumidor final</b></div>
          <div class="doc-line">Condición de pago: <b>Contado</b></div>
        </section>`}

      <footer class="doc-foot">
        <p>${esc(nota)}</p>
        <p class="doc-thanks">Gracias por comprar en ${esc(em.trade_name || 'TechStore SV')}.</p>
      </footer>
    </article>`;

  document.getElementById('docActions').hidden = false;

  document.getElementById('docPrint').onclick = () => window.print();
  document.getElementById('docShare').onclick = async (ev) => {
    const btn = ev.currentTarget;
    const prev = btn.textContent;
    btn.disabled = true; btn.textContent = 'Enviando…';
    const { data: r, error: eW } = await sb.rpc('ts_send_document_whatsapp', {
      p_order_id: orderId, p_kind: tipo,
    });
    btn.disabled = false; btn.textContent = prev;
    const aviso = document.createElement('div');
    aviso.className = eW ? 'doc-sent err' : 'doc-sent';
    if (eW) {
      aviso.textContent = 'No se pudo enviar: ' + errMessage(eW);
    } else {
      aviso.textContent = `Envío simulado a ${r.telefono || 'sin número'} · ${r.folio}`;
    }
    wrap.querySelector('.doc-sent')?.remove();
    wrap.prepend(aviso);
    aviso.scrollIntoView({ block: 'start', behavior: 'smooth' });
  };
}

document.getElementById('docBack').onclick = () => {
  if (history.length > 1) history.back();
  else location.href = 'cuenta.html';
};

cargar();
