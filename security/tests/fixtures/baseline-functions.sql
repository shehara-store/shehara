-- Current baseline function definitions; synthetic tests only.
CREATE OR REPLACE FUNCTION public.ensure_wallet(p_user_id uuid, p_currency text)
 RETURNS wallets
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
DECLARE
  result_wallet public.wallets%ROWTYPE;
  currency_code text;
BEGIN

  IF p_user_id IS NULL THEN
    RAISE EXCEPTION 'معرّف المستخدم مطلوب';
  END IF;

  currency_code :=
    upper(trim(coalesce(p_currency, 'YER')));

  IF currency_code NOT IN ('YER', 'SAR') THEN
    RAISE EXCEPTION 'العملة غير مدعومة';
  END IF;

  INSERT INTO public.wallets (
    user_id,
    currency,
    balance
  )
  VALUES (
    p_user_id,
    currency_code,
    0
  )
  ON CONFLICT (user_id, currency)
  DO NOTHING;

  SELECT *
  INTO result_wallet
  FROM public.wallets
  WHERE user_id = p_user_id
    AND currency = currency_code
  LIMIT 1;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'تعذر إنشاء المحفظة';
  END IF;

  RETURN result_wallet;

END;
$function$;

CREATE OR REPLACE FUNCTION public.issue_invoice_for_order(_order_id uuid)
 RETURNS invoices
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
DECLARE
  _order public.orders;
  _invoice public.invoices;

  _prefix text;
  _invoice_number text;

  _snapshot jsonb;
  _settings jsonb;
BEGIN

  -- ----------------------------------------------------------
  -- Lock order
  -- ----------------------------------------------------------

  SELECT *
  INTO _order
  FROM public.orders
  WHERE id = _order_id
  FOR UPDATE;


  IF NOT FOUND THEN
    RAISE EXCEPTION
      'الطلب غير موجود: %',
      _order_id;
  END IF;


  -- ----------------------------------------------------------
  -- Idempotency
  -- ----------------------------------------------------------
  -- إذا كانت الفاتورة موجودة بالفعل، لا ننشئ فاتورة ثانية.
  -- ----------------------------------------------------------

  SELECT *
  INTO _invoice
  FROM public.invoices
  WHERE order_id = _order_id
  LIMIT 1;


  IF FOUND THEN

    IF _order.invoice_number IS DISTINCT FROM
       _invoice.invoice_number
    THEN

      UPDATE public.orders
      SET
        invoice_number = _invoice.invoice_number,
        updated_at = now()
      WHERE id = _order_id;

    END IF;

    RETURN _invoice;

  END IF;


  -- ----------------------------------------------------------
  -- Invoice prefix
  -- ----------------------------------------------------------

  SELECT
    COALESCE(
      NULLIF(
        btrim(invoice_prefix),
        ''
      ),
      'INV'
    )
  INTO _prefix
  FROM public.invoice_settings
  WHERE id = true
  LIMIT 1;


  _prefix :=
    COALESCE(
      NULLIF(
        btrim(_prefix),
        ''
      ),
      'INV'
    );


  -- ----------------------------------------------------------
  -- Generate invoice number
  -- ----------------------------------------------------------

  _invoice_number :=
    _prefix
    || '-'
    || to_char(
      now(),
      'YYYY'
    )
    || '-'
    || lpad(
      nextval(
        'public.invoice_number_seq'
      )::text,
      6,
      '0'
    );


  -- ----------------------------------------------------------
  -- Snapshot invoice settings
  -- ----------------------------------------------------------

  SELECT
    COALESCE(
      to_jsonb(s),
      '{}'::jsonb
    )
  INTO _settings
  FROM public.invoice_settings s
  WHERE s.id = true
  LIMIT 1;


  _settings :=
    COALESCE(
      _settings,
      '{}'::jsonb
    );


  -- ----------------------------------------------------------
  -- Snapshot order + order items
  -- ----------------------------------------------------------

  SELECT
    jsonb_build_object(

      'invoice_number',
      _invoice_number,

      'issued_at',
      now(),

      'order',
      to_jsonb(o),

      'items',
      COALESCE(
        (
          SELECT
            jsonb_agg(
              to_jsonb(oi)
              ORDER BY oi.id
            )
          FROM public.order_items oi
          WHERE oi.order_id = o.id
        ),
        '[]'::jsonb
      ),

      'invoice_settings',
      _settings

    )
  INTO _snapshot
  FROM public.orders o
  WHERE o.id = _order_id;


  -- ----------------------------------------------------------
  -- Create invoice
  -- ----------------------------------------------------------

  INSERT INTO public.invoices (
    order_id,
    invoice_number,
    issued_at,
    snapshot
  )
  VALUES (
    _order_id,
    _invoice_number,
    now(),
    _snapshot
  )
  RETURNING *
  INTO _invoice;


  -- ----------------------------------------------------------
  -- Synchronize order
  -- ----------------------------------------------------------

  UPDATE public.orders
  SET
    invoice_number = _invoice_number,
    updated_at = now()
  WHERE id = _order_id;


  RETURN _invoice;


EXCEPTION
  WHEN unique_violation THEN

    -- إذا حصل Race Condition وأصدرت عملية أخرى الفاتورة،
    -- نعيد الفاتورة الموجودة بدلاً من الفشل.

    SELECT *
    INTO _invoice
    FROM public.invoices
    WHERE order_id = _order_id
    LIMIT 1;


    IF FOUND THEN

      UPDATE public.orders
      SET
        invoice_number = _invoice.invoice_number,
        updated_at = now()
      WHERE id = _order_id
        AND invoice_number IS DISTINCT FROM
            _invoice.invoice_number;

      RETURN _invoice;

    END IF;


    RAISE;

END;
$function$;

CREATE OR REPLACE FUNCTION public.review_payment_request(_id uuid, _approve boolean, _note text DEFAULT ''::text)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
DECLARE r public.payment_requests; w public.wallets; o public.orders;
BEGIN
 IF NOT public.has_role(auth.uid(),'admin') THEN RAISE EXCEPTION 'غير مصرح'; END IF;
 SELECT * INTO r FROM public.payment_requests WHERE id=_id FOR UPDATE;
 IF r.id IS NULL OR r.status<>'pending' THEN RAISE EXCEPTION 'العملية غير متاحة'; END IF;
 IF _approve THEN
 IF r.purpose='topup' THEN
 IF r.amount<=0 THEN RAISE EXCEPTION 'المبلغ غير صالح'; END IF;
 PERFORM public.ensure_wallet(r.user_id,coalesce(r.currency,'YER'));
 SELECT * INTO w FROM public.wallets WHERE user_id=r.user_id AND currency=coalesce(r.currency,'YER') FOR UPDATE;
 UPDATE public.wallets SET balance=balance+r.amount,updated_at=now() WHERE id=w.id;
 INSERT INTO public.wallet_transactions(user_id,wallet_id,currency,amount,kind,transaction_type,description,balance_before,balance_after,reference_type,reference_id) VALUES(r.user_id,w.id,w.currency,r.amount,'topup','credit','شحن رصيد عبر '||r.method_code,w.balance,w.balance+r.amount,'payment_request',r.id);
 ELSE
 SELECT * INTO o FROM public.orders WHERE id=r.order_id FOR UPDATE;
 IF o.id IS NULL OR o.status='cancelled' OR o.payment_status='paid' OR o.total<>r.amount THEN RAISE EXCEPTION 'الطلب غير قابل لاعتماد هذا الدفع'; END IF;
 UPDATE public.orders SET payment_status='paid',status='confirmed' WHERE id=r.order_id;
 END IF;
 UPDATE public.payment_requests SET status='approved',admin_note=coalesce(_note,''),reviewed_at=now() WHERE id=_id;
 ELSE
 IF r.purpose='order' AND r.order_id IS NOT NULL THEN UPDATE public.orders SET payment_status='rejected' WHERE id=r.order_id AND payment_status<>'paid'; END IF;
 UPDATE public.payment_requests SET status='rejected',admin_note=coalesce(_note,''),reviewed_at=now() WHERE id=_id;
 END IF;
END $function$;
