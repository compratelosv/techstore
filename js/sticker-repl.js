/* sticker-repl.js — etiqueta imprimible del reemplazo (QR propio) */
import { sb, esc, toast, errMessage, getUser, fmtDate } from './core.js?v=b480b79c';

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

function fmtDia(d) {
  if (!d) return '';
  const p = String(d).slice(0, 10).split('-').map(Number);
  if (p.length !== 3 || !p[0]) return String(d);
  return new Date(p[0], p[1] - 1, p[2])
    .toLocaleDateString('es-SV', { weekday: 'short', day: '2-digit', month: 'short' });
}

async function load() {
  const user = await getUser();
  if (!user) { location.replace('admin.html'); return; }

  if (!id) {
    host.innerHTML = '<p class="hint">Falta el reemplazo.</p>';
    return;
  }

  const { data: r, error } = await sb.rpc('ts_replacement_label', { p_id: id });
  if (error || !r) {
    host.innerHTML = `<p class="hint">${esc(error ? errMessage(error) : 'Reemplazo no encontrado')}</p>`;
    return;
  }

  if (!r.qr_code) {
    host.innerHTML = '<p class="hint">Ese reemplazo todavía no tiene etiqueta: el cliente aún no eligió día y hora.</p>';
    return;
  }

  const hora = r.slot_start ? String(r.slot_start).slice(0, 5) + '-' + String(r.slot_end).slice(0, 5) : '';

  host.innerHTML = `
    <div class="label">
      <canvas class="qr-canvas"></canvas>
      <div>
        <p class="code">${esc(r.order_code)}</p>
        <div class="pkg">${esc(r.qr_code)}</div>
        <div class="bulto">REEMPLAZO</div>
        <div class="meta">${esc(r.customer_name || '')}</div>
        <div class="sub">${esc(r.point_name || 'Punto de entrega')}</div>
        <div class="sub">${fmtDia(r.slot_date)} ${hora}</div>
        <div class="items">
          <div><span>${esc(r.product_name || 'Producto')}</span><span>×${r.qty || 1}</span></div>
        </div>
        <div class="foot">
          <span>TechStore SV</span>
          <span>${esc(r.status)}</span>
        </div>
      </div>
    </div>`;

  document.querySelectorAll('.qr-canvas').forEach((c) => drawQR(c, r.qr_code, 208));
  document.title = `Reemplazo ${r.order_code}`;
}

document.getElementById('printBtn').onclick = () => window.print();

load().catch((err) => toast(errMessage(err), 'err'));
