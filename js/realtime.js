/* ---------- tiempo real: el panel se entera solo de las novedades ---------- */

const RT_TABLAS = [
  { table: 'ts_orders', vista: 'orders' },
  { table: 'ts_order_items', vista: 'orders' },
  { table: 'ts_incidents', vista: 'incidents' },
  { table: 'ts_replacements', vista: 'reagendas' },
];

const rtEstado = {
  canal: null,
  pendiente: new Set(),
  timer: null,
  conectado: false,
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
    if (vistas.has('orders')) {
      await loadOrders();
      if (actual === 'pedidos' || actual === 'orders') renderOrders();
    }
    if (vistas.has('incidents')) {
      if (actual === 'incidencias' || actual === 'incidents') {
        await window.tsCargarIncidencias?.();
      }
      cargarAvisos?.();
    }
    if (vistas.has('reagendas')) {
      if (actual === 'reagendas') renderReagendas();
    }
    // si el pedido abierto en el cajón cambió, refrescarlo
    const abierto = document.querySelector('[data-order]')?.dataset.order;
    if (abierto && vistas.has('orders') && typeof openOrder === 'function') {
      const o = state.orders.find((x) => x.id === abierto);
      if (o) openOrder(o, { silencioso: true });
    }
    rtPintarIndicador(true);
  } catch (e) {
    console.warn('tiempo real:', e);
  }
}

function rtPintarIndicador(activo) {
  const el = document.getElementById('rtDot');
  if (!el) return;
  el.dataset.estado = activo ? 'vivo' : 'caido';
  el.title = activo ? 'En vivo: los cambios se ven solos' : 'Sin conexión en vivo';
}

function rtIniciar() {
  if (!sb || rtEstado.conectado) return;
  try {
    rtEstado.canal = sb
      .channel('panel-tiempo-real')
      .on('postgres_changes', { event: '*', schema: 'public', table: 'ts_orders' },
        () => rtProgramar('orders'))
      .on('postgres_changes', { event: '*', schema: 'public', table: 'ts_order_items' },
        () => rtProgramar('orders'))
      .on('postgres_changes', { event: '*', schema: 'public', table: 'ts_incidents' },
        () => rtProgramar('incidents'))
      .on('postgres_changes', { event: '*', schema: 'public', table: 'ts_replacements' },
        () => rtProgramar('reagendas'))
      .subscribe((estado) => {
        rtEstado.conectado = estado === 'SUBSCRIBED';
        rtPintarIndicador(rtEstado.conectado);
      });
  } catch (e) {
    console.warn('no se pudo abrir el canal en vivo:', e);
    rtPintarIndicador(false);
  }
}

function rtDetener() {
  if (rtEstado.canal) {
    try { sb.removeChannel(rtEstado.canal); } catch {}
    rtEstado.canal = null;
    rtEstado.conectado = false;
  }
}

/* Al volver a la pestaña, sincronizar por si se perdieron avisos. */
document.addEventListener('visibilitychange', () => {
  if (document.visibilityState !== 'visible') return;
  if (!rtEstado.conectado) rtIniciar();
  rtProgramar('orders');
  rtProgramar('incidents');
});
