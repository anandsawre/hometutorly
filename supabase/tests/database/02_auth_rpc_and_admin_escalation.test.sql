-- Authored (Not Yet Executed — pending 0001-0007 migrations)
-- Covers: Unauthorized RPC execution, suspended account blocks, unlocked vs locked contact access,
-- role escalation, limited admin -> super_admin block, and admin permission enforcement.
BEGIN;
SELECT plan(10);

INSERT INTO auth.users (id, email) VALUES
  ('11111111-1111-1111-1111-111111111111', 'parent_a@test.local'),
  ('33333333-3333-3333-3333-333333333333', 'teacher_a@test.local'),
  ('44444444-4444-4444-4444-444444444444', 'teacher_b@test.local'),
  ('55555555-5555-5555-5555-555555555555', 'suspended@test.local'),
  ('66666666-6666-6666-6666-666666666666', 'limited_admin@test.local')
ON CONFLICT (id) DO NOTHING;

INSERT INTO public.profiles (id, email, phone, full_name, status) VALUES
  ('11111111-1111-1111-1111-111111111111', 'parent_a@test.local', '+919800000001', 'Parent A', 'active'),
  ('33333333-3333-3333-3333-333333333333', 'teacher_a@test.local', '+919800000003', 'Teacher A', 'active'),
  ('44444444-4444-4444-4444-444444444444', 'teacher_b@test.local', '+919800000004', 'Teacher B', 'active'),
  ('55555555-5555-5555-5555-555555555555', 'suspended@test.local', '+919800000005', 'Suspended User', 'suspended'),
  ('66666666-6666-6666-6666-666666666666', 'limited_admin@test.local', NULL, 'Limited Admin', 'active')
ON CONFLICT (id) DO NOTHING;

INSERT INTO public.user_roles (user_id, role) VALUES
  ('11111111-1111-1111-1111-111111111111', 'parent'),
  ('33333333-3333-3333-3333-333333333333', 'teacher'),
  ('44444444-4444-4444-4444-444444444444', 'teacher'),
  ('55555555-5555-5555-5555-555555555555', 'teacher'),
  ('66666666-6666-6666-6666-666666666666', 'admin');

INSERT INTO public.parent_profiles (user_id) VALUES ('11111111-1111-1111-1111-111111111111');
INSERT INTO public.teacher_profiles (user_id, verification_status) VALUES
  ('33333333-3333-3333-3333-333333333333', 'pending'),
  ('44444444-4444-4444-4444-444444444444', 'approved'),
  ('55555555-5555-5555-5555-555555555555', 'approved');

INSERT INTO public.teacher_documents (id, teacher_id, document_type, storage_bucket, storage_path, status) VALUES
  ('77771111-1111-1111-1111-111111111111', '33333333-3333-3333-3333-333333333333', 'id_proof', 'teacher-documents', '33333333-3333-3333-3333-333333333333/doc1.pdf', 'pending');

INSERT INTO public.parent_addresses (id, parent_id, address_line_1, city, state, postal_code, latitude, longitude) VALUES
  ('a1111111-1111-1111-1111-111111111111', '11111111-1111-1111-1111-111111111111', '101 A St', 'Delhi', 'DL', '110001', 28.6139, 77.2090);

INSERT INTO public.tuition_requirements (id, parent_id, address_id, student_grade, status) VALUES
  ('aaaa1111-1111-1111-1111-111111111111', '11111111-1111-1111-1111-111111111111', 'a1111111-1111-1111-1111-111111111111', 'Grade 10', 'open');

INSERT INTO public.matches (id, requirement_id, parent_id, teacher_id, status) VALUES
  ('bbbb1111-1111-1111-1111-111111111111', 'aaaa1111-1111-1111-1111-111111111111', '11111111-1111-1111-1111-111111111111', '33333333-3333-3333-3333-333333333333', 'parent_interested'),
  ('bbbb2222-2222-2222-2222-222222222222', 'aaaa1111-1111-1111-1111-111111111111', '11111111-1111-1111-1111-111111111111', '55555555-5555-5555-5555-555555555555', 'contact_unlocked');

INSERT INTO public.payment_orders (id, user_id, match_id, purpose, client_idempotency_key, amount_minor, currency, gateway, status) VALUES
  ('cccc1111-1111-1111-1111-111111111111', '55555555-5555-5555-5555-555555555555', 'bbbb2222-2222-2222-2222-222222222222', 'contact_unlock', 'idem_1', 19900, 'INR', 'razorpay', 'captured'),
  ('cccc2222-2222-2222-2222-222222222222', '33333333-3333-3333-3333-333333333333', 'bbbb1111-1111-1111-1111-111111111111', 'contact_unlock', 'idem_2', 19900, 'INR', 'razorpay', 'captured');

INSERT INTO public.teacher_unlocks (match_id, teacher_id, payment_order_id, purpose) VALUES
  ('bbbb2222-2222-2222-2222-222222222222', '55555555-5555-5555-5555-555555555555', 'cccc1111-1111-1111-1111-111111111111', 'contact_unlock');

-- 1. anon cannot execute get_unlocked_parent_contact
SET LOCAL ROLE anon;
SELECT throws_ok(
  $$ SELECT * FROM public.get_unlocked_parent_contact('bbbb1111-1111-1111-1111-111111111111') $$,
  '42501',
  NULL,
  'anon role must not execute get_unlocked_parent_contact'
);
RESET ROLE;

-- 2. Teacher A cannot access locked contact before teacher_unlocks exists
SET LOCAL ROLE authenticated;
SET LOCAL request.jwt.claim.sub = '33333333-3333-3333-3333-333333333333';
SELECT throws_ok(
  $$ SELECT * FROM public.get_unlocked_parent_contact('bbbb1111-1111-1111-1111-111111111111') $$,
  NULL,
  NULL,
  'Teacher A cannot access locked contact before unlock exists'
);

-- 3. Teacher A CAN access contact after valid unlock is inserted
RESET ROLE;
INSERT INTO public.teacher_unlocks (match_id, teacher_id, payment_order_id, purpose) VALUES
  ('bbbb1111-1111-1111-1111-111111111111', '33333333-3333-3333-3333-333333333333', 'cccc2222-2222-2222-2222-222222222222', 'contact_unlock');
SET LOCAL ROLE authenticated;
SET LOCAL request.jwt.claim.sub = '33333333-3333-3333-3333-333333333333';
SELECT is(
  (SELECT count(*)::int FROM public.get_unlocked_parent_contact('bbbb1111-1111-1111-1111-111111111111')),
  1,
  'Teacher A can access Parent A contact after valid unlock'
);

-- 4. Teacher B cannot access Teacher A unlocked match contact
SET LOCAL request.jwt.claim.sub = '44444444-4444-4444-4444-444444444444';
SELECT throws_ok(
  $$ SELECT * FROM public.get_unlocked_parent_contact('bbbb1111-1111-1111-1111-111111111111') $$,
  NULL,
  NULL,
  'Non-matching Teacher B cannot access Teacher A unlocked contact'
);

-- 5. Suspended user cannot access even their own unlocked contact
SET LOCAL request.jwt.claim.sub = '55555555-5555-5555-5555-555555555555';
SELECT throws_ok(
  $$ SELECT * FROM public.get_unlocked_parent_contact('bbbb2222-2222-2222-2222-222222222222') $$,
  NULL,
  NULL,
  'Suspended user must be denied contact RPC'
);

-- 6. Normal user cannot escalate profiles.status
SELECT throws_ok(
  $$ UPDATE public.profiles SET status = 'active' WHERE id = '55555555-5555-5555-5555-555555555555' $$,
  NULL,
  NULL,
  'Non-admin user cannot modify profiles.status'
);

-- 7. Normal user cannot assign themselves admin role
SET LOCAL request.jwt.claim.sub = '33333333-3333-3333-3333-333333333333';
SELECT throws_ok(
  $$ INSERT INTO public.user_roles (user_id, role) VALUES ('33333333-3333-3333-3333-333333333333', 'admin') $$,
  '42501',
  NULL,
  'Normal user cannot assign admin role'
);

-- 8. Teacher cannot self-approve verification_status
SELECT throws_ok(
  $$ UPDATE public.teacher_profiles SET verification_status = 'approved' WHERE user_id = '33333333-3333-3333-3333-333333333333' $$,
  NULL,
  NULL,
  'Teacher cannot self-approve verification_status'
);

-- 9. Limited admin cannot grant super_admin role
SET LOCAL request.jwt.claim.sub = '66666666-6666-6666-6666-666666666666';
SELECT throws_ok(
  $$ INSERT INTO public.user_roles (user_id, role) VALUES ('66666666-6666-6666-6666-666666666666', 'super_admin') $$,
  '42501',
  NULL,
  'Limited admin cannot become super_admin'
);

-- 10. Limited admin without teachers.verify permission cannot approve existing teacher_documents row
SELECT is_empty(
  $$ UPDATE public.teacher_documents SET status = 'approved'
     WHERE id = '77771111-1111-1111-1111-111111111111' RETURNING id $$,
  'Limited admin without teachers.verify permission cannot approve teacher_documents'
);
RESET ROLE;

SELECT * FROM finish();
ROLLBACK;
