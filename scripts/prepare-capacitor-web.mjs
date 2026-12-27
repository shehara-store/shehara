// Capacitor يشترط وجود dist/index.html. المتجر نفسه يُحمَّل من العنوان المنشور
// (server.url في capacitor.config.ts)، وهذه الصفحة تظهر فقط إذا تعذر الاتصال.
import { existsSync, mkdirSync, writeFileSync, copyFileSync } from "node:fs";

mkdirSync("dist", { recursive: true });

if (existsSync("public/logo.png")) copyFileSync("public/logo.png", "dist/logo.png");

writeFileSync(
  "dist/index.html",
  `<!doctype html>
<html lang="ar" dir="rtl">
  <head>
    <meta charset="utf-8" />
    <meta name="viewport" content="width=device-width, initial-scale=1, viewport-fit=cover" />
    <meta name="theme-color" content="#0E4D64" />
    <title>متجر شهارة ستور | تسوق بلا حدود .. بضمان مباشر</title>
    <style>
      body { margin: 0; min-height: 100vh; display: grid; place-items: center; background: #0E4D64; color: #fff; font-family: Cairo, Tahoma, sans-serif; text-align: center; }
      img { width: 220px; height: 220px; }
      p { margin: 8px 24px; line-height: 1.8; }
      button { margin-top: 16px; border: 0; border-radius: 14px; padding: 12px 28px; background: #E5A93B; color: #12262E; font: inherit; font-weight: 800; }
    </style>
  </head>
  <body>
    <main>
      <img src="logo.png" alt="شعار شهارة ستور" />
      <p>تعذر الاتصال بالمتجر. تحقق من الإنترنت ثم أعد المحاولة.</p>
      <button onclick="location.reload()">إعادة المحاولة</button>
    </main>
  </body>
</html>
`,
);

console.log("dist/index.html جاهز لـ Capacitor");
