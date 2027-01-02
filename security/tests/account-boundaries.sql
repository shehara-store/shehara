-- Executed only by run-local-postgres.sh against a disposable local cluster.
CREATE FUNCTION pg_temp.denied(statement text) RETURNS void LANGUAGE plpgsql AS $$
BEGIN
  BEGIN EXECUTE statement; EXCEPTION WHEN insufficient_privilege THEN RETURN; END;
  RAISE EXCEPTION 'Expected permission refusal: %', statement;
END $$;
CREATE FUNCTION pg_temp.assert_true(value boolean,label text) RETURNS void LANGUAGE plpgsql AS $$
BEGIN IF value IS DISTINCT FROM true THEN RAISE EXCEPTION 'Assertion failed: %',label; END IF; END $$;
SET ROLE anon;
SELECT set_config('request.jwt.claim.role','anon',false),set_config('request.jwt.claim.sub','',false);
SELECT pg_temp.denied($q$SELECT public.ensure_wallet('bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb','YER')$q$);
SELECT pg_temp.denied($q$SELECT public.issue_invoice_for_order('bbbbbbbb-0000-4000-8000-000000000002')$q$);
SELECT pg_temp.denied($q$SELECT public.review_payment_request('aaaaaaaa-0000-4000-8000-000000000031',true,'')$q$);
RESET ROLE;
SET ROLE authenticated;
SELECT set_config('request.jwt.claim.role','authenticated',false),set_config('request.jwt.claim.sub','',false);
SELECT pg_temp.denied($q$SELECT ensure_wallet('bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb','YER')$q$);
SELECT pg_temp.denied($q$SELECT issue_invoice_for_order('bbbbbbbb-0000-4000-8000-000000000002')$q$);
SELECT set_config('request.jwt.claim.role','authenticated',false),set_config('request.jwt.claim.sub','aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa',false);
SELECT pg_temp.denied($q$SELECT public.ensure_wallet('bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb','YER')$q$);
SELECT pg_temp.denied($q$SELECT public.issue_invoice_for_order('bbbbbbbb-0000-4000-8000-000000000002')$q$);
SELECT pg_temp.assert_true((public.ensure_wallet('aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa','YER')).user_id=auth.uid(),'owner wallet');
SELECT pg_temp.assert_true((public.issue_invoice_for_order('aaaaaaaa-0000-4000-8000-000000000001')).order_id='aaaaaaaa-0000-4000-8000-000000000001','owner invoice');
SELECT pg_temp.assert_true((public.issue_invoice_for_order('aaaaaaaa-0000-4000-8000-000000000001')).order_id='aaaaaaaa-0000-4000-8000-000000000001','idempotent invoice');
SELECT pg_temp.denied($q$INSERT INTO payment_requests(user_id,order_id,purpose) VALUES(auth.uid(),'bbbbbbbb-0000-4000-8000-000000000002','order')$q$);
SELECT pg_temp.denied($q$INSERT INTO payment_requests(user_id,purpose,status) VALUES(auth.uid(),'topup','approved')$q$);
INSERT INTO payment_requests(user_id,order_id,purpose) VALUES(auth.uid(),'aaaaaaaa-0000-4000-8000-000000000001','order');
SELECT pg_temp.denied($q$UPDATE profiles SET is_disabled=true WHERE id=auth.uid()$q$);
SELECT pg_temp.denied($q$UPDATE profiles SET wallet_balance=999 WHERE id=auth.uid()$q$);
SELECT pg_temp.denied($q$UPDATE profiles SET created_at='2000-01-01' WHERE id=auth.uid()$q$);
WITH changed AS (UPDATE profiles SET full_name='forged B' WHERE id='bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb' RETURNING id)
SELECT pg_temp.assert_true((SELECT count(*)=0 FROM changed),'A cannot change B profile');
UPDATE profiles SET full_name='new name' WHERE id=auth.uid();
SELECT pg_temp.assert_true((SELECT full_name='new name' FROM profiles WHERE id=auth.uid()),'legitimate profile update');
SELECT pg_temp.denied($q$UPDATE support_messages SET thread_id='bbbbbbbb-0000-4000-8000-000000000012' WHERE id='aaaaaaaa-0000-4000-8000-000000000021'$q$);
SELECT pg_temp.denied($q$UPDATE support_messages SET body='forged' WHERE id='aaaaaaaa-0000-4000-8000-000000000021'$q$);
UPDATE support_messages SET is_read=true WHERE id='aaaaaaaa-0000-4000-8000-000000000021';
SELECT pg_temp.assert_true((SELECT is_read FROM support_messages WHERE id='aaaaaaaa-0000-4000-8000-000000000021'),'legitimate read acknowledgement');
WITH changed AS (UPDATE support_messages SET is_read=true WHERE id='bbbbbbbb-0000-4000-8000-000000000022' RETURNING id)
SELECT pg_temp.assert_true((SELECT count(*)=0 FROM changed),'B message not writable by A');
SELECT set_config('request.jwt.claim.sub','dddddddd-dddd-4ddd-8ddd-dddddddddddd',false);
SELECT pg_temp.denied($q$SELECT ensure_wallet(auth.uid(),'YER')$q$);
SELECT pg_temp.denied($q$INSERT INTO support_messages(thread_id,sender,body) VALUES('dddddddd-0000-4000-8000-000000000013','user','blocked')$q$);
WITH changed AS (UPDATE profiles SET is_disabled=false WHERE id=auth.uid() RETURNING id)
SELECT pg_temp.assert_true((SELECT count(*)=0 FROM changed),'disabled user cannot reactivate');
WITH changed AS (UPDATE support_messages SET is_read=true WHERE id='dddddddd-0000-4000-8000-000000000023' RETURNING id)
SELECT pg_temp.assert_true((SELECT count(*)=0 FROM changed),'disabled user cannot acknowledge support');
SELECT set_config('request.jwt.claim.sub','cccccccc-cccc-4ccc-8ccc-cccccccccccc',false);
SELECT pg_temp.denied($q$SELECT review_payment_request('aaaaaaaa-0000-4000-8000-000000000031',true,'')$q$);
SELECT pg_temp.denied($q$SELECT review_payment_request('aaaaaaaa-0000-4000-8000-000000000031',false,'')$q$);
SELECT review_payment_request((SELECT id FROM payment_requests WHERE user_id='aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa' AND order_id='aaaaaaaa-0000-4000-8000-000000000001'),true,'valid synthetic payment');
SELECT pg_temp.assert_true((SELECT payment_status='paid' FROM orders WHERE id='aaaaaaaa-0000-4000-8000-000000000001'),'legitimate review still works');
SELECT pg_temp.assert_true((ensure_wallet('bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb','YER')).user_id='bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb','legitimate staff wallet path');
SELECT pg_temp.assert_true((issue_invoice_for_order('bbbbbbbb-0000-4000-8000-000000000002')).order_id='bbbbbbbb-0000-4000-8000-000000000002','legitimate staff invoice path');
RESET ROLE;
SELECT pg_temp.assert_true((SELECT payment_status='unpaid' FROM orders WHERE id='bbbbbbbb-0000-4000-8000-000000000002'),'invalid historic payment never changes B order');
SET ROLE service_role;
SELECT set_config('request.jwt.claim.role','service_role',false),set_config('request.jwt.claim.sub','',false);
SELECT pg_temp.assert_true((ensure_wallet('bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb','YER')).user_id='bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb','trusted server wallet');
SELECT pg_temp.assert_true((issue_invoice_for_order('bbbbbbbb-0000-4000-8000-000000000002')).order_id='bbbbbbbb-0000-4000-8000-000000000002','trusted server invoice');
RESET ROLE;
SELECT 'PASS: account boundary SQL negative and legitimate paths' AS result;
