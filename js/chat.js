/* chat.js — mensajería en tiempo real (áreas, pedidos y directos)
   Realtime: Supabase postgres_changes filtrado por conversation_id. */
import { sb, esc, toast, getUser, getProfile } from './core.js?v=d22a67b6';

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
  const embed = new URLSearchParams(location.search).has('embed');
  if (embed) {
    // dentro del widget flotante: el enlace de "volver" se vuelve "✕ Cerrar"
    document.body.classList.add('embed');
    $('#volver').removeAttribute('href');
    $('#volver').textContent = '✕';
    $('#volver').title = 'Cerrar chat';
    $('#volver').onclick = (e) => {
      e.preventDefault();
      window.parent.postMessage({ type: 'ts-chat-close' }, '*');
    };
  } else {
    $('#volver').href = esCliente ? 'cuenta.html' : 'admin.html';
    $('#volver').textContent = esCliente ? '← Mi cuenta' : '← Panel';
  }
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
  $('#btnBorrarConv').hidden = false;

  await cargarMensajes();
  await marcarLeido(id);
  suscribir(id);
  $('#texto').focus();
}

async function cargarMensajes() {
  const { data, error } = await sb.rpc('ts_chat_messages', { p_conv: S.activa, p_limit: 80 });
  if (error) { toast(error.message, 'err'); return; }

  // resolver enlaces firmados de las fotos (el bucket es privado)
  S.urls = {};
  const rutas = (data || []).filter((m) => m.attachment_path && !/^(https?|data|blob):/i.test(m.attachment_path))
                             .map((m) => m.attachment_path);
  if (rutas.length) {
    const { data: firmadas } = await sb.storage.from('chat').createSignedUrls(rutas, 3600);
    (firmadas || []).forEach((f) => { const u = f.signedUrl || f.signedURL; if (u) S.urls[f.path] = u; });
  }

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

  if (m.attachment_path) {
    const ruta = m.attachment_path;
    const url = /^(https?|data|blob):/i.test(ruta) ? ruta : (S.urls || {})[ruta];
    const img = url
      ? `<a href="${esc(url)}" target="_blank" rel="noopener">
           <img src="${esc(url)}" alt="foto" loading="lazy" style="max-width:min(320px,100%);max-height:340px;object-fit:cover">
         </a>`
      : '<div style="font-size:.78rem;color:#8ea0c8;padding:.3rem">📷 Foto (no se pudo cargar)</div>';
    return `<div class="m foto" style="${mio ? 'align-self:flex-end' : ''}">
      ${m.body ? `<div style="padding:.2rem .35rem .35rem;font-size:.86rem">${esc(m.body)}</div>` : ''}
      ${img}
      <div class="hora">${mio ? '' : esc((m.author || 'Alguien').split(' ')[0]) + ' · '}${hora(m.created_at)}</div>
    </div>`;
  }

  return `<div class="m ${mio ? 'mio' : ''}">
      ${mio ? '' : `<div class="quien">${esc((m.author || 'Alguien').split(' ')[0])}</div>`}
      <div>${esc(m.body || '')}${borrado}</div>
      <div class="hora">${hora(m.created_at)}</div>
    </div>`;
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
$('#btnAtras').onclick = () => {
  document.body.classList.remove('abierta');
  $('#btnBorrarConv').hidden = true;
};

/* ---------------- borrar conversación (solo para mí) ---------------- */
$('#btnBorrarConv').onclick = async () => {
  if (!S.activa) return;
  const c = S.convs.find((x) => x.id === S.activa) || {};
  const nombre = c.title || 'esta conversación';
  const ok = confirm(
    `¿Borrar "${nombre}" de tu lista?\n\n` +
    'Se borra solo para vos: la otra persona conserva su historial, ' +
    'y si llega un mensaje nuevo la conversación vuelve a aparecer.',
  );
  if (!ok) return;

  const { error } = await sb.rpc('ts_chat_borrar', { p_conv: S.activa });
  if (error) { toast(error.message, 'err'); return; }

  if (S.canal) { sb.removeChannel(S.canal); S.canal = null; }
  S.convs = S.convs.filter((x) => x.id !== S.activa);
  S.activa = null;
  document.body.classList.remove('abierta');
  $('#hiloHead').hidden = true;
  $('#msgs').hidden = true;
  $('#form').hidden = true;
  $('#sinHilo').hidden = false;
  pintarLista();
  toast('Conversación borrada de tu lista', 'ok');
};

document.addEventListener('visibilitychange', () => {
  if (document.visibilityState === 'visible') { recargarLista(); if (S.activa) llegadaNueva(); }
});

/* ---------------- adjuntar foto ---------------- */
$('#btnFoto').onclick = () => $('#foto').click();

$('#foto').onchange = async (e) => {
  const f = e.target.files && e.target.files[0];
  e.target.value = '';
  if (!f || !S.activa) return;
  if (!/^image\//.test(f.type || '')) return toast('Tiene que ser una imagen', 'err');
  if (f.size > 8 * 1024 * 1024) return toast('La foto pesa más de 8 MB', 'err');

  const ext = ((f.name.split('.').pop() || 'jpg').toLowerCase().replace(/[^a-z0-9]/g, '').slice(0, 5)) || 'jpg';
  const nombre = crypto.randomUUID ? crypto.randomUUID() : `${Date.now()}-${Math.random().toString(16).slice(2)}`;
  const ruta = `${S.activa}/${nombre}.${ext}`;
  const btn = $('#btnFoto');
  btn.disabled = true; btn.textContent = '…';

  const { error } = await sb.storage.from('chat').upload(ruta, f, { upsert: false, contentType: f.type || 'image/jpeg' });
  if (error) { btn.disabled = false; btn.textContent = '📷'; return toast(error.message, 'err'); }

  const nota = $('#texto').value.trim();
  const { error: e2 } = await sb.rpc('ts_chat_send', { p_conv: S.activa, p_body: nota || null, p_kind: 'foto', p_path: ruta });
  btn.disabled = false; btn.textContent = '📷';
  if (e2) return toast(e2.message, 'err');

  $('#texto').value = '';
  await cargarMensajes();
  $('#msgs').scrollTop = $('#msgs').scrollHeight;
  await recargarLista();
};

/* ---------------- chats directos ---------------- */
$('#btnNuevo').onclick = async () => {
  const dlg = $('#dlg');
  dlg.hidden = false;
  const caja = $('#contactos');
  caja.innerHTML = '<div class="vacio">Cargando…</div>';
  const { data, error } = await sb.rpc('ts_chat_contactos');
  if (error) { caja.innerHTML = `<div class="vacio">${esc(error.message)}</div>`; return; }
  if (!data || !data.length) { caja.innerHTML = '<div class="vacio">No hay compañeros para escribir.</div>'; return; }

  caja.innerHTML = data.map((c) => `<button type="button" data-user="${c.id}">
      <span>${esc(c.nombre || 'Sin nombre')}</span>
      <span class="r">${esc(c.rol || '')}</span></button>`).join('');

  caja.querySelectorAll('[data-user]').forEach((b) => {
    b.onclick = async () => {
      const { data: conv, error: e } = await sb.rpc('ts_chat_open_direct', { p_user: b.dataset.user });
      if (e) return toast(e.message, 'err');
      dlg.hidden = true;
      await recargarLista();
      abrir(conv);
    };
  });
};
$('#dlg').addEventListener('click', (e) => { if (e.target.id === 'dlg') $('#dlg').hidden = true; });

/* ---------------- avisos del navegador (push) ---------------- */
const VAPID = (document.querySelector('meta[name="vapid"]') || {}).content || '';

function b64aBytes(s) {
  const p = '='.repeat((4 - (s.length % 4)) % 4);
  const b = atob((s + p).replace(/-/g, '+').replace(/_/g, '/'));
  return Uint8Array.from(b, (c) => c.charCodeAt(0));
}
function bufB64(buf) {
  return btoa(String.fromCharCode(...new Uint8Array(buf)))
    .replace(/\+/g, '-').replace(/\//g, '_').replace(/=+$/, '');
}

async function prepararAvisos() {
  const btn = $('#btnAviso');
  if (!S.yo) { btn.hidden = true; return; }                 // sin sesión no tiene sentido
  if (!('serviceWorker' in navigator) || !('PushManager' in window) || !VAPID) {
    btn.hidden = true;
    return;
  }
  try {
    const reg = await navigator.serviceWorker.register('./sw.js');
    await navigator.serviceWorker.ready;
    const sub = await reg.pushManager.getSubscription();
    pintarAviso(sub ? 'on' : 'off');
  } catch (e) {
    btn.hidden = true;
  }
}

function pintarAviso(estado) {
  const btn = $('#btnAviso');
  btn.hidden = false;
  btn.classList.toggle('on', estado === 'on');
  btn.textContent = estado === 'on' ? '🔔 Avisos activos'
    : estado === 'bloq' ? '🔕 Avisos bloqueados'
    : '🔔 Avisarme';
}

$('#btnAviso').onclick = async () => {
  if (!('serviceWorker' in navigator)) return;
  const btn = $('#btnAviso');
  btn.disabled = true;
  try {
    const reg = await navigator.serviceWorker.ready;
    const sub = await reg.pushManager.getSubscription();

    if (sub) {                                   // ya estaba: desactivar
      const endpoint = sub.endpoint;
      await sub.unsubscribe();
      await sb.rpc('ts_push_borrar', { p_endpoint: endpoint });
      pintarAviso('off');
      toast('Avisos desactivados');
      return;
    }

    const perm = await Notification.requestPermission();
    if (perm !== 'granted') { pintarAviso('bloq'); toast('El navegador bloqueó los avisos', 'err'); return; }

    const nueva = await reg.pushManager.subscribe({
      userVisibleOnly: true,
      applicationServerKey: b64aBytes(VAPID),
    });
    const { error } = await sb.rpc('ts_push_save', {
      p_endpoint: nueva.endpoint,
      p_p256dh: bufB64(nueva.getKey('p256dh')),
      p_auth: bufB64(nueva.getKey('auth')),
      p_ua: (navigator.userAgent || '').slice(0, 200),
    });
    if (error) { await nueva.unsubscribe(); return toast(error.message, 'err'); }
    pintarAviso('on');
    toast('Listo: te aviso aunque tengas el chat cerrado');
  } catch (e) {
    toast(e.message || 'No se pudieron activar los avisos', 'err');
  } finally {
    btn.disabled = false;
  }
};

arrancar().then(() => prepararAvisos());
