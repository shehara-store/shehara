import { createContext, useCallback, useContext, useEffect, useMemo, useRef, useState, type ReactNode } from "react";
import { supabase } from "@/integrations/supabase/client";
import { useAuth } from "@/lib/auth-context";
import { AccountRequestScope, GUEST_WISHLIST_KEY, normalizeWishlist, wishlistStorageKey } from "./account-request-scope";

type WishlistContextValue = {
  wishlistIds: string[];
  loading: boolean;
  toggleWishlist: (productId: string) => Promise<void>;
  isInWishlist: (productId: string) => boolean;
  refreshWishlist: () => Promise<void>;
};
const WishlistContext = createContext<WishlistContextValue | null>(null);
function readLocal(key: string): string[] {
  if (typeof window === 'undefined') return [];
  try { return normalizeWishlist(JSON.parse(window.localStorage.getItem(key) ?? '[]')); }
  catch { return []; }
}
function writeLocal(key: string, ids: string[]): void {
  if (typeof window === 'undefined') return;
  try { window.localStorage.setItem(key, JSON.stringify(ids)); }
  catch { /* Storage refusal must not break shopping. */ }
}
export function WishlistProvider({ children }: { children: ReactNode }) {
  const { user } = useAuth();
  const userId = user?.id ?? null;
  const owner = wishlistStorageKey(userId);
  const scope = useRef(new AccountRequestScope()).current;
  scope.setOwner(owner);
  const [state, setState] = useState<{ owner: string; ids: string[]; loading: boolean }>({ owner: '', ids: [], loading: false });
  // Never render another account's snapshot while effects are still pending.
  const wishlistIds = state.owner === owner ? state.ids : [];
  const idsRef = useRef(wishlistIds);
  idsRef.current = wishlistIds;
  const refreshWishlist = useCallback(async () => {
    const lease = scope.begin(owner);
    if (!scope.owns(lease)) return;
    setState(previous => ({ owner, ids: previous.owner === owner ? previous.ids : [], loading: true }));
    try {
      let ids = readLocal(owner);
      if (userId && navigator.onLine) {
        const { data, error } = await supabase.from('wishlists').select('product_id').eq('user_id', userId);
        if (error) throw error;
        ids = normalizeWishlist(data?.map(item => item.product_id));
      }
      if (!scope.current(lease)) return;
      writeLocal(owner, ids);
      setState({ owner, ids, loading: false });
    } catch {
      if (scope.current(lease)) setState({ owner, ids: readLocal(owner), loading: false });
    }
  }, [userId, owner, scope]);
  useEffect(() => {
    const lease = scope.capture(owner);
    let cancelled = false;
    const valid = () => !cancelled && scope.owns(lease);
    async function syncGuest() {
      try {
        if (userId && navigator.onLine) {
          // The legacy mixed key is deliberately never imported into any account.
          const guest = readLocal(GUEST_WISHLIST_KEY);
          if (guest.length) {
            const { data: auth, error: authError } = await supabase.auth.getUser();
            if (!valid()) return;
            if (authError || auth.user?.id !== userId) throw new Error('تغيّر الحساب؛ أعد المحاولة.');
            const { data, error } = await supabase.from('wishlists').select('product_id').eq('user_id', userId);
            if (!valid()) return;
            if (error) throw error;
            const existing = new Set(data?.map(item => item.product_id));
            const missing = guest.filter(id => !existing.has(id));
            if (missing.length) {
              const { error: insertError } = await supabase.from('wishlists').upsert(
                missing.map(product_id => ({ user_id: userId, product_id })),
                { onConflict: 'user_id,product_id', ignoreDuplicates: true },
              );
              if (!valid()) return;
              if (insertError) throw insertError;
            }
            writeLocal(GUEST_WISHLIST_KEY, readLocal(GUEST_WISHLIST_KEY).filter(id => !guest.includes(id)));
          }
        }
      } catch { /* Keep genuine guest choices for a later retry. */ }
      if (valid()) await refreshWishlist();
    }
    void syncGuest();
    return () => { cancelled = true; };
  }, [userId, owner, scope, refreshWishlist]);
  const toggleWishlist = useCallback(async (productId: string) => {
    const lease = scope.capture(owner);
    if (!scope.owns(lease)) return;
    const previous = idsRef.current;
    const exists = previous.includes(productId);
    const updated = exists ? previous.filter(id => id !== productId) : [...previous, productId];
    idsRef.current = updated;
    setState({ owner, ids: updated, loading: false });
    writeLocal(owner, updated);
    if (userId && navigator.onLine) {
      try {
        const { data: auth, error: authError } = await supabase.auth.getUser();
        if (!scope.owns(lease)) return;
        if (authError || auth.user?.id !== userId) throw new Error('تغيّر الحساب؛ أعد المحاولة.');
        const result = exists
          ? await supabase.from('wishlists').delete().eq('user_id', userId).eq('product_id', productId)
          : await supabase.from('wishlists').upsert({ user_id: userId, product_id: productId }, { onConflict: 'user_id,product_id', ignoreDuplicates: true });
        if (!scope.owns(lease)) return;
        if (result.error) throw result.error;
      } catch (error) {
        if (scope.owns(lease)) { await refreshWishlist(); throw error; }
      }
    }
  }, [userId, owner, scope, refreshWishlist]);
  const value = useMemo(() => ({ wishlistIds, loading: state.owner !== owner || state.loading,
    toggleWishlist, isInWishlist: (id: string) => wishlistIds.includes(id), refreshWishlist,
  }), [wishlistIds, state.owner, state.loading, owner, toggleWishlist, refreshWishlist]);
  return <WishlistContext.Provider value={value}>{children}</WishlistContext.Provider>;
}
export function useWishlist(): WishlistContextValue {
  const value = useContext(WishlistContext);
  if (!value) throw new Error('useWishlist must be used inside WishlistProvider');
  return value;
}
