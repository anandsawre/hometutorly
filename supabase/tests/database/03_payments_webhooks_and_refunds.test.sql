-- Authored (Not Yet Executed — pending 0001-0007 migrations)
-- Covers: Client idempotency key uniqueness, duplicate active order prevention, unpaid unlock block,
-- amount/currency mismatch rejection, atomic capture+unlock, duplicate webhook idempotency,
-- failed/interrupted webhook recovery, refund over-capture block, and refund.transaction_id immutability.
BEGIN;
SELECT plan(11);

INSERT INTO auth.users (id, email) VALUES
  ('11111111-1111-1111-1111-111111111111', 'parent_a@test.local'),
  ('33333333-3333-3333-3333-333333333333', 'teacher_a@test.local'),
  ('66666666-6666-6666-6666-666666666666', 'admin@test.local')
ON CONFLICT (id) DO NOTHING;

INSERT INTO public.profiles (id, email, full_name, status) VALUES
  ('11111111-1111-1111-1111-111111111111', 'parent_a@test.local', 'Parent A', 'active'),
  ('33333333-3333-3333-3333-333333333333', 'teacher_a@test.local', 'Teacher A', 'active'),
  ('66666666-6666-6666-6666-666666666666', 'admin@test.local', 'Admin', 'active')
ON CONFLICT (id) DO NOTHING;

INSERT INTO public.user_roles (user_id, role) VALUES
  ('11111111-1111-1111-1111-111111111111', 'parent'),
  ('33333333-3333-3333-3333-333333333333', 'teacher'),
  ('66666666-6666-6666-6666-666666666666', 'super_admin');

INSERT INTO public.parent_profiles (user_id) VALUES ('11111111-1111-1111-1111-111111111111');
INSERT INTO public.teacher_profiles (user_id, verification_status) VALUES ('33333333-3333-3333-3333-333333333333', 'approved');
INSERT INTO public.parent_addresses (id, parent_id, address_line_1, city, state, postal_code, latitude, longitude) VALUES
  ('a1111111-1111-1111-1111-111111111111', '11111111-1111-1111-1111-111111111111', '101 A St', 'Delhi', 'DL', '110001', 28.6139, 77.2090);

INSERT INTO public.tuition_requirements (id, parent_id, address_id, student_grade, status) VALUES
  ('aaaa1111-1111-1111-1111-111111111111', '11111111-1111-1111-1111-111111111111', 'a1111111-1111-1111-1111-111111111111', 'Grade 10', 'open');

INSERT INTO public.matches (id, requirement_id, parent_id, teacher_id, status) VALUES
  ('bbbb1111-1111-1111-1111-111111111111', 'aaaa1111-1111-1111-1111-111111111111', '11111111-1111-1111-1111-111111111111', '33333333-3333-3333-3333-333333333333', 'parent_interested');

-- Use a second requirement for second match so uq_matches_req_teacher is respected
INSERT INTO public.tuition_requirements (id, parent_id, address_id, student_grade, status) VALUES
  ('aaaa2222-2222-2222-2222-222222222222', '11111111-1111-1111-1111-111111111111', 'a1111111-1111-1111-1111-111111111111', 'Grade 11', 'open');
INSERT INTO public.matches (id, requirement_id, parent_id, teacher_id, status) VALUES
  ('bbbb3333-3333-3333-3333-333333333333', 'aaaa2222-2222-2222-2222-222222222222', '11111111-1111-1111-1111-111111111111', '33333333-3333-3333-3333-333333333333', 'parent_interested');

INSERT INTO public.payment_orders (id, user_id, match_id, purpose, client_idempotency_key, amount_minor, currency, gateway, gateway_order_id, status) VALUES
  ('dddd1111-1111-1111-1111-111111111111', '33333333-3333-3333-3333-333333333333', 'bbbb1111-1111-1111-1111-111111111111', 'contact_unlock', 'client_key_1', 19900, 'INR', 'razorpay', 'order_rzp_1', 'created'),
  ('dddd2222-2222-2222-2222-222222222222', '33333333-3333-3333-3333-333333333333', 'bbbb3333-3333-3333-3333-333333333333', 'contact_unlock', 'client_key_2', 19900, 'INR', 'razorpay', 'order_rzp_2', 'captured');

INSERT INTO public.payment_transactions (id, order_id, gateway_payment_id, amount_minor, status) VALUES
  ('eeee2222-2222-2222-2222-222222222222', 'dddd2222-2222-2222-2222-222222222222', 'pay_rzp_existing', 19900, 'captured');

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

-- 3. Unpaid payment_order cannot authorize teacher_unlocks
SELECT throws_ok(
  $$ INSERT INTO public.teacher_unlocks (match_id, teacher_id, payment_order_id, purpose)
     VALUES ('bbbb1111-1111-1111-1111-111111111111', '33333333-3333-3333-3333-333333333333', 'dddd1111-1111-1111-1111-111111111111', 'contact_unlock') $$,
  NULL,
  NULL,
  'Unpaid payment order must not authorize contact unlock'
);

-- 4. Mismatched captured amount in webhook is rejected
SELECT throws_ok(
  $$ SELECT public.process_razorpay_capture_webhook('razorpay', 'evt_wrong_amt', 'payment.captured', 'order_rzp_1', 'pay_rzp_1', 100, 'INR', '{}'::jsonb) $$,
  NULL,
  NULL,
  'Webhook with mismatched captured amount must be rejected'
);

-- 5. Mismatched currency in webhook is rejected
SELECT throws_ok(
  $$ SELECT public.process_razorpay_capture_webhook('razorpay', 'evt_wrong_curr', 'payment.captured', 'order_rzp_1', 'pay_rzp_1', 19900, 'USD', '{}'::jsonb) $$,
  NULL,
  NULL,
  'Webhook with non-INR currency must be rejected'
);

-- 6. Valid webhook atomically captures order and creates teacher_unlocks
SELECT lives_ok(
  $$ SELECT public.process_razorpay_capture_webhook('razorpay', 'evt_valid_1', 'payment.captured', 'order_rzp_1', 'pay_rzp_1', 19900, 'INR', '{}'::jsonb) $$,
  'Valid webhook capture succeeds atomically'
);

-- 7. Duplicate webhook event_id returns duplicate_ignored
SELECT is(
  (SELECT public.process_razorpay_capture_webhook('razorpay', 'evt_valid_1', 'payment.captured', 'order_rzp_1', 'pay_rzp_1', 19900, 'INR', '{}'::jsonb)),
  'duplicate_ignored',
  'Duplicate webhook event_id must return duplicate_ignored'
);

-- 8. Interrupted/failed webhook (processed_at IS NULL) can be replayed safely
INSERT INTO public.payment_webhooks (gateway, event_id, event_type, payload, status, processed_at)
VALUES ('razorpay', 'evt_interrupted_1', 'order.paid', '{}'::jsonb, 'failed', NULL);
SELECT lives_ok(
  $$ SELECT public.process_razorpay_capture_webhook('razorpay', 'evt_interrupted_1', 'order.paid', 'order_rzp_1', 'pay_rzp_1', 19900, 'INR', '{}'::jsonb) $$,
  'Interrupted webhook with processed_at IS NULL can be recovered cleanly'
);

-- 9. teacher_unlocks is immutable (DELETE rejected)
SELECT throws_ok(
  $$ DELETE FROM public.teacher_unlocks WHERE match_id = 'bbbb1111-1111-1111-1111-111111111111' $$,
  NULL,
  NULL,
  'teacher_unlocks must be immutable against DELETE'
);

-- 10. Refund exceeding remaining captured balance (19900 - 5000 = 14900) is rejected
SELECT throws_ok(
  $$ INSERT INTO public.refunds (transaction_id, requested_by, amount_minor, reason, status)
     VALUES ('eeee2222-2222-2222-2222-222222222222', '66666666-6666-6666-6666-666666666666', 15000, 'Over-refund', 'requested') $$,
  '23514',
  NULL,
  'Refund exceeding remaining captured balance must be rejected'
);

-- 11. Changing refunds.transaction_id to a distinct UUID is rejected (immutable)
SELECT throws_ok(
  $$ UPDATE public.refunds SET transaction_id = 'eeee1111-1111-1111-1111-111111111111'
     WHERE id = '99991111-1111-1111-1111-111111111111' $$,
  '23514',
  NULL,
  'refunds.transaction_id must be immutable on UPDATE'
);

SELECT * FROM finish();
ROLLBACK;
