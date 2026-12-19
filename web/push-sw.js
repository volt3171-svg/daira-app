/* دايرة: سيرفس ووركر الإشعارات. بيستقبل الدفع من السيرفر وبيعرض الإشعار. */
self.addEventListener('install', (e) => self.skipWaiting());
self.addEventListener('activate', (e) => e.waitUntil(self.clients.claim()));

self.addEventListener('push', (event) => {
  let d = {};
  try {
    d = event.data ? event.data.json() : {};
  } catch (err) {
    d = { title: 'دايرة صحابك', body: event.data ? event.data.text() : '' };
  }
  const data = d.data || {};
  const title = d.title || 'دايرة صحابك';
  const opts = {
    body: d.body || '',
    lang: 'ar',
    dir: 'rtl',
    icon: 'icons/Icon-192.png',
    badge: 'icons/Icon-192.png',
    tag: data.ref ? String(data.ref) : undefined,
    renotify: false,
    data: data,
  };
  event.waitUntil(self.registration.showNotification(title, opts));
});

self.addEventListener('notificationclick', (event) => {
  event.notification.close();
  const data = event.notification.data || {};
  event.waitUntil(
    (async () => {
      const list = await self.clients.matchAll({ type: 'window', includeUncontrolled: true });
      for (const c of list) {
        try {
          c.postMessage({ daira: 'push-open', data: data });
        } catch (err) {}
        if ('focus' in c) return c.focus();
      }
      if (self.clients.openWindow) return self.clients.openWindow('./');
    })(),
  );
});
