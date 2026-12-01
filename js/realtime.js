/* ---------- tiempo real: el panel se entera solo de las novedades ---------- */

import { sb } from './core.js?v=c15f924a';

const rtEstado = {
  canal: null,
  pendiente: new Set(),
  timer: null,
  conectado: false,
  intentos: 0,
  eventos: 0,
};

/** Junta varios avisos seguidos en un solo repintado. */
function rtProgramar(vista) {
  rtEstado.pendiente.add(vista);
  if (rtEstado.timer) return;
  rtEstado.timer = setTimeout(() => {
    const vistas = new Set(rtEstado.pendiente);
    rtEstado.pendiente.clear();
    rtEstado.timer = null;
    rtAplicar(vistas);
  }, 600);
}

async function rtAplicar(vistas) {
  const actual = location.hash.replace('#', '') || 'pedidos';
  try {
    if (vistas.has('orders') && window.tsRecargarPedidos) {
      await window.tsRecargarPedidos();
    }
    if (vistas.has('incidents')) {
      if (window.tsCargarIncidencias) await window.tsCargarIncidencias();
      window.cargarAvisos?.();
    }
    if (vistas.has('reagendas') && actual === 'reagendas' && window.tsRecargarReagendas) {
      window.tsRecargarReagendas();
    }
    if (vistas.has('messages') && window.tsRecargarMensajes) {
      window.tsRecargarMensajes();
    }
    if (window.tsRecargarReembolsos) window.tsRecargarReembolsos();
  } catch (e) {
    console.warn('[tiempo real] al repintar:', e);
  }
}

function rtPintar(activo) {
  const el = document.getElementById('rtDot');
  if (!el) return;
  el.dataset.estado = activo ? 'vivo' : 'caido';
  el.title = activo
    ? 'En vivo: los cambios aparecen solos, sin darle a Actualizar'
    : 'Sin conexión en vivo · usando recarga manual';
}

/**
 * Suscribe el panel a los cambios de la base.
 * Devuelve el canal para poder inspeccionarlo desde la consola.
 */
export function rtIniciar() {
  if (rtEstado.canal) return rtEstado.canal;

  const canal = sb
    .channel('panel-vivo')
    .on('postgres_changes',
      { event: '*', schema: 'public', table: 'ts_orders' },
      () => { rtEstado.eventos += 1; rtProgramar('orders'); })
    .on('postgres_changes',
      { event: '*', schema: 'public', table: 'ts_order_items' },
      () => { rtEstado.eventos += 1; rtProgramar('orders'); })
    .on('postgres_changes',
      { event: '*', schema: 'public', table: 'ts_incidents' },
      () => { rtEstado.eventos += 1; rtProgramar('incidents'); })
    .on('postgres_changes',
      { event: '*', schema: 'public', table: 'ts_replacements' },
      () => { rtEstado.eventos += 1; rtProgramar('reagendas'); })
    .on('postgres_changes',
      { event: '*', schema: 'public', table: 'ts_messages' },
      () => { rtEstado.eventos += 1; rtProgramar('messages'); });

  rtEstado.canal = canal;

  canal.subscribe((estado) => {
    if (estado === 'SUBSCRIBED') {
      rtEstado.conectado = true;
      rtEstado.intentos = 0;
      rtPintar(true);
      return;
    }
    if (estado === 'CHANNEL_ERROR' || estado === 'TIMED_OUT' || estado === 'CLOSED') {
      rtEstado.conectado = false;
      rtPintar(false);
      if (rtEstado.intentos < 3) {
        rtEstado.intentos += 1;
        const espera = 5000 * Math.pow(3, rtEstado.intentos - 1);
        setTimeout(() => { rtDetener(); rtIniciar(); }, espera);
      }
    }
  });

  return canal;
}

export function rtDetener() {
  if (rtEstado.canal) {
    try { sb.removeChannel(rtEstado.canal); } catch {}
    rtEstado.canal = null;
    rtEstado.conectado = false;
  }
}

/** Diagnóstico rápido desde la consola: __rtEstado() */
window.__rtEstado = () => ({
  conectado: rtEstado.conectado,
  estadoCanal: rtEstado.canal ? rtEstado.canal.state : null,
  topic: rtEstado.canal ? rtEstado.canal.topic : null,
  eventosRecibidos: rtEstado.eventos,
});

/* Al volver a la pestaña, sincronizar por si se perdieron avisos. */
document.addEventListener('visibilitychange', () => {
  if (document.visibilityState !== 'visible') return;
  if (!rtEstado.conectado) { rtDetener(); rtIniciar(); }
  rtProgramar('orders');
  rtProgramar('incidents');
});
