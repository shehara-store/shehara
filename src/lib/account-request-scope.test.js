import { test, expect } from 'bun:test';
import { AccountRequestScope, wishlistStorageKey, GUEST_WISHLIST_KEY, normalizeWishlist } from './account-request-scope';
test('guest, A and B use separate wishlist snapshots; mixed legacy key is never reused', () => {
  const keys = [wishlistStorageKey(null), wishlistStorageKey('A'), wishlistStorageKey('B')];
  expect(new Set(keys).size).toBe(3);
  expect(keys[0]).toBe(GUEST_WISHLIST_KEY);
  expect(keys).not.toContain('shehara_wishlist_v1');
});
test('late wishlist A response cannot commit after B signs in', async () => {
  const scope = new AccountRequestScope(); scope.setOwner('A');
  let release; const pending = new Promise(resolve => { release = resolve; });
  const lease = scope.begin('A'); let rendered = ['B-choice'];
  const result = pending.then(ids => { if (scope.current(lease)) rendered = ids; });
  scope.setOwner('B'); release(['A-choice']); await result;
  expect(rendered).toEqual(['B-choice']);
});
test('A→B→A never resurrects the first A response (cart and wishlist)', () => {
  const scope = new AccountRequestScope(); scope.setOwner('A'); const old = scope.begin('A');
  scope.setOwner('B'); scope.setOwner('A');
  expect(scope.owns(old)).toBe(false);
});
test('a newer refresh wins over an older refresh within the same account', () => {
  const scope = new AccountRequestScope(); scope.setOwner('A'); const old = scope.begin('A'); const next = scope.begin('A');
  expect(scope.current(old)).toBe(false); expect(scope.current(next)).toBe(true);
});
test('malformed wishlist records cannot enter a snapshot', () => {
  expect(normalizeWishlist(['x', 'x', null, 3, '', 'y'])).toEqual(['x','y']);
});

test('obsolete A refresh cannot invalidate B in-flight refresh', () => {
  const scope = new AccountRequestScope(); scope.setOwner('B'); const current = scope.begin('B');
  expect(scope.current(scope.begin('A'))).toBe(false);
  expect(scope.current(current)).toBe(true);
});
