// js/rastreo.js — rastreo público de un pedido (código + teléfono)
import { sb, esc, fmtDate, mountHeader, STATUS_LABEL } from './core.js?v=c15f924a';

await mountHeader({ active: '' });

const $ = (s) => document.querySelector(s);
const form = $('#fTrack');
const err = $('#tErr');
const out = $('#tResult');

// Permite enlaces del tipo rastreo.html?code=TEC-001234&phone=70000000
const qs = new URLSearchParams(location.search);
if (qs.get('code')) $('#tCode').value = qs.get('code');
if (qs.get('phone')) $('#tPhone').value = qs.get('phone');

function mostrarError(msg) {
  err.textContent = msg;
  err.hidden = false;
  out.innerHTML = '';
}

const PASOS = [
  { key: 'creado', titulo: 'Pedido creado', campo: 'created_at' },
  { key: 'pago', titulo: 'Pago confirmado' },
  { key: 'preparacion', titulo: 'Listo para entrega', campo: 'ready_at' },
  { key: 'camino', titulo: 'En camino' },
  { key: 'entregado', titulo: 'Entregado', campo: 'delivered_at' },
];

const ORDEN = ['pendiente_pago', 'pagado', 'en_preparacion', 'listo', 'en_ruta', 'entregado'];

function estadoDePasos(d) {
  const idx = ORDEN.indexOf(d.status);
  const entregado = d.status === 'entregado';
  return PASOS.map((p) => {
    let hecho = false;
    let ahora = false;
    if (p.key === 'creado') hecho = !!d.created_at;
    if (p.key === 'pago') hecho = idx >= 1;
    if (p.key === 'preparacion') hecho = !!d.ready_at || idx >= 3;
    if (p.key === 'camino') hecho = !!d.guia && (idx >= 4 || ['en_ruta', 'entregado'].includes(d.status));
    if (p.key === 'entregado') hecho = entregado;
    ahora = !hecho && (
      (p.key === 'pago' && d.status === 'pendiente_pago') ||
      (p.key === 'preparacion' && ['pagado', 'en_preparacion'].includes(d.status)) ||
      (p.key === 'camino' && d.status === 'en_ruta')
    );
    return { ...p, hecho, ahora };
  });
}

function render(d) {
  const pasos = estadoDePasos(d);
  const cuando = (p) => {
    if (p.campo && d[p.campo]) return fmtDate(d[p.campo]);
    if (p.key === 'camino' && d.guia) return `Guía ${esc(d.guia)}`;
    return '';
  };
  const ventana = d.eta_min
    ? `Entrega estimada: ${fmtDate(d.eta_min)}${d.eta_max ? ' – ' + fmtDate(d.eta_max) : ''}`
    : '';

  out.innerHTML = `
    <div class="card">
      <div class="row" style="justify-content:space-between;align-items:center;gap:.6rem;flex-wrap:wrap">
        <div>
          <div class="guia">${esc(d.code)}</div>
          <div class="small muted">${d.items_count} artículo(s) · ${d.fulfillment === 'retiro' ? 'Retiro en tienda' : 'Envío a domicilio'}</div>
        </div>
        <span class="pill">${esc(STATUS_LABEL[d.status] || d.status)}</span>
      </div>

      <ul class="tl">
        ${pasos.map((p) => `
          <li class="${p.hecho ? 'done' : p.ahora ? 'now' : ''}">
            <span class="dot">${p.hecho ? '✓' : p.ahora ? '•' : ''}</span>
            <b>${esc(p.titulo)}</b>
            ${cuando(p) ? `<span>${cuando(p)}</span>` : ''}
          </li>`).join('')}
      </ul>

      ${ventana ? `<p class="small" style="margin:.4rem 0 0">${esc(ventana)}</p>` : ''}
      ${d.guia ? `<p class="small muted" style="margin:.4rem 0 0">Transportista: ${esc(d.carrier || 'C807')} · guía <b class="guia">${esc(d.guia)}</b></p>` : ''}
      ${d.tracking_url ? `<a class="btn sm" style="margin-top:.6rem" href="${esc(d.tracking_url)}" target="_blank" rel="noopener">🔎 Seguimiento detallado del transportista</a>` : ''}
    </div>

    ${(d.events || []).length ? `<div class="card">
      <h3 class="small" style="margin:0 0 .5rem">Movimientos del envío</h3>
      ${d.events.map((e) => `
        <div class="small" style="padding:.35rem 0;border-bottom:1px solid var(--line)">
          <b>${esc(e.estatus || 'Estado ' + (e.codigo || ''))}</b>
          <span class="muted"> · ${e.fecha ? fmtDate(e.fecha) : ''}</span>
          ${e.observaciones ? `<div class="muted">${esc(e.observaciones)}</div>` : ''}
        </div>`).join('')}
    </div>` : ''}

    <p class="small muted" style="margin-top:1rem">
      ¿Algo no coincide? Escribinos desde <a href="soporte.html">Soporte</a> con el código ${esc(d.code)}.
    </p>`;
}

form.addEventListener('submit', async (e) => {
  e.preventDefault();
  err.hidden = true;
  const code = $('#tCode').value.trim();
  const phone = $('#tPhone').value.trim();
  if (!code || !phone) return mostrarError('Completá el código y el teléfono');

  const btn = form.querySelector('button');
  btn.disabled = true;
  btn.textContent = 'Buscando…';

  const { data, error } = await sb.rpc('ts_track_public', { p_code: code, p_phone: phone });

  btn.disabled = false;
  btn.textContent = 'Buscar';

  if (error) return mostrarError('No se pudo consultar: ' + (error.message || 'error de red'));
  if (!data) return mostrarError('No encontramos ese pedido');
  if (data.error) return mostrarError(data.error);

  render(data);
});

// Autoconsulta cuando el enlace trae código y teléfono (se ejecuta después de
// registrar el manejador; si no, el formulario se enviaría de forma nativa).
if (qs.get('code') && qs.get('phone')) form.requestSubmit();
