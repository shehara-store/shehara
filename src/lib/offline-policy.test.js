import { describe, test, expect } from 'bun:test';
import { isPublicStorePath, isOfflinePreviewHost } from './offline-policy';
describe('offline storefront safety', () => {
  test('public shopping documents are eligible', () => {
    for (const path of ['/', '/products', '/offers', '/product/abc', '/category/clothes']) expect(isPublicStorePath(path)).toBe(true);
  });
  test('account, payments, admin and OAuth are never cached as documents', () => {
    for (const path of ['/account', '/cart', '/checkout', '/wallet', '/orders', '/admin', '/courier', '/auth', '/~oauth', '/api/private']) expect(isPublicStorePath(path)).toBe(false);
  });
  test('published store eligible but all preview variants excluded', () => {
    expect(isOfflinePreviewHost('shehara.lovable.app')).toBe(false);
    expect(isOfflinePreviewHost('www.shehara.store')).toBe(false);
    for (const host of ['id-preview--abc.lovable.app', 'preview-v2--abc.lovable.app', 'project--abc-dev.lovable.app', 'x.lovableproject.com', 'beta.lovable.dev']) expect(isOfflinePreviewHost(host)).toBe(true);
  });
});
