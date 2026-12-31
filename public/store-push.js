/*
 * ============================================================
 * WEB PUSH
 * ============================================================
 */

self.addEventListener(
  "push",
  (event) => {
    let data = {};

    try {
      if (event.data) {
        data =
          event.data.json();
      }
    } catch {
      try {
        const text =
          event.data
            ? event.data.text()
            : "";

        if (text) {
          data =
            JSON.parse(text);
        }
      } catch {
        data = {};
      }
    }

    const title =
      data.title ||
      "إشعار من شهارة 🔔";

    const body =
      data.body ||
      "لديك إشعار جديد من شهارة.";

    const linkUrl =
      data.link_url ||
      "/";

    const notificationId =
      data.notification_id ||
      `shehara-${Date.now()}-${Math.random()
        .toString(36)
        .slice(2)}`;

    /*
     * مهم جداً:
     *
     * silent: false
     *
     * يعني أن الإشعار غير صامت،
     * ويترك للمتصفح/Android تشغيل
     * صوت قناة الإشعارات الخاصة به.
     *
     * Web Push لا يسمح بتحديد ملف MP3
     * مخصص من Service Worker.
     */

    const options = {
      body,

      icon:
        "/icon-192.png",

      badge:
        "/icon-192.png",

      dir:
        "rtl",

      lang:
        "ar",

      tag:
        `shehara-${notificationId}`,

      renotify:
        true,

      requireInteraction:
        true,

      silent:
        false,

      vibrate: [
        300,
        150,
        300,
        150,
        700,
      ],

      timestamp:
        Date.now(),

      data: {
        url:
          linkUrl,

        notification_id:
          notificationId,

        kind:
          data.kind ||
          "notification",
      },
    };

    event.waitUntil(
      self.registration.showNotification(
        title,
        options,
      ),
    );
  },
);

/*
 * ============================================================
 * فتح الإشعار
 * ============================================================
 */

self.addEventListener(
  "notificationclick",
  (event) => {
    event.notification.close();

    const targetUrl =
      event.notification?.data
        ?.url ||
      "/";

    event.waitUntil(
      self.clients
        .matchAll({
          type: "window",
          includeUncontrolled: true,
        })
        .then((clients) => {
          const target =
            new URL(
              targetUrl,
              self.location.origin,
            );

          for (
            const client of clients
          ) {
            try {
              const clientUrl =
                new URL(
                  client.url,
                );

              if (
                clientUrl.origin ===
                  target.origin &&
                "focus" in client
              ) {
                return client
                  .navigate(
                    target.href,
                  )
                  .then(() =>
                    client.focus(),
                  );
              }
            } catch {
              // تجاهل العميل غير الصالح.
            }
          }

          if (
            self.clients
              .openWindow
          ) {
            return self.clients.openWindow(
              target.href,
            );
          }

          return undefined;
        }),
    );
  },
);
