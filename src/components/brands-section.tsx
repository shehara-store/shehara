import { useQuery } from "@tanstack/react-query";
import { Link } from "@tanstack/react-router";
import { ArrowLeft, ChevronLeft } from "lucide-react";
import { supabase } from "@/integrations/supabase/client";
import { publicOfflineSnapshot } from "@/lib/public-offline-cache";

type Brand = { id: string; name: string; slug: string | null; logo_url: string | null };

export function BrandsSection() {
  const { data: brands = [], isLoading } = useQuery({
    queryKey: ["brands"],
    queryFn: () => publicOfflineSnapshot("brands", async (): Promise<Brand[]> => {
      const { data, error } = await supabase.from("brands").select("id,name,slug,logo_url").eq("is_active", true).order("sort_order").order("id").limit(60);
      if (error) throw error;
      return data ?? [];
    }),
    staleTime: 10 * 60_000,
  });
  if (!isLoading && !brands.length) return null;
  return (
    <section dir="rtl" aria-labelledby="brands-section-title" className="py-5">
      <div className="mb-4 grid grid-cols-[minmax(0,1fr)_auto] items-center gap-3 px-4 sm:px-5">
        <div className="min-w-0">
          <p className="mb-1 text-xs font-bold text-accent-solid">علاماتك المفضلة، في مكان واحد</p>
          <h2 id="brands-section-title" className="text-lg font-black text-foreground">تصفح حسب الماركة</h2>
        </div>
        <Link to="/products" className="inline-flex min-h-11 items-center gap-1 text-xs font-bold text-primary">كل المنتجات <ArrowLeft className="h-4 w-4" /></Link>
      </div>
      <div aria-label="ماركات المتجر" className="flex snap-x snap-mandatory gap-3 overflow-x-auto overscroll-x-contain px-4 pb-2 [scrollbar-width:none] sm:px-5">
        {isLoading ? Array.from({ length: 4 }, (_, index) => <div key={index} className="h-32 w-32 shrink-0 animate-pulse rounded-2xl bg-muted" />) : brands.map(brand => (
          <Link key={brand.id} to="/products" search={brand.slug ? { brand: brand.slug } : {}} aria-label={`تصفح منتجات ماركة ${brand.name}`} className="group w-32 shrink-0 snap-start rounded-2xl border border-border bg-background p-3 transition-colors hover:border-accent-solid focus-visible:outline-2 focus-visible:outline-ring sm:w-40">
            <div className="relative grid h-16 place-items-center rounded-xl bg-muted/50">
              <span className="px-1 text-center text-sm font-bold text-foreground">{brand.name}</span>
              {brand.logo_url ? <img src={brand.logo_url} alt={brand.name} loading="lazy" decoding="async" width={120} height={64} className="absolute inset-0 h-full w-full rounded-xl bg-background object-contain p-2" onError={event => { event.currentTarget.hidden = true; }} /> : null}
            </div>
            <div className="mt-3 flex items-center justify-between gap-1"><h3 className="truncate text-sm font-bold text-foreground">{brand.name}</h3><ChevronLeft className="h-4 w-4 shrink-0 text-primary" /></div>
          </Link>
        ))}
      </div>
    </section>
  );
}
export default BrandsSection;
