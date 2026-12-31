// Android is a remote SSR storefront shell, not a bundled offline commerce engine.
import { mkdirSync, readFileSync, writeFileSync, copyFileSync, existsSync } from 'node:fs';
const target = new URL(process.env['CAP_SERVER_URL'] ?? 'https://shehara.lovable.app');
if (target.protocol !== 'https:') throw new Error('CAP_SERVER_URL must use HTTPS');
mkdirSync('dist', { recursive: true });
if (existsSync('public/icon-192.png')) copyFileSync('public/icon-192.png', 'dist/icon-192.png');
let page = readFileSync('public/offline.html', 'utf8')
  .replace('src="/icon-192.png"', 'src="icon-192.png"')
  .replace('<a href="/">العودة للرئيسية المحفوظة</a>', '')
  .replace('هذه الصفحة غير محفوظة على جهازك بعد. اتصل بالإنترنت لفتحها، أو ارجع إلى المنتجات التي تصفحتها سابقًا.', 'التطبيق يعرض متجر شهارة ستور المنشور. إذا لم تفتحه من قبل بالإنترنت، اتصل الآن لتحميله؛ التصفح دون اتصال يعتمد على ما حُفظ بعد أول فتح.')
  .replace("await fetch('/favicon.png?connection='+Date.now(),{method:'HEAD',cache:'no-store',signal:AbortSignal.timeout(6000)});location.reload();", `await fetch(${JSON.stringify(new URL('/favicon.png', target).href)}+'?connection='+Date.now(),{mode:'no-cors',cache:'no-store',signal:AbortSignal.timeout(6000)});location.replace(${JSON.stringify(target.href)});`);
writeFileSync('dist/index.html', page);
writeFileSync('dist/offline.html', page);
console.log('صفحة الاستعداد وعدم الاتصال جاهزة لأندرويد.');
