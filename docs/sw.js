// Офлайн-кэш: приложение открывается без интернета.
const CACHE = 'prime-spend-v16';
const ASSETS = ['./', './index.html', './manifest.webmanifest', './styles/tokens.css', './styles/app.css',
  './js/main.js', './js/util.js', './js/store.js', './js/stats.js', './js/odo.js', './js/home.js', './js/add.js', './js/settings.js',
  './fonts/plex-400-cyrillic.woff2', './fonts/plex-400-latin.woff2', './fonts/plex-500-cyrillic.woff2', './fonts/plex-500-latin.woff2',
  './fonts/plex-600-cyrillic.woff2', './fonts/plex-600-latin.woff2',
  './icons/icon-180.png', './icons/icon-192.png', './icons/icon-512.png'];

self.addEventListener('install', e => {
  e.waitUntil(caches.open(CACHE).then(c => c.addAll(ASSETS)).then(() => self.skipWaiting()));
});
self.addEventListener('activate', e => {
  e.waitUntil(caches.keys().then(keys => Promise.all(keys.filter(k => k !== CACHE).map(k => caches.delete(k)))).then(() => self.clients.claim()));
});
// Сначала сеть (обновления приходят сразу), офлайн — кэш.
self.addEventListener('fetch', e => {
  if (e.request.method !== 'GET') return;
  e.respondWith(
    fetch(e.request, { cache: 'no-cache' }).then(res => { const copy = res.clone(); caches.open(CACHE).then(c => c.put(e.request, copy)); return res; })
      .catch(() => caches.match(e.request).then(r => r || (e.request.mode === 'navigate' ? caches.match('./index.html') : Response.error())))
  );
});
