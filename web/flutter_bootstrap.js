{{flutter_js}}
{{flutter_build_config}}

// Flutter service worker: az app fájljait a böngészőbe menti (gyorsabb
// indulás, offline újratöltés), de deploy után gyakran a régi verziót
// tölti be. Ki van kapcsolva; visszakapcsolás: true, majd build + deploy.
// (A push értesítések firebase-messaging-sw.js workerét ez nem érinti.)
const useServiceWorker = false;

if (!useServiceWorker && 'serviceWorker' in navigator) {
  // A korábbi buildek által regisztrált Flutter worker és gyorsítótárai
  // eltávolítása, hogy mindig a legfrissebb verzió töltődjön be.
  navigator.serviceWorker.getRegistrations().then((registrations) => {
    for (const r of registrations) {
      const worker = r.active || r.waiting || r.installing;
      if (worker && worker.scriptURL.includes('flutter_service_worker.js')) {
        r.unregister();
      }
    }
  });
  if (window.caches) {
    caches.keys().then((keys) => keys
      .filter((k) => k.startsWith('flutter-'))
      .forEach((k) => caches.delete(k)));
  }
}

_flutter.loader.load(useServiceWorker
  ? { serviceWorkerSettings: { serviceWorkerVersion: {{flutter_service_worker_version}} } }
  : {});
