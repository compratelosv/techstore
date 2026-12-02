/* sw.js — recibe los avisos del chat y abre la pantalla al tocarlos */
self.addEventListener('install', (e) => { e.waitUntil(self.skipWaiting()); });
self.addEventListener('activate', (e) => { e.waitUntil(self.clients.claim()); });

self.addEventListener('push', (event) => {
  let d = {};
  try { d = event.data ? event.data.json() : {}; } catch (_) { d = { body: event.data && event.data.text() }; }
  const titulo = d.title || 'TechStore';
  const opciones = {
    body: d.body || 'Nuevo mensaje',
    tag: d.tag || 'chat',
    renotify: true,
    badge: '/icon-192.png',
    icon: '/icon-192.png',
    data: { url: d.url || '/chat.html' },
  };
  event.waitUntil(self.registration.showNotification(titulo, opciones));
});

self.addEventListener('notificationclick', (event) => {
  event.notification.close();
  const destino = (event.notification.data && event.notification.data.url) || '/chat.html';
  event.waitUntil((async () => {
    const lista = await clients.matchAll({ type: 'window', includeUncontrolled: true });
    for (const c of lista) {
      if (c.url.includes('/chat.html')) { await c.focus(); return; }
    }
    await clients.openWindow(destino);
  })());
});
