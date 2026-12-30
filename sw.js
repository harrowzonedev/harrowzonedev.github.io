/* keeps a copy of the whole game on the headset, so it starts at once and without a network.
   A new version of the game is fetched in the background and used from the next start on. */
const NAME = 'harrow-57fec32ba408', ALL = ["./","manifest.webmanifest","privacy.html","fonts/fonts.css","fonts/barlow-condensed-latin-400-normal.woff2","fonts/barlow-condensed-latin-500-normal.woff2","fonts/barlow-condensed-latin-600-normal.woff2","fonts/barlow-condensed-latin-700-normal.woff2","fonts/big-shoulders-stencil-display-latin-800-normal.woff2","icons/icon-192.png","icons/icon-512.png","icons/icon-512-maskable.png"];
self.addEventListener('install', e => e.waitUntil(caches.open(NAME).then(c => c.addAll(ALL.map(u => new Request(u, { cache: 'reload' })))).then(() => self.skipWaiting())));
self.addEventListener('activate', e => e.waitUntil(caches.keys().then(ks => Promise.all(ks.filter(k => k.startsWith('harrow-') && k !== NAME).map(k => caches.delete(k)))).then(() => self.clients.claim())));
self.addEventListener('fetch', e => {
  const r = e.request, u = new URL(r.url); if (r.method !== 'GET' || u.origin !== location.origin || u.pathname.includes('/.well-known/')) return;
  const home = new URL('./', location).pathname, game = u.pathname === home || u.pathname === home + 'index.html';
  e.respondWith(caches.open(NAME).then(c => c.match(game ? './' : r, { ignoreSearch: true })).then(x => x || fetch(r)));
});
