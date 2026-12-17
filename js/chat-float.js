/* chat-float.js — chat del equipo como widget flotante (estilo Messenger).
 * Se monta solo para personal (cualquier rol distinto de cliente).
 * El hilo se carga dentro de un iframe a chat.html?embed=1, reusando todo
 * el chat existente (tiempo real, fotos, directos, avisos push). */
import { sb, getUser, getProfile } from './core.js?v=d22a67b6';

const ES_SUBDIR = location.pathname.includes('/transporte/');
const CHAT_URL = (ES_SUBDIR ? '../' : '') + 'chat.html';

const $ = (s) => document.querySelector(s);
const root = () => document.getElementById('cf-root');

let poll = null;
let frameCargado = false;

function crearDom() {
  if (root()) return;
  const el = document.createElement('div');
  el.id = 'cf-root';
  el.className = 'cf-root';
  el.innerHTML = `
    <div class="cf-drawer" id="cf-drawer" hidden>
      <iframe id="cf-frame" title="Chat del equipo" allow="camera;microphone"></iframe>
    </div>
    <button class="cf-bubble" id="cf-bubble" type="button" aria-label="Chat del equipo" title="Chat del equipo">
      🗨️<span class="cf-badge" id="cf-badge" hidden>0</span>
    </button>`;
  document.body.appendChild(el);

  $('#cf-bubble').onclick = () => {
    $('#cf-drawer').hidden ? abrir() : cerrar();
  };

  // el iframe (chat.html en modo embed) avisa cuando tocan "✕ Cerrar"
  window.addEventListener('message', (e) => {
    if (e.origin !== location.origin) return;
    if (e.data && e.data.type === 'ts-chat-close') cerrar();
  });
}

function abrir(order) {
  const frame = $('#cf-frame');
  const bubble = $('#cf-bubble');
  $('#cf-drawer').hidden = false;
  if (bubble) bubble.hidden = true; // en el teléfono el panel es pantalla completa: no solapa el botón de enviar
  if (order || !frameCargado) {
    frame.src = CHAT_URL + '?embed=1' + (order ? '&order=' + encodeURIComponent(order) : '');
    frameCargado = true;
  }
}

function cerrar() {
  const d = $('#cf-drawer');
  const bubble = $('#cf-bubble');
  if (d) d.hidden = true;
  if (bubble) bubble.hidden = false;
}

/* no-leídos = suma de unread de todas las conversaciones visibles */
async function refrescarBadge() {
  if (!root()) return;
  try {
    const { data } = await sb.rpc('ts_chat_list');
    const total = (data || []).reduce((s, c) => s + (Number(c.unread) || 0), 0);
    const badge = $('#cf-badge');
    badge.hidden = total <= 0;
    badge.textContent = total > 9 ? '9+' : String(total);
  } catch { /* sin conexión o sin permiso: la burbuja queda como estaba */ }
}

async function init() {
  const user = await getUser();
  const perfil = user ? await getProfile() : null;
  const esPersonal = !!(perfil && perfil.role && perfil.role !== 'cliente');

  if (!esPersonal) {
    const el = root();
    if (el) el.remove();
    if (poll) { clearInterval(poll); poll = null; }
    frameCargado = false;
    return;
  }
  crearDom();
  refrescarBadge();
  if (!poll) poll = setInterval(refrescarBadge, 20000);
}

/* API pública para abrir el chat desde otros módulos (p. ej. "Escribir al cliente"). */
window.TSChatFloat = {
  async open() {
    await init();
    if (root()) abrir();
  },
  close() {
    if (root()) cerrar();
  },
  async openConversation(order) {
    await init();
    // si el drawer de pedido del panel está abierto, se cierra con su botón ✕
    const drawer = document.getElementById('drawer');
    if (drawer && drawer.classList.contains('open')) {
      const c = document.getElementById('dClose');
      if (c) c.click();
    }
    if (root()) abrir(order);
  },
};

sb.auth.onAuthStateChange(() => { init(); });
document.addEventListener('visibilitychange', () => {
  if (document.visibilityState === 'visible') refrescarBadge();
});
init();
