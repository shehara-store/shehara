import { offlineGetMetadata, offlineSetMetadata } from './offline-db';

/** Public catalog snapshots only; never use for profiles, carts, orders or wallets. */
export async function publicOfflineSnapshot<T>(key: string, load: () => Promise<T>): Promise<T> {
  const cacheKey = `public-catalog:${key}`;
  const cached = async () => offlineGetMetadata<T>(cacheKey).catch(() => null);
  if (typeof navigator !== 'undefined' && !navigator.onLine) {
    const value = await cached();
    if (value !== null) return value;
  }
  try {
    const value = await load();
    void offlineSetMetadata(cacheKey, value).catch(() => {});
    return value;
  } catch (error) {
    const value = await cached();
    if (value !== null) return value;
    throw error;
  }
}
