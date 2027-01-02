/** Reject both out-of-order requests and results from a previous account, including A→B→A. */
export type AccountLease = { owner: string; generation: number; request: number };
export class AccountRequestScope {
  private owner = '';
  private generation = 0;
  private request = 0;
  setOwner(owner: string): void {
    if (owner !== this.owner) { this.owner = owner; this.generation += 1; this.request = 0; }
  }
  capture(owner: string): AccountLease {
    return { owner, generation: this.generation, request: this.request };
  }
  begin(owner: string): AccountLease {
    if (owner === this.owner) this.request += 1;
    return this.capture(owner);
  }
  owns(lease: AccountLease): boolean {
    return lease.owner === this.owner && lease.generation === this.generation;
  }
  current(lease: AccountLease): boolean {
    return this.owns(lease) && lease.request === this.request;
  }
}
export const GUEST_WISHLIST_KEY = 'shehara_wishlist_guest_v2';
export function wishlistStorageKey(userId: string | null): string {
  return userId ? `shehara_wishlist_user_v2_${userId}` : GUEST_WISHLIST_KEY;
}
export function normalizeWishlist(value: unknown): string[] {
  return Array.isArray(value) ? [...new Set(value.filter((id): id is string => typeof id === 'string' && id.length > 0))] : [];
}
