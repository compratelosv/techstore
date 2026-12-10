/* storefront.js — home + catálogo */
import { esPersonal, sb, money, esc, toast, mountHeader, errMessage } from './core.js?v=765845e7';
import { addItem, cartCount } from './cart.js?v=213c08d9';

let products = [];
let categories = [];
let activeCat = 'all';
let query = '';

const grid = document.getElementById('grid');
const empty = document.getElementById('emptyState');
const countEl = document.getElementById('catalogCount');
const filtersEl = document.getElementById('filters');

function stockTag(p) {
  if (p.stock === 0) return '<span class="stock-tag out">Agotado</span>';
  if (p.stock <= p.low_stock) return `<span class="stock-tag low">Quedan ${p.stock}</span>`;
  return '<span class="stock-tag">Disponible</span>';
}

function card(p) {
  return `
    <article class="card">
      <a class="card-img" href="producto.html?sku=${encodeURIComponent(p.sku)}">
        <img src="${esc(p.image_url || 'assets/img/placeholder.svg')}" alt="${esc(p.name)}" loading="lazy">
      </a>
      <div class="card-body">
        <span class="card-brand">${esc(p.brand || '')}</span>
        <a class="card-name" href="producto.html?sku=${encodeURIComponent(p.sku)}">${esc(p.name)}</a>
        <div class="card-foot">
          <div>
            <div class="price">${money(p.price)}</div>
            ${stockTag(p)}
          </div>
          <button class="btn primary" data-add="${p.id}" ${p.stock === 0 ? 'disabled' : ''}>
            ${p.stock === 0 ? 'Agotado' : 'Agregar'}
          </button>
        </div>
      </div>
    </article>`;
}

function visible() {
  const q = query.trim().toLowerCase();
  return products.filter((p) => {
    const okCat = activeCat === 'all' || p.category_id === activeCat;
    const okQ = !q ||
      p.name.toLowerCase().includes(q) ||
      (p.brand || '').toLowerCase().includes(q) ||
      (p.sku || '').toLowerCase().includes(q);
    return okCat && okQ;
  });
}

function render() {
  const items = visible();
  grid.innerHTML = items.map(card).join('');
  empty.hidden = items.length > 0;
  countEl.textContent = `${items.length} producto${items.length === 1 ? '' : 's'}`;
}

/** Tarjeta destacada del hero: el producto de mayor precio con stock. */
function renderHero(all) {
  const countBox = document.querySelector('#heroCount');
  if (countBox) countBox.textContent = String(all.length);

  const cardEl = document.querySelector('#heroCard');
  if (!cardEl) return;
  const pool = all.filter((p) => (p.stock ?? 0) > 0);
  const star = (pool.length ? pool : all).slice().sort((a, b) => Number(b.price) - Number(a.price))[0];
  if (!star) return;

  const img = document.querySelector('#heroImg');
  img.src = star.image_url || 'assets/img/placeholder.svg';
  img.alt = star.name;
  document.querySelector('#heroName').textContent = star.name;
  document.querySelector('#heroBrand').textContent = star.brand || '';
  document.querySelector('#heroDesc').textContent = star.description || '';
  document.querySelector('#heroPrice').textContent = money(star.price);
  const url = `producto.html?sku=${encodeURIComponent(star.sku)}`;
  document.querySelector('#heroLink').href = url;
  document.querySelector('#heroGo').href = url;
  cardEl.hidden = false;
}

async function load() {
  const [cats, prods] = await Promise.all([
    sb.from('ts_categories').select('*').order('sort_order'),
    sb.from('ts_products').select('*').eq('active', true).order('name'),
  ]);
  if (prods.error) {
    countEl.textContent = 'No se pudo cargar el catálogo';
    toast(errMessage(prods.error), 'err');
    return;
  }
  products = prods.data || [];
  // solo categorías con al menos un producto activo: evita filtros que no devuelven nada
  categories = (cats.data || []).filter((c) => products.some((p) => p.category_id === c.id));

  filtersEl.innerHTML =
    `<button class="chip active" data-cat="all">Todos</button>` +
    categories.map((c) => `<button class="chip" data-cat="${c.id}">${esc(c.name)}</button>`).join('');

  render();
  renderHero(products);
}

/* ---------- eventos ---------- */
filtersEl.addEventListener('click', (e) => {
  const btn = e.target.closest('[data-cat]');
  if (!btn) return;
  activeCat = btn.dataset.cat;
  filtersEl.querySelectorAll('.chip').forEach((c) => c.classList.toggle('active', c === btn));
  render();
});

document.getElementById('searchInput').addEventListener('input', (e) => {
  query = e.target.value;
  render();
});

grid.addEventListener('click', async (e) => {
  const btn = e.target.closest('[data-add]');
  if (!btn) return;
  const product = products.find((p) => p.id === btn.dataset.add);
  if (!product) return;
  if (await esPersonal()) { toast('Tu cuenta es de personal: no compra en la tienda'); return; }
  try {
    addItem(product, 1);
    toast(`${product.name} agregado al carrito`);
    const link = document.querySelector('.cart-link b');
    if (link) link.textContent = cartCount() || '';
  } catch (err) {
    toast(err.message, 'err');
  }
});

/* ---------- feed de Instagram ---------- */
const IG_FEED_URL = 'https://hnpjkaiylibjnrqgfiku.supabase.co/functions/v1/ig-feed';

async function mountInstagram() {
  const section = document.getElementById('igSection');
  const grid = document.getElementById('igFeed');
  if (!section || !grid) return;
  try {
    const [fr, sr] = await Promise.all([
      fetch(IG_FEED_URL),
      sb.from('ts_settings').select('value').eq('key', 'social').maybeSingle(),
    ]);
    const j = await fr.json();
    if (!j?.ok || !j.items?.length) { section.remove(); return; }
    const ig = sr?.data?.value?.instagram || {};
    const follow = document.getElementById('igFollow');
    if (follow) {
      const u = ig.url || (ig.handle ? `https://instagram.com/${ig.handle.replace(/^@/, '')}` : '');
      if (u) { follow.href = u; follow.textContent = `Seguir ${ig.handle || 'en Instagram'}`; }
      else follow.remove();
    }
    grid.innerHTML = j.items.map((m) => `
      <a class="ig-item" href="${esc(m.permalink || '#')}" target="_blank" rel="noopener noreferrer"
         aria-label="${esc(m.caption || 'Publicación de Instagram')}">
        <img src="${esc(m.media_url || m.thumbnail_url || '')}" alt="${esc(m.caption || 'Instagram')}" loading="lazy">
      </a>`).join('');
    section.hidden = false;
  } catch { section.remove(); }
}

mountHeader({ active: 'home' });
load();
mountInstagram();
