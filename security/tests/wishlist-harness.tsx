// Browser-only test harness. SDK/auth imports are replaced by local fakes in the test bundler.
import { createRoot } from 'react-dom/client';
import { WishlistProvider, useWishlist } from '../../src/lib/wishlist-context';
import { TestAuth } from '@/lib/auth-context';
function Snapshot() {
  const { wishlistIds, loading } = useWishlist();
  return <output aria-label="wishlist test snapshot">{loading ? 'loading' : wishlistIds.join(',') || 'empty'}</output>;
}
createRoot(document.getElementById('root')!).render(<TestAuth><WishlistProvider><Snapshot /></WishlistProvider></TestAuth>);
