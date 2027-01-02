-- Read-only verification after applying 20270102000100_private_suppliers_and_category_tree.sql
DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM information_schema.columns WHERE table_schema='public' AND table_name='categories' AND column_name='parent_id') THEN RAISE EXCEPTION 'categories.parent_id missing'; END IF;
  IF NOT EXISTS (SELECT 1 FROM information_schema.columns WHERE table_schema='public' AND table_name='categories' AND column_name='is_active') THEN RAISE EXCEPTION 'categories.is_active missing'; END IF;
  IF to_regclass('public.suppliers') IS NULL THEN RAISE EXCEPTION 'public.suppliers missing'; END IF;
  IF NOT EXISTS (SELECT 1 FROM information_schema.columns WHERE table_schema='public' AND table_name='products' AND column_name='supplier_id') THEN RAISE EXCEPTION 'products.supplier_id missing'; END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname='public' AND tablename='suppliers' AND policyname='suppliers_admin_all') THEN RAISE EXCEPTION 'supplier admin RLS policy missing'; END IF;
  IF EXISTS (SELECT 1 FROM public.products p LEFT JOIN public.suppliers s ON s.id=p.supplier_id WHERE p.supplier_id IS NOT NULL AND s.id IS NULL) THEN RAISE EXCEPTION 'orphan supplier reference'; END IF;
END $$;
SELECT 'Shehara supplier/category migration checks passed' AS result;
