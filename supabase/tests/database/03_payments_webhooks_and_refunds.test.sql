-- V1.5.2 Authored (Not Yet Executed — pending 0001-0007 migrations)
-- Covers: Client idempotency key uniqueness, duplicate active order prevention, unpaid unlock block,
-- webhook RPC execution permissions (anon/authenticated denied, service_role allowed),
-- amount/currency mismatch rejection, atomic capture+unlock, duplicate webhook idempotency,
-- out-of-order order.paid handling, failed/interrupted webhook recovery,
-- teacher_unlocks immutability, non-captured transaction refund block, refund UPDATE OLD.id exclusion,
-- refund over-capture block, refund.transaction_id immutability, and expired/failed order retry behavior.
BEGIN;
SELECT plan(23);

INSERT INTO auth.users (
  instance_id, id, aud, role, email, encrypted_password,
  email_confirmed_at, raw_app_meta_data, raw_user_meta_data, created_at, updated_at
) VALUES
  ('00000000-0000-0000-0000-000000000000', '11111111-1111-1111-1111-111111111111', 'authenticated', 'authenticated', 'parent_a@test.local', '', now(), '{"provider":"email","providers":["email"]}'::jsonb, '{}'::jsonb, now(), now()),
  ('00000000-0000-0000-0000-000000000000', '33333333-3333-3333-3333-333333333333', 'authenticated', 'authenticated', 'teacher_a@test.local', '', now(), '{"provider":"email","providers":["email"]}'::jsonb, '{}'::jsonb, now(), now()),
  ('00000000-0000-0000-0000-000000000000', '66666666-6666-6666-6666-666666666666', 'authenticated', 'authenticated', 'admin@test.local', '', now(), '{"provider":"email","providers":["email"]}'::jsonb, '{}'::jsonb, now(), now())
ON CONFLICT (id) DO NOTHING;

INSERT INTO public.profiles (id, email, full_name, status) VALUES
  ('11111111-1111-1111-1111-111111111111', 'parent_a@test.local', 'Parent A', 'active'),
  ('33333333-3333-3333-3333-333333333333', 'teacher_a@test.local', 'Teacher A', 'active'),
  ('66666666-6666-6666-6666-666666666666', 'admin@test.local', 'Admin', 'active')
ON CONFLICT (id) DO UPDATE SET
  email = EXCLUDED.email,
  full_name = EXCLUDED.full_name,
  status = EXCLUDED.status;

INSERT INTO public.user_roles (user_id, role) VALUES
  ('11111111-1111-1111-1111-111111111111', 'parent'),
  ('33333333-3333-3333-3333-333333333333', 'teacher'),
  ('66666666-6666-6666-6666-666666666666', 'super_admin');

INSERT INTO public.parent_profiles (user_id) VALUES ('11111111-1111-1111-1111-111111111111');
INSERT INTO public.teacher_profiles (user_id, verification_status) VALUES ('33333333-3333-3333-3333-333333333333', 'approved');
INSERT INTO public.parent_addresses (id, parent_id, address_line_1, city, state, postal_code, latitude, longitude) VALUES
  ('a1111111-1111-1111-1111-111111111111', '11111111-1111-1111-1111-111111111111', '101 A St', 'Delhi', 'DL', '110001', 28.6139, 77.2090);

-- Five requirements & matches so uq_matches_req_teacher is respected across all test scenarios
INSERT INTO public.tuition_requirements (id, parent_id, address_id, student_grade, status) VALUES
  ('aaaa1111-1111-1111-1111-111111111111', '11111111-1111-1111-1111-111111111111', 'a1111111-1111-1111-1111-111111111111', 'Grade 10', 'open'),
  ('aaaa2222-2222-2222-2222-222222222222', '11111111-1111-1111-1111-111111111111', 'a1111111-1111-1111-1111-111111111111', 'Grade 11', 'open'),
  ('aaaa3333-3333-3333-3333-333333333333', '11111111-1111-1111-1111-111111111111', 'a1111111-1111-1111-1111-111111111111', 'Grade 12', 'open'),
  ('aaaa4444-4444-4444-4444-444444444444', '11111111-1111-1111-1111-111111111111', 'a1111111-1111-1111-1111-111111111111', 'Grade 9', 'open'),
  ('aaaa5555-5555-5555-5555-555555555555', '11111111-1111-1111-1111-111111111111', 'a1111111-1111-1111-1111-111111111111', 'Grade 8', 'open');

INSERT INTO public.matches (id, requirement_id, parent_id, teacher_id, status) VALUES
  ('bbbb1111-1111-1111-1111-111111111111', 'aaaa1111-1111-1111-1111-111111111111', '11111111-1111-1111-1111-111111111111', '33333333-3333-3333-3333-333333333333', 'parent_interested'),
  ('bbbb3333-3333-3333-3333-333333333333', 'aaaa2222-2222-2222-2222-222222222222', '11111111-1111-1111-1111-111111111111', '33333333-3333-3333-3333-333333333333', 'parent_interested'),
  ('bbbb4444-4444-4444-4444-444444444444', 'aaaa3333-3333-3333-3333-333333333333', '11111111-1111-1111-1111-111111111111', '33333333-3333-3333-3333-333333333333', 'parent_interested'),
  ('bbbb5555-5555-5555-5555-555555555555', 'aaaa4444-4444-4444-4444-444444444444', '11111111-1111-1111-1111-111111111111', '33333333-3333-3333-3333-333333333333', 'parent_interested'),
  ('bbbb6666-6666-6666-6666-666666666666', 'aaaa5555-5555-5555-5555-555555555555', '11111111-1111-1111-1111-111111111111', '33333333-3333-3333-3333-333333333333', 'parent_interested');

INSERT INTO public.payment_orders (id, user_id, match_id, purpose, client_idempotency_key, amount_minor, currency, gateway, gateway_order_id, status, expires_at) VALUES
  ('dddd1111-1111-1111-1111-111111111111', '33333333-3333-3333-3333-333333333333', 'bbbb1111-1111-1111-1111-111111111111', 'contact_unlock', 'client_key_1', 19900, 'INR', 'razorpay', 'order_rzp_1', 'created', now() + interval '30 minutes'),
  ('dddd2222-2222-2222-2222-222222222222', '33333333-3333-3333-3333-333333333333', 'bbbb3333-3333-3333-3333-333333333333', 'contact_unlock', 'client_key_2', 19900, 'INR', 'razorpay', 'order_rzp_2', 'captured', now() + interval '30 minutes'),
  ('dddd3333-3333-3333-3333-333333333333', '33333333-3333-3333-3333-333333333333', 'bbbb4444-4444-4444-4444-444444444444', 'contact_unlock', 'client_key_3', 19900, 'INR', 'razorpay', 'order_rzp_3', 'created', now() + interval '30 minutes'),
  ('dddd4444-4444-4444-4444-444444444444', '33333333-3333-3333-3333-333333333333', 'bbbb5555-5555-5555-5555-555555555555', 'contact_unlock', 'client_key_4', 19900, 'INR', 'razorpay', 'order_rzp_4', 'failed', now() + interval '30 minutes'),
  ('dddd6666-6666-6666-6666-666666666666', '33333333-3333-3333-3333-333333333333', 'bbbb6666-6666-6666-6666-666666666666', 'contact_unlock', 'client_key_expired', 19900, 'INR', 'razorpay', 'order_rzp_expired', 'created', now() - interval '5 minutes');

INSERT INTO public.payment_transactions (id, order_id, gateway_payment_id, amount_minor, status) VALUES
  ('eeee2222-2222-2222-2222-222222222222', 'dddd2222-2222-2222-2222-222222222222', 'pay_rzp_existing', 19900, 'captured'),
  ('eeee4444-4444-4444-4444-444444444444', 'dddd4444-4444-4444-4444-444444444444', 'pay_rzp_failed', 19900, 'failed');

INSERT INTO public.refunds (id, transaction_id, requested_by, amount_minor, reason, status) VALUES
  ('99991111-1111-1111-1111-111111111111', 'eeee2222-2222-2222-2222-222222222222', '66666666-6666-6666-6666-666666666666', 5000, 'Partial refund', 'succeeded');

-- 1. Client idempotency key uniqueness prevents duplicate order with same key
SELECT throws_ok(
  $$ INSERT INTO public.payment_orders (user_id, match_id, purpose, client_idempotency_key, amount_minor, currency, gateway)
     VALUES ('33333333-3333-3333-3333-333333333333', 'bbbb1111-1111-1111-1111-111111111111', 'contact_unlock', 'client_key_1', 19900, 'INR', 'razorpay') $$,
  '23505',
  NULL,
  'Duplicate (user_id, match_id, purpose, client_idempotency_key) must be rejected'
);

-- 2. Active-match partial unique index prevents second active order even with a different key
SELECT throws_ok(
  $$ INSERT INTO public.payment_orders (user_id, match_id, purpose, client_idempotency_key, amount_minor, currency, gateway)
     VALUES ('33333333-3333-3333-3333-333333333333', 'bbbb1111-1111-1111-1111-111111111111', 'contact_unlock', 'client_key_different', 19900, 'INR', 'razorpay') $$,
  '23505',
  NULL,
  'Second active order for same match must be rejected by uq_payment_orders_active_match'
);

-- 3. Unpaid payment_order cannot authorize teacher_unlocks (trg_teacher_unlocks_verify_captured raises 23514)
SELECT throws_ok(
  $$ INSERT INTO public.teacher_unlocks (match_id, teacher_id, payment_order_id, purpose)
     VALUES ('bbbb1111-1111-1111-1111-111111111111', '33333333-3333-3333-3333-333333333333', 'dddd1111-1111-1111-1111-111111111111', 'contact_unlock') $$,
  '23514',
  NULL,
  'Unpaid payment order must not authorize contact unlock'
);

-- 4. anon cannot execute process_razorpay_capture_webhook
SET LOCAL ROLE anon;
SELECT throws_ok(
  $$ SELECT public.process_razorpay_capture_webhook('razorpay', 'evt_anon', 'payment.captured', 'order_rzp_1', 'pay_rzp_1', 19900, 'INR', '{}'::jsonb) $$,
  '42501',
  NULL,
  'anon role must not execute process_razorpay_capture_webhook'
);
RESET ROLE;

-- 5. authenticated cannot execute process_razorpay_capture_webhook
SET LOCAL ROLE authenticated;
SET LOCAL request.jwt.claim.role = 'authenticated';
SET LOCAL request.jwt.claim.sub = '33333333-3333-3333-3333-333333333333';
SELECT throws_ok(
  $$ SELECT public.process_razorpay_capture_webhook('razorpay', 'evt_auth', 'payment.captured', 'order_rzp_1', 'pay_rzp_1', 19900, 'INR', '{}'::jsonb) $$,
  '42501',
  NULL,
  'authenticated role must not execute process_razorpay_capture_webhook'
);
RESET ROLE;

-- Execute webhook, refund, and order-retry tests under service_role
SET LOCAL ROLE service_role;

-- 6. Mismatched captured amount in webhook is rejected (23514)
SELECT throws_ok(
  $$ SELECT public.process_razorpay_capture_webhook('razorpay', 'evt_wrong_amt', 'payment.captured', 'order_rzp_1', 'pay_rzp_1', 100, 'INR', '{}'::jsonb) $$,
  '23514',
  NULL,
  'Webhook with mismatched captured amount must be rejected'
);

-- 7. Mismatched currency in webhook is rejected (23514)
SELECT throws_ok(
  $$ SELECT public.process_razorpay_capture_webhook('razorpay', 'evt_wrong_curr', 'payment.captured', 'order_rzp_1', 'pay_rzp_1', 19900, 'USD', '{}'::jsonb) $$,
  '23514',
  NULL,
  'Webhook with non-INR currency must be rejected'
);

-- 8. Valid payment.captured webhook atomically captures order_rzp_1 and returns processed
SELECT is(
  (SELECT public.process_razorpay_capture_webhook('razorpay', 'evt_valid_1', 'payment.captured', 'order_rzp_1', 'pay_rzp_1', 19900, 'INR', '{}'::jsonb)),
  'processed',
  'Valid payment.captured webhook returns processed'
);

-- 9. Duplicate webhook event_id returns duplicate_ignored
SELECT is(
  (SELECT public.process_razorpay_capture_webhook('razorpay', 'evt_valid_1', 'payment.captured', 'order_rzp_1', 'pay_rzp_1', 19900, 'INR', '{}'::jsonb)),
  'duplicate_ignored',
  'Duplicate webhook event_id must return duplicate_ignored'
);

-- 10. Out-of-order order.paid event for already-captured order_rzp_1 returns already_captured
SELECT is(
  (SELECT public.process_razorpay_capture_webhook('razorpay', 'evt_order_paid_late', 'order.paid', 'order_rzp_1', 'pay_rzp_1', 19900, 'INR', '{}'::jsonb)),
  'already_captured',
  'Out-of-order order.paid on captured order returns already_captured'
);

-- 11a (N-01). Duplicate and out-of-order events did not create duplicate payment_transactions
SELECT is(
  (SELECT count(*)::int FROM public.payment_transactions WHERE order_id = 'dddd1111-1111-1111-1111-111111111111'),
  1,
  'Exactly 1 payment_transaction exists for order_rzp_1'
);

-- 11b (N-02). Duplicate and out-of-order events did not create duplicate teacher_unlocks
SELECT is(
  (SELECT count(*)::int FROM public.teacher_unlocks WHERE match_id = 'bbbb1111-1111-1111-1111-111111111111'),
  1,
  'Exactly 1 teacher_unlock exists for match bbbb1111-1111-1111-1111-111111111111'
);

-- 12. Interrupted/failed webhook (status='failed', processed_at IS NULL) on uncaptured order_rzp_3 replays cleanly
INSERT INTO public.payment_webhooks (gateway, event_id, event_type, payload, status, processed_at)
VALUES ('razorpay', 'evt_interrupted_1', 'order.paid', '{}'::jsonb, 'failed', NULL);
SELECT is(
  (SELECT public.process_razorpay_capture_webhook('razorpay', 'evt_interrupted_1', 'order.paid', 'order_rzp_3', 'pay_rzp_3', 19900, 'INR', '{}'::jsonb)),
  'processed',
  'Interrupted/failed webhook with processed_at IS NULL replays cleanly on uncaptured order'
);

-- 13. teacher_unlocks is immutable (DELETE rejected with 42501)
SELECT throws_ok(
  $$ DELETE FROM public.teacher_unlocks WHERE match_id = 'bbbb1111-1111-1111-1111-111111111111' $$,
  '42501',
  NULL,
  'teacher_unlocks must be immutable against DELETE'
);

-- 14. Refund against non-captured transaction is rejected (23514)
SELECT throws_ok(
  $$ INSERT INTO public.refunds (transaction_id, requested_by, amount_minor, reason, status)
     VALUES ('eeee4444-4444-4444-4444-444444444444', '66666666-6666-6666-6666-666666666666', 1000, 'Non-captured tx', 'requested') $$,
  '23514',
  NULL,
  'Refund against non-captured transaction must be rejected'
);

-- 15. Refund exceeding remaining captured balance (19900 - 5000 = 14900) is rejected (23514)
SELECT throws_ok(
  $$ INSERT INTO public.refunds (transaction_id, requested_by, amount_minor, reason, status)
     VALUES ('eeee2222-2222-2222-2222-222222222222', '66666666-6666-6666-6666-666666666666', 15000, 'Over-refund', 'requested') $$,
  '23514',
  NULL,
  'Refund exceeding remaining captured balance must be rejected'
);

-- 16. UPDATE on refunds excludes OLD.id from SUM (5000 + 14900 = 19900 succeeds)
INSERT INTO public.refunds (id, transaction_id, requested_by, amount_minor, reason, status)
VALUES ('99992222-2222-2222-2222-222222222222', 'eeee2222-2222-2222-2222-222222222222', '66666666-6666-6666-6666-666666666666', 10000, 'Second partial', 'requested');
SELECT lives_ok(
  $$ UPDATE public.refunds SET amount_minor = 14900
     WHERE id = '99992222-2222-2222-2222-222222222222' $$,
  'UPDATE on refunds excludes OLD.id so exact remaining balance (14900) succeeds'
);

-- 17. UPDATE on refunds exceeding remaining balance (5000 + 14901 = 19901) is rejected (23514)
SELECT throws_ok(
  $$ UPDATE public.refunds SET amount_minor = 14901
     WHERE id = '99992222-2222-2222-2222-222222222222' $$,
  '23514',
  NULL,
  'UPDATE on refunds exceeding captured balance must be rejected'
);

-- 18. Changing refunds.transaction_id to another existing captured transaction is rejected (23514)
SELECT throws_ok(
  $$ UPDATE public.refunds
     SET transaction_id = (SELECT id FROM public.payment_transactions WHERE gateway_payment_id = 'pay_rzp_1')
     WHERE id = '99991111-1111-1111-1111-111111111111' $$,
  '23514',
  NULL,
  'refunds.transaction_id must be immutable on UPDATE'
);

-- 19. Reusing old client_idempotency_key after failed order is still rejected by uq_payment_orders_idempotency (23505)
SELECT throws_ok(
  $$ INSERT INTO public.payment_orders (user_id, match_id, purpose, client_idempotency_key, amount_minor, currency, gateway)
     VALUES ('33333333-3333-3333-3333-333333333333', 'bbbb5555-5555-5555-5555-555555555555', 'contact_unlock', 'client_key_4', 19900, 'INR', 'razorpay') $$,
  '23505',
  NULL,
  'Old client_idempotency_key cannot be reused even after prior order failed'
);

-- 20. New checkout intent with fresh client_idempotency_key succeeds after prior order failed
SELECT lives_ok(
  $$ INSERT INTO public.payment_orders (user_id, match_id, purpose, client_idempotency_key, amount_minor, currency, gateway, gateway_order_id, status)
     VALUES ('33333333-3333-3333-3333-333333333333', 'bbbb5555-5555-5555-5555-555555555555', 'contact_unlock', 'client_key_4_retry', 19900, 'INR', 'razorpay', 'order_rzp_4_retry', 'created') $$,
  'New checkout intent with fresh client_idempotency_key succeeds after failed order'
);

-- 21. Expired active-status order still blocks duplicate active order until transitioned to failed
SELECT throws_ok(
  $$ INSERT INTO public.payment_orders (user_id, match_id, purpose, client_idempotency_key, amount_minor, currency, gateway)
     VALUES ('33333333-3333-3333-3333-333333333333', 'bbbb6666-6666-6666-6666-666666666666', 'contact_unlock', 'client_key_after_expiry', 19900, 'INR', 'razorpay') $$,
  '23505',
  NULL,
  'Expired order in created status blocks duplicate active order until transitioned to failed'
);

-- 22. Transitioning expired order to failed releases uq_payment_orders_active_match for a new checkout intent
UPDATE public.payment_orders
SET status = 'failed', updated_at = now()
WHERE id = 'dddd6666-6666-6666-6666-666666666666';

SELECT lives_ok(
  $$ INSERT INTO public.payment_orders (user_id, match_id, purpose, client_idempotency_key, amount_minor, currency, gateway, gateway_order_id, status)
     VALUES ('33333333-3333-3333-3333-333333333333', 'bbbb6666-6666-6666-6666-666666666666', 'contact_unlock', 'client_key_after_expiry', 19900, 'INR', 'razorpay', 'order_rzp_after_expiry', 'created') $$,
  'New checkout intent succeeds after expired order is marked failed'
);
RESET ROLE;

SELECT * FROM finish();
ROLLBACK;
