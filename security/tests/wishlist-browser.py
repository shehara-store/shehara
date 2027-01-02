# Actual WishlistProvider with fully fake auth and SDK, no Cloud writes or accounts.
import asyncio
from pathlib import Path
from playwright.async_api import async_playwright,expect
async def main():
 async with async_playwright() as p:
  browser=await p.chromium.launch(headless=True)
  page=await browser.new_page(viewport={'width':1280,'height':1800})
  errors=[];page.on('pageerror',lambda e:errors.append(str(e)))
  await page.route('http://localhost:8080/__phase1_test',lambda route:route.fulfill(content_type='text/html',body='<div id="root"></div><script type="module" src="/__phase1_test.js"></script>'))
  await page.route('http://localhost:8080/__phase1_test.js',lambda route:route.fulfill(content_type='application/javascript',body=Path('/tmp/shehara-wishlist-test/wishlist-harness.js').read_text()))
  try:
   await page.goto('http://localhost:8080/__phase1_test',wait_until='domcontentloaded')
   snapshot=page.get_by_label('wishlist test snapshot',exact=True)
   await expect(snapshot).to_have_text('loading')
   await page.wait_for_function("window.pendingWishlist?.some(r=>r.id==='A')")
   await page.evaluate("window.switchTestOwner('B')")
   await page.wait_for_function("window.pendingWishlist?.some(r=>r.id==='B')")
   await page.evaluate("window.releaseWishlist('B','B-choice')")
   await expect(snapshot).to_have_text('B-choice')
   await page.evaluate("window.releaseWishlist('A','A-choice')")
   await expect(snapshot).to_have_text('B-choice')
   print('PASS: actual WishlistProvider ignores late A response after B completes')
   await page.evaluate("window.switchTestOwner(null)")
   await expect(snapshot).to_have_text('empty')
   print('PASS: signing out never exposes B wishlist as guest')
   if errors: raise AssertionError(errors)
  except Exception:
   print(await page.locator('body').aria_snapshot());raise
  finally: await browser.close()
asyncio.run(main())
