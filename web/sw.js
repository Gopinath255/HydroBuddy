const CACHE_NAME = 'aquavibe-v1';

self.addEventListener('install', (e) => {
  self.skipWaiting();
});

self.addEventListener('activate', (e) => {
  e.waitUntil(clients.claim());
});

self.addEventListener('notificationclick', (event) => {
  event.notification.close();
  event.waitUntil(
    clients.matchAll({ type: 'window', includeUncontrolled: true }).then((clientList) => {
      for (const client of clientList) {
        if ('focus' in client) return client.focus();
      }
      if (clients.openWindow) return clients.openWindow('./index.html');
    })
  );
});

self.addEventListener('message', (event) => {
  if (event.data && event.data.type === 'TRIGGER_NOTIFICATION') {
    const { title, body, vibrationPattern } = event.data;
    self.registration.showNotification(title || '💧 Drink Water Reminder', {
      body: body || 'Time to hydrate! Drink a glass of water now.',
      icon: 'icon-192.png',
      badge: 'icon-192.png',
      vibrate: vibrationPattern || [250, 200, 250],
      tag: 'water-reminder',
      renotify: true,
      requireInteraction: true
    });
  }
});
