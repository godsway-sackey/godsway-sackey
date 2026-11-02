// HealthOS EMR release service worker. Clinical records remain in the
// application's approved local store; this worker caches only public app code.
// A versioned PWA must never reuse the cache from another EMR release.
// Keep cache names scoped to this service worker's own /pwa/emr/<version>/ path.
const CACHE_PREFIX = 'healthos-emr-shell-';
const CACHE_NAME = CACHE_PREFIX +
    encodeURIComponent(new URL(self.registration.scope).pathname);
const STATIC_ASSETS = [
  './',
  './index.html',
  './manifest.json',
  './favicon.png',
];

self.addEventListener('install', (event) => {
  event.waitUntil(
    caches.open(CACHE_NAME)
      .then((cache) => cache.addAll(STATIC_ASSETS).catch(() => {}))
      .then(() => self.skipWaiting())
  );
});

self.addEventListener('activate', (event) => {
  event.waitUntil(
    caches.keys()
      .then((keys) => Promise.all(
        // Retire only the obsolete global v2.0.29 cache; keep other
        // version-scoped caches for installed offline facilities.
        keys.filter((key) => key === 'healthos-emr-shell-v2.0.29')
            .map((key) => caches.delete(key))
      ))
      .then(() => self.clients.claim())
  );
});

self.addEventListener('message', (event) => {
  if (event.data && event.data.action === 'skipWaiting') {
    self.skipWaiting();
  }
});

self.addEventListener('fetch', (event) => {
  const request = event.request;
  if (request.method !== 'GET') return;
  const url = new URL(request.url);

  // Never cache Cloudflare APIs, OIDC redirects, service worker scripts, or cross-origin content.
  if (url.origin !== self.location.origin ||
      url.pathname.includes('/v1/') ||
      url.pathname.includes('/oidc/') ||
      url.pathname.endsWith('/sw.js') ||
      url.pathname.endsWith('/flutter_service_worker.js')) return;

  const isAppBundleOrHtml =
    request.mode === 'navigate' ||
    url.pathname.endsWith('.js') ||
    url.pathname.endsWith('.json') ||
    url.pathname.endsWith('.html');

  // Network-first with offline cache fallback for HTML, JS bundles, and JSON manifests
  // so online reloads always run the latest deployed code immediately.
  if (isAppBundleOrHtml) {
    event.respondWith(
      fetch(request)
        .then((response) => {
          if (response && response.status === 200) {
            const copy = response.clone();
            caches.open(CACHE_NAME).then((cache) => cache.put(request, copy));
          }
          return response;
        })
        .catch(() =>
          caches.match(request).then((cached) =>
            cached || (request.mode === 'navigate' ? caches.match('./index.html') : Response.error())
          )
        )
    );
    return;
  }

  // Cache-first with background refresh for static fonts/images/icons.
  event.respondWith(
    caches.match(request).then((cachedResponse) => {
      if (cachedResponse) {
        fetch(request)
          .then((networkResponse) => {
            if (networkResponse && networkResponse.status === 200) {
              caches.open(CACHE_NAME).then((cache) => cache.put(request, networkResponse));
            }
          })
          .catch(() => {});
        return cachedResponse;
      }
      return fetch(request).then((networkResponse) => {
        if (networkResponse && networkResponse.status === 200) {
          const copy = networkResponse.clone();
          caches.open(CACHE_NAME).then((cache) => cache.put(request, copy));
        }
        return networkResponse;
      });
    })
  );
});
