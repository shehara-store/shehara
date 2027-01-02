-- REVIEW ONLY: not applied to the live database. Apply through the migration tool.
-- Preserves existing signatures and bodies; aborts before EXECUTE if a rewrite is unsafe.
-- The explicit transaction keeps a failed review from leaving a partial rewrite.
BEGIN;

CREATE OR REPLACE FUNCTION public.phase1_account_enabled()
RETURNS boolean LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public
AS $$ SELECT auth.uid() IS NOT NULL AND EXISTS (
  SELECT 1 FROM public.profiles WHERE id = auth.uid() AND NOT is_disabled
) $$;
REVOKE ALL ON FUNCTION public.phase1_account_enabled() FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.phase1_account_enabled() TO authenticated, service_role;

DO $migration$
DECLARE
  original text;
  patched text;
  guard_marker constant text := '/* phase1_ensure_wallet_guard */';
  guard_text constant text := $guard$/* phase1_ensure_wallet_guard */
  IF coalesce(auth.role(), '') <> 'service_role' THEN
    IF NOT public.phase1_account_enabled() THEN
      RAISE EXCEPTION 'غير مصرح' USING ERRCODE = '42501';
    END IF;
    IF p_user_id IS DISTINCT FROM auth.uid() AND NOT public.is_admin() THEN
      RAISE EXCEPTION 'غير مصرح' USING ERRCODE = '42501';
    END IF;
  END IF;
$guard$;
  anchor constant text := 'IF p_user_id IS NULL';
  begin_position integer;
  anchor_position integer;
  guard_position integer;
  marker_count integer;
  anchor_count integer;
BEGIN
  original := pg_get_functiondef('public.ensure_wallet(uuid,text)'::regprocedure);
  marker_count := (length(original) - length(replace(original, guard_marker, ''))) / length(guard_marker);
  IF marker_count > 1 THEN
    RAISE EXCEPTION 'ensure_wallet guard is duplicated; review before applying';
  END IF;
  IF marker_count = 1 THEN
    -- Idempotent rerun: accept only the complete guard in its original location.
    begin_position := position('BEGIN' in original);
    anchor_position := position(anchor in original);
    guard_position := position(guard_marker in original);
    IF position(guard_text in original) = 0 OR begin_position = 0 OR anchor_position = 0
       OR guard_position <> begin_position + length('BEGIN') + 1
       OR guard_position > anchor_position THEN
      RAISE EXCEPTION 'ensure_wallet guard is present but misplaced or incomplete; review before applying';
    END IF;
  ELSE
    anchor_count := (length(original) - length(replace(original, anchor, ''))) / length(anchor);
    begin_position := position('BEGIN' in original);
    anchor_position := position(anchor in original);
    IF anchor_count <> 1 OR begin_position = 0 OR anchor_position = 0
       OR begin_position > anchor_position THEN
      RAISE EXCEPTION 'ensure_wallet insertion point is missing or duplicated; review before applying';
    END IF;
    patched := regexp_replace(original, E'BEGIN\\s*', E'BEGIN\n' || guard_text, '');
    -- Validate the complete generated definition before any dynamic DDL executes.
    marker_count := (length(coalesce(patched, '')) - length(replace(coalesce(patched, ''), guard_marker, ''))) / length(guard_marker);
    guard_position := position(guard_marker in coalesce(patched, ''));
    IF patched IS NULL OR patched = original OR marker_count <> 1
       OR position(guard_text in patched) = 0
       OR position('CREATE OR REPLACE FUNCTION' in patched) <> 1
       OR position('AS ' in patched) = 0 OR position('END;' in patched) = 0
       OR position('BEGIN' in patched) <> begin_position
       OR guard_position <> begin_position + length('BEGIN') + 1
       OR position(anchor in patched) = 0
       OR guard_position > position(anchor in patched) THEN
      RAISE EXCEPTION 'ensure_wallet rewrite failed validation; function was not executed';
    END IF;
    EXECUTE patched;
  END IF;
END $migration$;

DO $migration$
DECLARE
  original text;
  patched text;
  guard_marker constant text := '/* phase1_issue_invoice_guard */';
  guard_text constant text := $guard$/* phase1_issue_invoice_guard */
  IF coalesce(auth.role(), '') <> 'service_role' THEN
    IF NOT public.phase1_account_enabled() THEN
      RAISE EXCEPTION 'غير مصرح' USING ERRCODE = '42501';
    END IF;
    IF NOT EXISTS (SELECT 1 FROM public.orders
       WHERE id = _order_id AND (user_id = auth.uid() OR public.is_admin())) THEN
      RAISE EXCEPTION 'غير مصرح' USING ERRCODE = '42501';
    END IF;
  END IF;
$guard$;
  anchor constant text := 'INTO _order';
  begin_position integer;
  anchor_position integer;
  guard_position integer;
  marker_count integer;
  anchor_count integer;
BEGIN
  original := pg_get_functiondef('public.issue_invoice_for_order(uuid)'::regprocedure);
  marker_count := (length(original) - length(replace(original, guard_marker, ''))) / length(guard_marker);
  IF marker_count > 1 THEN
    RAISE EXCEPTION 'issue_invoice_for_order guard is duplicated; review before applying';
  END IF;
  IF marker_count = 1 THEN
    begin_position := position('BEGIN' in original);
    anchor_position := position(anchor in original);
    guard_position := position(guard_marker in original);
    IF position(guard_text in original) = 0 OR begin_position = 0 OR anchor_position = 0
       OR guard_position <> begin_position + length('BEGIN') + 1
       OR guard_position > anchor_position THEN
      RAISE EXCEPTION 'issue_invoice_for_order guard is present but misplaced or incomplete; review before applying';
    END IF;
  ELSE
    anchor_count := (length(original) - length(replace(original, anchor, ''))) / length(anchor);
    begin_position := position('BEGIN' in original);
    anchor_position := position(anchor in original);
    IF anchor_count <> 1 OR begin_position = 0 OR anchor_position = 0
       OR begin_position > anchor_position THEN
      RAISE EXCEPTION 'issue_invoice_for_order insertion point is missing or duplicated; review before applying';
    END IF;
    patched := regexp_replace(original, E'BEGIN\\s*', E'BEGIN\n' || guard_text, '');
    marker_count := (length(coalesce(patched, '')) - length(replace(coalesce(patched, ''), guard_marker, ''))) / length(guard_marker);
    guard_position := position(guard_marker in coalesce(patched, ''));
    IF patched IS NULL OR patched = original OR marker_count <> 1
       OR position(guard_text in patched) = 0
       OR position('CREATE OR REPLACE FUNCTION' in patched) <> 1
       OR position('AS ' in patched) = 0 OR position('END;' in patched) = 0
       OR position('BEGIN' in patched) <> begin_position
       OR guard_position <> begin_position + length('BEGIN') + 1
       OR position(anchor in patched) = 0
       OR guard_position > position(anchor in patched) THEN
      RAISE EXCEPTION 'issue_invoice_for_order rewrite failed validation; function was not executed';
    END IF;
    EXECUTE patched;
  END IF;
END $migration$;

REVOKE ALL ON FUNCTION public.ensure_wallet(uuid,text) FROM PUBLIC, anon;
REVOKE ALL ON FUNCTION public.issue_invoice_for_order(uuid) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.ensure_wallet(uuid,text), public.issue_invoice_for_order(uuid)
TO authenticated, service_role;

CREATE OR REPLACE FUNCTION public.phase1_payment_owner_guard()
RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path = public
AS $$
BEGIN
  IF NEW.purpose = 'order' THEN
    IF NOT EXISTS (SELECT 1 FROM public.orders
      WHERE id = NEW.order_id AND user_id = NEW.user_id) THEN
      RAISE EXCEPTION 'طلب الدفع لا يخص صاحب الطلب' USING ERRCODE = '42501';
    END IF;
  ELSIF NEW.purpose = 'topup' THEN
    IF NEW.order_id IS NOT NULL THEN
      RAISE EXCEPTION 'شحن المحفظة لا يرتبط بطلب' USING ERRCODE = '42501';
    END IF;
  ELSE
    RAISE EXCEPTION 'غرض الدفع غير صالح' USING ERRCODE = '22023';
  END IF;
  IF coalesce(auth.role(), '') <> 'service_role' THEN
    IF NOT public.phase1_account_enabled() THEN
      RAISE EXCEPTION 'غير مصرح' USING ERRCODE = '42501';
    END IF;
    IF NOT public.is_admin() AND
       (NEW.user_id IS DISTINCT FROM auth.uid() OR TG_OP <> 'INSERT' OR NEW.status <> 'pending') THEN
      RAISE EXCEPTION 'غير مصرح' USING ERRCODE = '42501';
    END IF;
  END IF;
  RETURN NEW;
END $$;
DROP TRIGGER IF EXISTS phase1_payment_owner_guard ON public.payment_requests;
CREATE TRIGGER phase1_payment_owner_guard BEFORE INSERT OR UPDATE ON public.payment_requests
FOR EACH ROW EXECUTE FUNCTION public.phase1_payment_owner_guard();

ALTER POLICY pr_own_insert ON public.payment_requests TO authenticated WITH CHECK (
  user_id = (select auth.uid()) AND (select public.phase1_account_enabled()) AND
  status = 'pending' AND ((purpose = 'topup' AND order_id IS NULL) OR
    (purpose = 'order' AND EXISTS (SELECT 1 FROM public.orders o
      WHERE o.id = order_id AND o.user_id = (select auth.uid()))))
);
ALTER POLICY payment_requests_customer_insert ON public.payment_requests TO authenticated WITH CHECK (
  user_id = (select auth.uid()) AND (select public.phase1_account_enabled()) AND
  status = 'pending' AND ((purpose = 'topup' AND order_id IS NULL) OR
    (purpose = 'order' AND EXISTS (SELECT 1 FROM public.orders o
      WHERE o.id = order_id AND o.user_id = (select auth.uid()))))
);

DO $migration$
DECLARE
  original text;
  patched text;
  marker constant text := 'IF r.id IS NULL OR r.status<>''pending'' THEN RAISE EXCEPTION ''العملية غير متاحة''; END IF;';
  guard_marker constant text := '/* phase1_payment_review_guard */';
  guard_text constant text := $guard$/* phase1_payment_review_guard */
  IF NOT public.phase1_account_enabled() THEN
    RAISE EXCEPTION 'غير مصرح' USING ERRCODE = '42501';
  END IF;
  IF r.purpose = 'order' THEN
    SELECT * INTO o FROM public.orders WHERE id = r.order_id FOR UPDATE;
    IF o.id IS NULL OR o.user_id IS DISTINCT FROM r.user_id OR
       o.currency IS DISTINCT FROM coalesce(r.currency, 'YER') THEN
      RAISE EXCEPTION 'طلب الدفع لا يخص صاحب الطلب أو العملة' USING ERRCODE = '42501';
    END IF;
  ELSIF r.purpose <> 'topup' OR r.order_id IS NOT NULL THEN
    RAISE EXCEPTION 'غرض الدفع غير صالح' USING ERRCODE = '22023';
  END IF;
$guard$;
  marker_count integer;
  guard_count integer;
  guard_position integer;
BEGIN
  original := pg_get_functiondef('public.review_payment_request(uuid,boolean,text)'::regprocedure);
  guard_count := (length(original) - length(replace(original, guard_marker, ''))) / length(guard_marker);
  IF guard_count > 1 THEN
    RAISE EXCEPTION 'review_payment_request guard is duplicated; review before applying';
  END IF;
  IF guard_count = 1 THEN
    IF position(guard_text in original) = 0 OR position(marker in original) = 0
       OR position(guard_marker in original) <> position(marker in original) + length(marker) + 1 THEN
      RAISE EXCEPTION 'review_payment_request guard is present but misplaced or incomplete; review before applying';
    END IF;
  ELSE
    marker_count := (length(original) - length(replace(original, marker, ''))) / length(marker);
    IF marker_count <> 1 THEN
      RAISE EXCEPTION 'review_payment_request insertion point is missing or duplicated; review before applying';
    END IF;
    patched := replace(original, marker, marker || E'\n' || guard_text);
    guard_count := (length(coalesce(patched, '')) - length(replace(coalesce(patched, ''), guard_marker, ''))) / length(guard_marker);
    guard_position := position(guard_marker in coalesce(patched, ''));
    IF patched IS NULL OR patched = original OR guard_count <> 1
       OR position(guard_text in patched) = 0
       OR position('CREATE OR REPLACE FUNCTION' in patched) <> 1
       OR position('AS ' in patched) = 0 OR position('END;' in patched) = 0
       OR guard_position <> position(marker in patched) + length(marker) + 1 THEN
      RAISE EXCEPTION 'review_payment_request rewrite failed validation; function was not executed';
    END IF;
    EXECUTE patched;
  END IF;
END $migration$;

REVOKE ALL ON FUNCTION public.review_payment_request(uuid,boolean,text) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.review_payment_request(uuid,boolean,text) TO authenticated, service_role;

CREATE OR REPLACE FUNCTION public.phase1_profile_guard()
RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path = public
AS $$
BEGIN
  -- Auth signup uses its trusted database connection, before a user JWT exists.
  IF TG_OP = 'INSERT' AND session_user = 'supabase_auth_admin' THEN RETURN NEW; END IF;
  IF coalesce(auth.role(), '') = 'service_role' OR (auth.uid() IS NOT NULL AND public.is_admin()) THEN
    RETURN NEW;
  END IF;
  IF auth.uid() IS NULL OR NEW.id IS DISTINCT FROM auth.uid() THEN
    RAISE EXCEPTION 'غير مصرح' USING ERRCODE = '42501';
  END IF;
  IF TG_OP = 'UPDATE' THEN
    IF OLD.is_disabled OR NEW.is_disabled IS DISTINCT FROM OLD.is_disabled OR
       NEW.wallet_balance IS DISTINCT FROM OLD.wallet_balance OR
       NEW.created_at IS DISTINCT FROM OLD.created_at OR NEW.id IS DISTINCT FROM OLD.id THEN
      RAISE EXCEPTION 'حقول الحساب محمية' USING ERRCODE = '42501';
    END IF;
  ELSE
    IF NEW.is_disabled OR NEW.wallet_balance <> 0 THEN
      RAISE EXCEPTION 'حقول الحساب محمية' USING ERRCODE = '42501';
    END IF;
    NEW.created_at := now();
  END IF;
  RETURN NEW;
END $$;
DROP TRIGGER IF EXISTS phase1_profile_guard ON public.profiles;
CREATE TRIGGER phase1_profile_guard BEFORE INSERT OR UPDATE ON public.profiles
FOR EACH ROW EXECUTE FUNCTION public.phase1_profile_guard();
ALTER POLICY profiles_own_update ON public.profiles TO authenticated
USING (id = (select auth.uid()) AND NOT is_disabled)
WITH CHECK (id = (select auth.uid()) AND NOT is_disabled);

CREATE OR REPLACE FUNCTION public.phase1_support_message_guard()
RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path = public
AS $$
DECLARE owner_id uuid;
BEGIN
  IF coalesce(auth.role(), '') = 'service_role' THEN RETURN NEW; END IF;
  IF NOT public.phase1_account_enabled() THEN
    RAISE EXCEPTION 'غير مصرح' USING ERRCODE = '42501';
  END IF;
  SELECT user_id INTO owner_id FROM public.support_threads WHERE id = NEW.thread_id;
  IF NOT public.is_admin() AND (owner_id IS DISTINCT FROM auth.uid() OR
      (TG_OP = 'INSERT' AND NEW.sender <> 'user')) THEN
    RAISE EXCEPTION 'غير مصرح' USING ERRCODE = '42501';
  END IF;
  IF TG_OP = 'UPDATE' THEN
    -- Existing application only acknowledges messages; neither customer nor staff edits history.
    IF (to_jsonb(NEW) - 'is_read') IS DISTINCT FROM (to_jsonb(OLD) - 'is_read') OR
       NEW.is_read IS DISTINCT FROM true THEN
      RAISE EXCEPTION 'الرسالة الأصلية محمية' USING ERRCODE = '42501';
    END IF;
  ELSE
    NEW.created_at := now();
    IF NOT public.is_admin() THEN NEW.is_read := false; END IF;
  END IF;
  RETURN NEW;
END $$;
DROP TRIGGER IF EXISTS phase1_support_message_guard ON public.support_messages;
CREATE TRIGGER phase1_support_message_guard BEFORE INSERT OR UPDATE ON public.support_messages
FOR EACH ROW EXECUTE FUNCTION public.phase1_support_message_guard();
ALTER POLICY "msg update" ON public.support_messages TO authenticated
USING ((select public.phase1_account_enabled()) AND ((select public.is_admin()) OR EXISTS
  (SELECT 1 FROM public.support_threads t WHERE t.id = thread_id AND t.user_id = (select auth.uid()))))
WITH CHECK ((select public.phase1_account_enabled()) AND ((select public.is_admin()) OR EXISTS
  (SELECT 1 FROM public.support_threads t WHERE t.id = thread_id AND t.user_id = (select auth.uid()))));
REVOKE ALL ON FUNCTION public.phase1_profile_guard(), public.phase1_support_message_guard(),
  public.phase1_payment_owner_guard() FROM PUBLIC, anon, authenticated;
-- No historical rows are altered. Invalid legacy payment requests are refused at review.
COMMIT;
