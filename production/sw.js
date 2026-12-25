// WP-06. Only the exact shell paths below belong to this worker.
const PREFIX='timetracker-production-',CACHE=PREFIX+'1.10.0-1';
const FILES=['./','./index.html','./manifest.webmanifest','./icons/icon-180.png','./icons/icon-192.png','./icons/icon-512.png'];
self.addEventListener('install', event => { event.waitUntil(caches.open(CACHE).then(cache=>cache.addAll(FILES)).then(()=>self.skipWaiting())); });
self.addEventListener('activate', event => { event.waitUntil(caches.keys().then(keys=>Promise.all(keys.filter(k=>k.startsWith(PREFIX)&&k!==CACHE).map(k=>caches.delete(k)))).then(()=>self.clients.claim())); });
self.addEventListener('fetch', event => {
  if(event.request.method!=='GET'||new URL(event.request.url).origin!==self.location.origin)return;
  const path=new URL(event.request.url).pathname,base=new URL(self.registration.scope).pathname;
  if(!FILES.some(f=>new URL(f,self.registration.scope).pathname===path)||!path.startsWith(base))return;
  const match=request=>caches.open(CACHE).then(cache=>cache.match(request));
  if (event.request.mode === 'navigate') {
    event.respondWith(fetch(event.request).then(response => {
      if (response.ok) { const copy=response.clone(); event.waitUntil(caches.open(CACHE).then(cache=>cache.put(event.request,copy))); }
      return response;
    }).catch(()=>match(event.request).then(cached=>cached||match('./index.html'))));
    return;
  }
  event.respondWith(match(event.request).then(cached=>cached||fetch(event.request)));
});
