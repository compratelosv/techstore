/* sticker.js — etiqueta imprimible del pedido (QR + SKUs) */
import { sb, esc, toast, errMessage, getUser, fmtDate } from './core.js?v=765845e7';

const host = document.getElementById('labelHost');
const id = new URLSearchParams(location.search).get('id');

function drawQR(canvas, text, px = 208) {
  const qr = window.qrcode(0, 'M');
  qr.addData(text);
  qr.make();
  const quiet = 2;
  const modules = qr.getModuleCount() + quiet * 2;
  const scale = Math.max(2, Math.floor(px / modules));
  const size = modules * scale;
  canvas.width = size;
  canvas.height = size;
  const ctx = canvas.getContext('2d');
  ctx.fillStyle = '#fff';
  ctx.fillRect(0, 0, size, size);
  ctx.fillStyle = '#000';
  for (let r = 0; r < qr.getModuleCount(); r++) {
    for (let c = 0; c < qr.getModuleCount(); c++) {
      if (qr.isDark(r, c)) {
        ctx.fillRect((c + quiet) * scale, (r + quiet) * scale, scale, scale);
      }
    }
  }
}

async function load() {
  const user = await getUser();
  if (!user) {
    location.replace('admin.html');
    return;
  }
  if (!id) {
    host.innerHTML = '<p class="hint">Falta el pedido.</p>';
    return;
  }

  const { data: o, error } = await sb.rpc('ts_order_label', { p_order_id: id });
  if (error || !o) {
    host.innerHTML = `<p class="hint">${esc(error ? errMessage(error) : 'Pedido no encontrado')}</p>`;
    return;
  }

  const pkgs = (o.packages && o.packages.length)
    ? o.packages
    : [{ seq: 1, total: 1, qr_code: o.qr_code || o.order_code, label: 'Bulto 1 de 1', items: o.items || [] }];
  const nTotal = pkgs[0].total || pkgs.length;

  const bloqueDe = (p) => {
    const items = (p.items && p.items.length) ? p.items : (o.items || []);
    return `
    <div class="label">
      <canvas class="qr-canvas"></canvas>
      <div>
        <p class="code">${esc(o.order_code)}</p>
        <div class="pkg">${esc(p.qr_code)}</div>
        <div class="bulto">BULTO ${p.seq} DE ${nTotal}</div>
        <div class="meta">${esc(o.customer_name || '')}</div>
        <div class="sub">${o.fulfillment === 'retiro' ? 'RETIRO EN TIENDA' : `ENVÍO · ${esc(o.city || '')}`}</div>
        <div class="sub">${fmtDate(o.created_at)} · ${o.channel === 'pos' ? 'POS' : 'ONLINE'}</div>
        <div class="items">
          ${items.map((i) => `<div><span>${esc(i.sku)} · ${esc(i.name)}</span><span class="q">×${i.qty}</span></div>`).join('')}
        </div>
        <div class="foot">
          <span>TechStore SV</span>
          <span>${items.reduce((n, i) => n + i.qty, 0)} pza(s) · bulto ${p.seq}/${nTotal}</span>
        </div>
      </div>
    </div>`;
  };

  host.innerHTML = pkgs.map(bloqueDe).join('');
  document.querySelectorAll('.qr-canvas').forEach((c, i) => drawQR(c, pkgs[i].qr_code, 208));

  document.title = `Etiqueta ${o.order_code}`;
  setTimeout(() => window.print(), 500);
}

document.getElementById('printBtn').onclick = () => window.print();

load().catch((err) => toast(errMessage(err), 'err'));
