-- Shehara Store: private suppliers + hierarchical categories
-- Safe additive migration. Keeps legacy vendors/vendor_id untouched.
BEGIN;

ALTER TABLE public.categories
  ADD COLUMN IF NOT EXISTS parent_id uuid NULL,
  ADD COLUMN IF NOT EXISTS is_active boolean NOT NULL DEFAULT true,
  ADD COLUMN IF NOT EXISTS description text NULL;

DO $$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'categories_parent_id_fkey') THEN
    ALTER TABLE public.categories ADD CONSTRAINT categories_parent_id_fkey
      FOREIGN KEY (parent_id) REFERENCES public.categories(id) ON DELETE RESTRICT;
  END IF;
END $$;
CREATE INDEX IF NOT EXISTS idx_categories_parent_active_sort
  ON public.categories(parent_id, is_active, sort_order);
CREATE UNIQUE INDEX IF NOT EXISTS idx_categories_slug_unique ON public.categories(slug);

CREATE TABLE IF NOT EXISTS public.suppliers (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  name text NOT NULL CHECK (length(trim(name)) BETWEEN 2 AND 120),
  contact_name text NULL,
  phone text NULL,
  city text NOT NULL DEFAULT 'صنعاء',
  address text NULL,
  supply_model text NOT NULL DEFAULT 'wholesale'
    CHECK (supply_model IN ('wholesale','profit_share')),
  notes text NULL,
  is_active boolean NOT NULL DEFAULT true,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX IF NOT EXISTS idx_suppliers_active_name ON public.suppliers(is_active, name);

ALTER TABLE public.products
  ADD COLUMN IF NOT EXISTS supplier_id uuid NULL,
  ADD COLUMN IF NOT EXISTS supply_model text NULL,
  ADD COLUMN IF NOT EXISTS supplier_cost numeric(12,2) NULL,
  ADD COLUMN IF NOT EXISTS profit_share_percentage numeric(5,2) NULL;
DO $$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'products_supplier_id_fkey') THEN
    ALTER TABLE public.products ADD CONSTRAINT products_supplier_id_fkey
      FOREIGN KEY (supplier_id) REFERENCES public.suppliers(id) ON DELETE SET NULL;
  END IF;
END $$;
DO $$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'products_supply_model_check') THEN
    ALTER TABLE public.products ADD CONSTRAINT products_supply_model_check
      CHECK (supply_model IS NULL OR supply_model IN ('wholesale','profit_share'));
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'products_supplier_cost_check') THEN
    ALTER TABLE public.products ADD CONSTRAINT products_supplier_cost_check
      CHECK (supplier_cost IS NULL OR supplier_cost >= 0);
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'products_profit_share_check') THEN
    ALTER TABLE public.products ADD CONSTRAINT products_profit_share_check
      CHECK (profit_share_percentage IS NULL OR (profit_share_percentage >= 0 AND profit_share_percentage <= 100));
  END IF;
END $$;
CREATE INDEX IF NOT EXISTS idx_products_supplier_id ON public.products(supplier_id);

ALTER TABLE public.suppliers ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS suppliers_admin_all ON public.suppliers;
CREATE POLICY suppliers_admin_all ON public.suppliers
  FOR ALL TO authenticated
  USING (public.is_admin()) WITH CHECK (public.is_admin());
REVOKE ALL ON public.suppliers FROM anon;
GRANT SELECT, INSERT, UPDATE, DELETE ON public.suppliers TO authenticated;

COMMIT;
