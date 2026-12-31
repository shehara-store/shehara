import { isOfflinePreviewHost, isPublicStorePath } from './offline-policy';

/** Sole app-shell registrar. Never install an offline worker in editor previews. */
export async function registerStoreOffline(): Promise<ServiceWorkerRegistration | null> {
  if (!('serviceWorker' in navigator)) return null;
  const refused = !import.meta.env.PROD || window.self !== window.top ||
    isOfflinePreviewHost(window.location.hostname) || new URLSearchParams(window.location.search).get('sw') === 'off';
  if (refused) {
    const registrations = await navigator.serviceWorker.getRegistrations();
    await Promise.all(registrations.filter(registration =>
      [registration.active, registration.waiting, registration.installing].some(worker => worker && new URL(worker.scriptURL).pathname === '/sw.js')
    ).map(registration => registration.unregister()));
    return null;
  }
  // Retire only this app's legacy caches (some contained private HTML).
  if ('caches' in window) {
    const names = await caches.keys();
    await Promise.all(names.filter(name => /^shehara-v\d+$/.test(name)).map(name => caches.delete(name)));
  }
  const registration = await navigator.serviceWorker.register('/sw.js', { scope: '/' });
  // Start's SSR build has no index.html. Seed only a public current document.
  if (isPublicStorePath(location.pathname)) {
    try {
      const cache = await caches.open(`workbox-runtime-${registration.scope}`);
      if (!(await cache.match(location.href))) {
        const response = await fetch(location.href, { credentials: 'omit' });
        if (response.ok) await cache.put(location.href, response);
      }
    } catch { /* Offline/storage refusal must not interrupt shopping. */ }
  }
  return registration;
}
