import { WifiOff } from 'lucide-react';
import { useOnlineStatus } from '@/hooks/use-online-status';

export function OfflineIndicator() {
  const online = useOnlineStatus();
  if (online) return null;
  return (
    <div dir="rtl" role="status" className="fixed inset-x-3 bottom-[calc(5rem+env(safe-area-inset-bottom))] z-40 mx-auto flex max-w-md items-start gap-3 rounded-2xl border border-accent-solid/30 bg-card p-3 text-card-foreground shadow-lg">
      <WifiOff className="mt-0.5 h-5 w-5 shrink-0 text-accent-solid" />
      <div className="min-w-0">
        <p className="text-sm font-bold">أنت تتصفح دون إنترنت</p>
        <p className="mt-1 text-xs leading-5 text-muted-foreground">المنتجات المحفوظة متاحة. الأسعار والمخزون يتحدثان عند عودة الاتصال؛ تأكيد الطلب والدفع يحتاجان إنترنت.</p>
      </div>
    </div>
  );
}
