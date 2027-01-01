// @lovable.dev/vite-tanstack-config already includes the following — do NOT add them manually
// or the app will break with duplicate plugins:
//   - TanStack devtools (dev-only, first), tanstackStart, viteReact, tailwindcss, tsConfigPaths,
//     nitro (build-only using cloudflare as a default target), VITE_* env injection, @ path alias,
//     React/TanStack dedupe, error logger plugins, and sandbox detection (port/host/strictPort).
// You can pass additional config via defineConfig({ vite: { ... }, etc... }) if needed.
import { VitePWA } from "vite-plugin-pwa";
import { defineConfig } from "@lovable.dev/vite-tanstack-config";

export default defineConfig({
  plugins: [VitePWA({
    strategies: "generateSW",
    outDir: "dist/client",
    filename: "sw.js",
    injectRegister: null,
    registerType: "autoUpdate",
    manifest: false,
    devOptions: { enabled: false },
    includeAssets: ["offline.html", "icon-192.png", "icon-512.png", "logo.png", "custom-font.ttf"],
    workbox: {
      navigateFallback: null,
      cleanupOutdatedCaches: true,
      importScripts: ["/store-push.js"],
      globPatterns: ["**/*.{js,css,woff,woff2}"],
      maximumFileSizeToCacheInBytes: 5 * 1024 * 1024,
      runtimeCaching: [
        {
          urlPattern: ({ request, url }) => request.mode === "navigate" && url.origin === self.location.origin && /^(?:\/$|\/products\/?$|\/offers\/?$|\/product\/[^/]+\/?$|\/category\/[^/]+\/?$)/.test(url.pathname),
          handler: "NetworkFirst",
          options: { networkTimeoutSeconds: 4, cacheableResponse: { statuses: [200] }, precacheFallback: { fallbackURL: "/offline.html" } },
        },
        {
          urlPattern: ({ url }) => url.origin === self.location.origin && /^\/assets\/.+-[A-Za-z0-9_-]{6,}\.(?:js|css|woff2?)$/.test(url.pathname),
          handler: "CacheFirst",
          options: { cacheName: "shehara-static", expiration: { maxEntries: 150, maxAgeSeconds: 30 * 86400 } },
        },
        {
          urlPattern: ({ request, url }) => request.destination === "image" && ((url.origin === self.location.origin && (/^\/assets\//.test(url.pathname) || /^\/(?:logo[^/]*|icon[^/]*|favicon|app-background|splash-background)\.(?:png|jpg|webp|svg)$/.test(url.pathname))) || (url.protocol === "https:" && url.pathname.startsWith("/storage/v1/object/public/"))),
          handler: "CacheFirst",
          options: { cacheName: "shehara-images", cacheableResponse: { statuses: [0, 200] }, expiration: { maxEntries: 180, maxAgeSeconds: 14 * 86400 }, matchOptions: { ignoreVary: true } },
        },
      ],
    },
  })],
  tanstackStart: {
    // Redirect TanStack Start's bundled server entry to src/server.ts (our SSR error wrapper).
    // nitro/vite builds from this
    server: { entry: "server" },
  },
});
