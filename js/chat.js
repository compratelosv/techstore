/* chat.js — mensajería en tiempo real (áreas, pedidos y directos)
   Realtime: Supabase postgres_changes filtrado por conversation_id. */
import { sb, esc, toast, getUser, getProfile } from './core.js?v=b480b79c';

const $ = (s) => document.querySelector(s);
const ICONO = { gerencia: '🏛️', bodega: '📦', transporte: '🛵', ventas: '🛒', pedido: '🧾', directo: '👤' };

const S = {
  yo: null, perfil: null, convs: [], activa: null,
  canal: null, llegada: 0, buscando: '', pollLista: null, pollHilo: null,
};

const hora = (iso) => new Date(iso).toLocaleTimeString('es-SV', { hour: '2-digit', minute: '2-digit' });
const dia = (iso) => new Date(iso).toLocaleDateString('es-SV', { day: '2-digit', month: 'short', year: 'numeric' });
const mismoDia = (a, b) => new Date(a).toDateString() === new Date(b).toDateString();

/* ---------------- arranque ---------------- */
async function arrancar() {
  const user = await getUser();
  if (!user) {
    $('#convs').innerHTML = `<div class="vacio">Necesitás iniciar sesión.<br><br>
      <a href="login.html" style="color:#5b7cfa">Entrar</a></div>`;
    return;
  }
  S.yo = user;
  S.perfil = await getProfile();

  const esCliente = S.perfil?.role === 'cliente';
  $('#volver').href = esCliente ? 'cuenta.html' : 'admin.html';
  $('#volver').textContent = esCliente ? '← Mi cuenta' : '← Panel';
  $('#titulo').textContent = esCliente ? 'Hablar con la tienda' : 'Chat del equipo';

  const { data, error } = await sb.rpc('ts_chat_bootstrap');
  if (error) {
    $('#convs').innerHTML = `<div class="vacio">No se pudo cargar: ${esc(error.message)}</div>`;
    return;
  }
  S.convs = data || [];

  // si llegan con ?order=… abrimos esa conversación
  const pedido = new URLSearchParams(location.search).get('order');
  if (pedido) {
    const { data: convId } = await sb.rpc('ts_chat_open_order', { p_order: pedido });
    if (convId) {
      await recargarLista();
      return abrir(convId);
    }
  }
  pintarLista();
  if (S.convs.length === 1) abrir(S.convs[0].id);
  S.pollLista = setInterval(recargarLista, 25000);
}

/* ---------------- lista ---------------- */
async function recargarLista() {
  const { data } = await sb.rpc('ts_chat_list');
  if (data) { S.convs = data; pintarLista(); }
}

function pintarLista() {
  const caja = $('#convs');
  const q = S.buscando.trim().toLowerCase();
  const lista = S.convs.filter((c) => !q || (c.title || '').toLowerCase().includes(q));
  if (!lista.length) {
    caja.innerHTML = `<div class="vacio">${S.convs.length
      ? 'Nada con ese nombre.'
      : 'Todavía no hay conversaciones.<br><br>Cuando tengas un pedido, aparecerá aquí.'}</div>`;
    return;
  }
  caja.innerHTML = lista.map((c) => {
    const ult = c.last;
    const quien = ult && ult.author && ult.author !== S.perfil?.full_name ? ult.author.split(' ')[0] + ': ' : '';
    const texto = ult ? (ult.kind === 'foto' ? '📷 Foto' : quemar(quien + (ult.body || ''))) : 'Sin mensajes todavía';
    return `<div class="conv ${c.id === S.activa ? 'on' : ''}" data-conv="${c.id}">
      <div class="ic">${ICONO[c.area] || ICONO[c.kind] || '💬'}</div>
      <div class="mid">
        <div class="t">${esc(c.title)}</div>
        <div class="s">${texto}</div>
      </div>
      <div class="rt">
        <span class="h">${ult ? hora(ult.at) : ''}</span>
        ${Number(c.unread) > 0 ? `<span class="b">${c.unread}</span>` : ''}
      </div>
    </div>`;
  }).join('');

  caja.querySelectorAll('[data-conv]').forEach((el) => {
    el.onclick = () => abrir(el.dataset.conv);
  });
}

const quemar = (s) => esc(String(s)).replace(/"/g, '&quot;');

/* ---------------- conversación abierta ---------------- */
async function abrir(id) {
  S.activa = id;
  pintarLista();
  document.body.classList.add('abierta');

  const c = S.convs.find((x) => x.id === id) || {};
  $('#sinHilo').hidden = true;
  $('#hiloHead').hidden = false;
  $('#msgs').hidden = false;
  $('#form').hidden = false;
  $('#hiloTitulo').textContent = c.title || 'Conversación';
  $('#hiloSub').textContent = c.kind === 'area'
    ? `Canal del área · ${c.area}`
    : c.kind === 'pedido' ? 'Conversación del pedido' : 'Directo';

  await cargarMensajes();
  await marcarLeido(id);
  suscribir(id);
  $('#texto').focus();
}

async function cargarMensajes() {
  const { data, error } = await sb.rpc('ts_chat_messages', { p_conv: S.activa, p_limit: 80 });
  if (error) { toast(error.message, 'err'); return; }
  const caja = $('#msgs');
  let ultimo = null;
  caja.innerHTML = (data || []).map((m) => {
    let cabecera = '';
    if (!ultimo || !mismoDia(ultimo, m.created_at)) cabecera = `<div class="fecha">${dia(m.created_at)}</div>`;
    ultimo = m.created_at;
    return cabecera + burbuja(m);
  }).join('') || '<div class="aviso">Sin mensajes. Escribí el primero.</div>';
  caja.scrollTop = caja.scrollHeight;
}

function burbuja(m) {
  const mio = m.author_id === S.yo.id;
  if (m.kind === 'sistema') return `<div class="m sis">${esc(m.body || '')}</div>`;
  const borrado = m.deleted_at ? '<i style="opacity:.6">mensaje borrado</i>' : '';
  const cuerpo = m.attachment_path
    ? `<div class="m foto">${m.body ? `<div style="padding:.15rem .2rem .3rem">${esc(m.body)}</div>` : ''}
       <a href="${esc(m.attachment_path)}" target="_blank" rel="noopener"><img src="${esc(m.attachment_path)}" alt="adjunto" loading="lazy"></a></div>`
    : `<div class="m ${mio ? 'mio' : ''}">
        ${mio ? '' : `<div class="quien">${esc((m.author || 'Alguien').split(' ')[0])}</div>`}
        <div>${esc(m.body || '')}${borrado}</div>
        <div class="hora">${hora(m.created_at)}</div>
      </div>`;
  return cuerpo;
}

async function marcarLeido(id) {
  await sb.rpc('ts_chat_read', { p_conv: id });
  const c = S.convs.find((x) => x.id === id);
  if (c) c.unread = 0;
  pintarLista();
}

/* ---------------- tiempo real ---------------- */
function cerrarCanal() {
  if (S.canal) { sb.removeChannel(S.canal); S.canal = null; }
  clearInterval(S.pollHilo);
  S.pollHilo = null;
  $('#hiloLive').hidden = true;
}

function suscribir(convId) {
  cerrarCanal();
  S.canal = sb.channel('chat:' + convId, { config: { presence: { key: `${S.yo.id}:${Math.random().toString(36).slice(2, 8)}` } } });

  S.canal.on('postgres_changes',
    { event: 'INSERT', schema: 'public', table: 'ts_chat_messages', filter: `conversation_id=eq.${convId}` },
    (p) => {
      if (p.new?.author_id === S.yo.id) return;      // ya lo pinté yo
      llegadaNueva();
    });

  S.canal.on('presence', { event: 'sync' }, () => {
    const gente = Object.values(S.canal.presenceState() || {}).flat();
    const n = gente.length;
    $('#hiloLive').hidden = n <= 1;
    $('#liveN').textContent = n === 2 ? '2 en línea' : `${n} en línea`;
  });

  S.canal.subscribe(async (st) => {
    if (st === 'SUBSCRIBED') {
      await S.canal.track({ nombre: S.perfil?.full_name || 'Alguien', id: S.yo.id });
    } else if (st === 'CHANNEL_ERROR' || st === 'TIMED_OUT') {
      // sin realtime: al menos refrescamos cada 10 s
      if (!S.pollHilo) S.pollHilo = setInterval(() => { if (S.activa === convId) llegadaNueva(); }, 10000);
    }
  });
}

/* llegó algo: recargamos el hilo (barato y sin duplicados) */
let pendiente = null;
function llegadaNueva() {
  if (pendiente) return;
  pendiente = setTimeout(async () => {
    pendiente = null;
    const antes = $('#msgs').scrollHeight - $('#msgs').scrollTop - $('#msgs').clientHeight;
    await cargarMensajes();
    if (antes < 120) $('#msgs').scrollTop = $('#msgs').scrollHeight;
    await marcarLeido(S.activa);
    await recargarLista();
  }, 220);
}

/* ---------------- enviar ---------------- */
$('#form').addEventListener('submit', async (e) => {
  e.preventDefault();
  const ta = $('#texto');
  const body = ta.value.trim();
  if (!body || !S.activa) return;
  const btn = $('#enviar');
  btn.disabled = true;
  ta.value = '';
  ta.style.height = 'auto';

  const { error } = await sb.rpc('ts_chat_send', { p_conv: S.activa, p_body: body });
  btn.disabled = false;
  if (error) { ta.value = body; return toast(error.message, 'err'); }
  await cargarMensajes();
  $('#msgs').scrollTop = $('#msgs').scrollHeight;
  await recargarLista();
});

$('#texto').addEventListener('keydown', (e) => {
  if (e.key === 'Enter' && !e.shiftKey) { e.preventDefault(); $('#form').requestSubmit(); }
});
$('#texto').addEventListener('input', (e) => {
  e.target.style.height = 'auto';
  e.target.style.height = Math.min(e.target.scrollHeight, 144) + 'px';
});

$('#buscar').addEventListener('input', (e) => { S.buscando = e.target.value; pintarLista(); });
$('#btnAtras').onclick = () => document.body.classList.remove('abierta');

document.addEventListener('visibilitychange', () => {
  if (document.visibilityState === 'visible') { recargarLista(); if (S.activa) llegadaNueva(); }
});

arrancar();
