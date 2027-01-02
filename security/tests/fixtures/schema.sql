-- Synthetic local-only database. Never run this file on Lovable Cloud.
CREATE ROLE supabase_auth_admin LOGIN BYPASSRLS;
CREATE ROLE anon NOLOGIN;
CREATE ROLE authenticated NOLOGIN;
CREATE ROLE service_role NOLOGIN BYPASSRLS;
CREATE SCHEMA auth;
CREATE FUNCTION auth.uid() RETURNS uuid LANGUAGE sql STABLE AS $$
 SELECT nullif(current_setting('request.jwt.claim.sub', true), '')::uuid $$;
CREATE FUNCTION auth.role() RETURNS text LANGUAGE sql STABLE AS $$
 SELECT nullif(current_setting('request.jwt.claim.role', true), '') $$;
GRANT USAGE ON SCHEMA public,auth TO anon,authenticated,service_role;
GRANT EXECUTE ON ALL FUNCTIONS IN SCHEMA auth TO anon,authenticated,service_role;
CREATE TABLE public.profiles(id uuid PRIMARY KEY,full_name text NOT NULL DEFAULT '',
 wallet_balance numeric NOT NULL DEFAULT 0,is_disabled boolean NOT NULL DEFAULT false,
 created_at timestamptz NOT NULL DEFAULT now(),updated_at timestamptz NOT NULL DEFAULT now());
CREATE TABLE public.user_roles(user_id uuid,role text);
CREATE FUNCTION public.has_role(uid uuid,r text) RETURNS boolean LANGUAGE sql STABLE SECURITY DEFINER
SET search_path=public AS $$ SELECT EXISTS(SELECT 1 FROM user_roles WHERE user_id=uid AND role=r) $$;
CREATE FUNCTION public.is_admin() RETURNS boolean LANGUAGE sql STABLE SECURITY DEFINER
SET search_path=public AS $$ SELECT public.has_role(auth.uid(),'admin') $$;
CREATE TABLE public.wallets(id uuid PRIMARY KEY DEFAULT gen_random_uuid(),user_id uuid NOT NULL,
 currency text NOT NULL,balance numeric NOT NULL DEFAULT 0,updated_at timestamptz DEFAULT now(),UNIQUE(user_id,currency));
CREATE TABLE public.orders(id uuid PRIMARY KEY,user_id uuid NOT NULL,total numeric NOT NULL DEFAULT 100,
 currency text NOT NULL DEFAULT 'YER',status text NOT NULL DEFAULT 'pending',payment_status text NOT NULL DEFAULT 'unpaid',
 invoice_number text,updated_at timestamptz DEFAULT now());
CREATE TABLE public.order_items(id uuid PRIMARY KEY DEFAULT gen_random_uuid(),order_id uuid,quantity integer DEFAULT 1);
CREATE TABLE public.invoice_settings(id boolean PRIMARY KEY,invoice_prefix text DEFAULT 'INV');
CREATE SEQUENCE public.invoice_number_seq;
CREATE TABLE public.invoices(id uuid PRIMARY KEY DEFAULT gen_random_uuid(),order_id uuid UNIQUE,
 invoice_number text UNIQUE,issued_at timestamptz,snapshot jsonb);
CREATE TABLE public.payment_requests(id uuid PRIMARY KEY DEFAULT gen_random_uuid(),user_id uuid NOT NULL,
 order_id uuid,purpose text,method_code text DEFAULT 'bank',amount numeric DEFAULT 100,currency text DEFAULT 'YER',
 status text DEFAULT 'pending',admin_note text,reviewed_at timestamptz,updated_at timestamptz DEFAULT now());
CREATE TABLE public.wallet_transactions(id uuid DEFAULT gen_random_uuid(),user_id uuid,wallet_id uuid,currency text,
 amount numeric,kind text,transaction_type text,description text,balance_before numeric,balance_after numeric,
 reference_type text,reference_id uuid);
CREATE TABLE public.support_threads(id uuid PRIMARY KEY,user_id uuid NOT NULL);
CREATE TABLE public.support_messages(id uuid PRIMARY KEY DEFAULT gen_random_uuid(),thread_id uuid,
 sender text NOT NULL,body text NOT NULL,is_read boolean NOT NULL DEFAULT false,created_at timestamptz NOT NULL DEFAULT now());
GRANT USAGE ON SCHEMA public,auth TO supabase_auth_admin;
GRANT ALL ON ALL TABLES IN SCHEMA public TO authenticated,service_role,supabase_auth_admin;
GRANT ALL ON ALL SEQUENCES IN SCHEMA public TO authenticated,service_role;
ALTER TABLE public.profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.payment_requests ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.support_messages ENABLE ROW LEVEL SECURITY;
CREATE POLICY profiles_own_read ON public.profiles FOR SELECT TO authenticated USING(id=auth.uid());
CREATE POLICY profiles_admin_read ON public.profiles FOR SELECT TO authenticated USING(is_admin());
CREATE POLICY profiles_own_update ON public.profiles FOR UPDATE TO authenticated USING(id=auth.uid()) WITH CHECK(id=auth.uid());
CREATE POLICY profiles_admin_update ON public.profiles FOR UPDATE TO authenticated USING(is_admin()) WITH CHECK(is_admin());
CREATE POLICY profiles_own_insert ON public.profiles FOR INSERT TO authenticated WITH CHECK(id=auth.uid());
CREATE POLICY pr_own_insert ON public.payment_requests FOR INSERT TO authenticated WITH CHECK(user_id=auth.uid());
CREATE POLICY payment_requests_customer_insert ON public.payment_requests FOR INSERT TO authenticated WITH CHECK(user_id=auth.uid());
CREATE POLICY pr_admin_update ON public.payment_requests FOR UPDATE TO authenticated USING(is_admin()) WITH CHECK(is_admin());
CREATE POLICY pr_own_read ON public.payment_requests FOR SELECT TO authenticated USING(user_id=auth.uid() OR is_admin());
CREATE POLICY "msg select" ON public.support_messages FOR SELECT TO authenticated USING(is_admin() OR EXISTS
 (SELECT 1 FROM support_threads t WHERE t.id=thread_id AND t.user_id=auth.uid()));
CREATE POLICY "msg insert" ON public.support_messages FOR INSERT TO authenticated WITH CHECK(is_admin() OR EXISTS
 (SELECT 1 FROM support_threads t WHERE t.id=thread_id AND t.user_id=auth.uid()));
CREATE POLICY "msg update" ON public.support_messages FOR UPDATE TO authenticated USING(is_admin() OR EXISTS
 (SELECT 1 FROM support_threads t WHERE t.id=thread_id AND t.user_id=auth.uid())) WITH CHECK(true);
-- A, B, disabled D and staff; entirely artificial and unconnected to auth.users.
INSERT INTO profiles(id,is_disabled) VALUES
 ('aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa',false),('bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb',false),
 ('dddddddd-dddd-4ddd-8ddd-dddddddddddd',true),('cccccccc-cccc-4ccc-8ccc-cccccccccccc',false);
INSERT INTO user_roles VALUES('cccccccc-cccc-4ccc-8ccc-cccccccccccc','admin');
INSERT INTO orders(id,user_id) VALUES
 ('aaaaaaaa-0000-4000-8000-000000000001','aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa'),
 ('bbbbbbbb-0000-4000-8000-000000000002','bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb');
INSERT INTO support_threads VALUES
 ('aaaaaaaa-0000-4000-8000-000000000011','aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa'),
 ('bbbbbbbb-0000-4000-8000-000000000012','bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb'),
 ('dddddddd-0000-4000-8000-000000000013','dddddddd-dddd-4ddd-8ddd-dddddddddddd');
INSERT INTO support_messages(id,thread_id,sender,body) VALUES
 ('aaaaaaaa-0000-4000-8000-000000000021','aaaaaaaa-0000-4000-8000-000000000011','admin','original'),
 ('bbbbbbbb-0000-4000-8000-000000000022','bbbbbbbb-0000-4000-8000-000000000012','user','B'),
 ('dddddddd-0000-4000-8000-000000000023','dddddddd-0000-4000-8000-000000000013','admin','D');
-- Invalid historic row predates the new guard; review must refuse it too.
INSERT INTO payment_requests(id,user_id,order_id,purpose) VALUES
 ('aaaaaaaa-0000-4000-8000-000000000031','aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa','bbbbbbbb-0000-4000-8000-000000000002','order');
