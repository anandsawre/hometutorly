-- V1.6.3 Authored (Not Yet Executed — pending 0001-0007 migrations & local PG 17 stack)
-- Covers: N-03..N-22 plus V1.6.3 defect fixes:
--   - Exact 30-table name array verification (not merely table count)
--   - Schema privilege lockdown across public, auth, storage, extensions
--   - Zero authenticated EXECUTE grants on trigger/auth helper functions
--   - Storage multi-bucket isolation + pending owner cleanup + resolved ticket lock
--     (NOTE: storage.objects.owner vs owner_id requires PG17 runtime verification via INT-09)
--   - Second distinct gateway_payment_id on already-captured order ('second_charge_manual_review')
--   - Cross-order gateway_payment_id reuse rejection ('23514' full rollback)
--   - Duplicate match capture across orders ('duplicate_match_charge_manual_review')
--   - Late capture on failed order ('late_capture_manual_review' + audit alert)
--   - Teacher unlock immutability (UPDATE/DELETE), concurrent refund cap index (uq_refunds_active_tx)
--   - is_contact_unlocked, list_approved_teachers, pending teacher RPC denial
--   - transition_match_status fail-closed C-02 & match_status_history immutability
--   - Permission-scoped admin SELECT boundaries (payments.read, support.manage)
BEGIN;
-- Required on Supabase Cloud so SQL DELETE statements inside this rolled-back test transaction
-- bypass storage.protect_delete() and actually exercise 0007 RLS DELETE policies.
SET LOCAL storage.allow_delete_query = 'true';
SELECT plan(59);

-- Deterministic fixture UUIDs
-- 1111...: Parent A
-- 2222...: Parent B
-- 3333...: Teacher A (approved)
-- 4444...: Teacher B (approved outsider)
-- 5555...: Teacher C (pending verification)
-- aaaa...: Suspended Teacher D (approved but profiles.status = 'suspended')
-- 6666...: Limited Admin (no permissions)
-- 7777...: Support Admin (support.manage)
-- 8888...: Super Admin

INSERT INTO auth.users (
  instance_id, id, aud, role, email, encrypted_password,
  email_confirmed_at, raw_app_meta_data, raw_user_meta_data, created_at, updated_at
) VALUES
  ('00000000-0000-0000-0000-000000000000', '11111111-1111-1111-1111-111111111111', 'authenticated', 'authenticated', 'parent_a@test.local', '', now(), '{"provider":"email","providers":["email"]}'::jsonb, '{}'::jsonb, now(), now()),
  ('00000000-0000-0000-0000-000000000000', '22222222-2222-2222-2222-222222222222', 'authenticated', 'authenticated', 'parent_b@test.local', '', now(), '{"provider":"email","providers":["email"]}'::jsonb, '{}'::jsonb, now(), now()),
  ('00000000-0000-0000-0000-000000000000', '33333333-3333-3333-3333-333333333333', 'authenticated', 'authenticated', 'teacher_a@test.local', '', now(), '{"provider":"email","providers":["email"]}'::jsonb, '{}'::jsonb, now(), now()),
  ('00000000-0000-0000-0000-000000000000', '44444444-4444-4444-4444-444444444444', 'authenticated', 'authenticated', 'teacher_b@test.local', '', now(), '{"provider":"email","providers":["email"]}'::jsonb, '{}'::jsonb, now(), now()),
  ('00000000-0000-0000-0000-000000000000', '55555555-5555-5555-5555-555555555555', 'authenticated', 'authenticated', 'teacher_c_pending@test.local', '', now(), '{"provider":"email","providers":["email"]}'::jsonb, '{}'::jsonb, now(), now()),
  ('00000000-0000-0000-0000-000000000000', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', 'authenticated', 'authenticated', 'teacher_d_susp@test.local', '', now(), '{"provider":"email","providers":["email"]}'::jsonb, '{}'::jsonb, now(), now()),
  ('00000000-0000-0000-0000-000000000000', '66666666-6666-6666-6666-666666666666', 'authenticated', 'authenticated', 'limited_admin@test.local', '', now(), '{"provider":"email","providers":["email"]}'::jsonb, '{}'::jsonb, now(), now()),
  ('00000000-0000-0000-0000-000000000000', '77777777-7777-7777-7777-777777777777', 'authenticated', 'authenticated', 'support_admin@test.local', '', now(), '{"provider":"email","providers":["email"]}'::jsonb, '{}'::jsonb, now(), now()),
  ('00000000-0000-0000-0000-000000000000', '88888888-8888-8888-8888-888888888888', 'authenticated', 'authenticated', 'super_admin@test.local', '', now(), '{"provider":"email","providers":["email"]}'::jsonb, '{}'::jsonb, now(), now())
ON CONFLICT (id) DO NOTHING;

INSERT INTO public.profiles (id, email, phone, full_name, status) VALUES
  ('11111111-1111-1111-1111-111111111111', 'parent_a@test.local', '+919800000001', 'Parent A', 'active'),
  ('22222222-2222-2222-2222-222222222222', 'parent_b@test.local', '+919800000002', 'Parent B', 'active'),
  ('33333333-3333-3333-3333-333333333333', 'teacher_a@test.local', '+919800000003', 'Teacher A', 'active'),
  ('44444444-4444-4444-4444-444444444444', 'teacher_b@test.local', '+919800000004', 'Teacher B', 'active'),
  ('55555555-5555-5555-5555-555555555555', 'teacher_c_pending@test.local', '+919800000005', 'Teacher C Pending', 'active'),
  ('aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', 'teacher_d_susp@test.local', '+919800000006', 'Teacher D Suspended', 'suspended'),
  ('66666666-6666-6666-6666-666666666666', 'limited_admin@test.local', NULL, 'Limited Admin', 'active'),
  ('77777777-7777-7777-7777-777777777777', 'support_admin@test.local', NULL, 'Support Admin', 'active'),
  ('88888888-8888-8888-8888-888888888888', 'super_admin@test.local', NULL, 'Super Admin', 'active')
ON CONFLICT (id) DO UPDATE SET
  email = EXCLUDED.email,
  phone = EXCLUDED.phone,
  full_name = EXCLUDED.full_name,
  status = EXCLUDED.status;

INSERT INTO public.user_roles (user_id, role) VALUES
  ('11111111-1111-1111-1111-111111111111', 'parent'),
  ('22222222-2222-2222-2222-222222222222', 'parent'),
  ('33333333-3333-3333-3333-333333333333', 'teacher'),
  ('44444444-4444-4444-4444-444444444444', 'teacher'),
  ('55555555-5555-5555-5555-555555555555', 'teacher'),
  ('aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', 'teacher'),
  ('66666666-6666-6666-6666-666666666666', 'admin'),
  ('77777777-7777-7777-7777-777777777777', 'admin'),
  ('88888888-8888-8888-8888-888888888888', 'super_admin');

INSERT INTO public.admin_permissions (user_id, permission_key, granted_by) VALUES
  ('77777777-7777-7777-7777-777777777777', 'support.manage', '88888888-8888-8888-8888-888888888888');

INSERT INTO public.parent_profiles (user_id) VALUES
  ('11111111-1111-1111-1111-111111111111'),
  ('22222222-2222-2222-2222-222222222222');

INSERT INTO public.teacher_profiles (user_id, verification_status) VALUES
  ('33333333-3333-3333-3333-333333333333', 'approved'),
  ('44444444-4444-4444-4444-444444444444', 'approved'),
  ('55555555-5555-5555-5555-555555555555', 'pending'),
  ('aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', 'approved');

INSERT INTO public.parent_addresses (id, parent_id, address_line_1, city, state, postal_code, latitude, longitude) VALUES
  ('a1111111-1111-1111-1111-111111111111', '11111111-1111-1111-1111-111111111111', '101 A St', 'Delhi', 'DL', '110001', 28.6139, 77.2090);

INSERT INTO public.tuition_requirements (id, parent_id, address_id, student_grade, status) VALUES
  ('aaaa1111-1111-1111-1111-111111111111', '11111111-1111-1111-1111-111111111111', 'a1111111-1111-1111-1111-111111111111', 'Grade 10', 'open'),
  ('aaaa1313-1313-1313-1313-131313131313', '11111111-1111-1111-1111-111111111111', 'a1111111-1111-1111-1111-111111111111', 'Grade 11', 'open'),
  ('aaaa1414-1414-1414-1414-141414141414', '11111111-1111-1111-1111-111111111111', 'a1111111-1111-1111-1111-111111111111', 'Grade 12', 'open'),
  ('aaaa2626-2626-2626-2626-262626262626', '11111111-1111-1111-1111-111111111111', 'a1111111-1111-1111-1111-111111111111', 'Grade 9', 'open');

INSERT INTO public.matches (id, requirement_id, parent_id, teacher_id, status) VALUES
  ('bbbb1111-1111-1111-1111-111111111111', 'aaaa1111-1111-1111-1111-111111111111', '11111111-1111-1111-1111-111111111111', '33333333-3333-3333-3333-333333333333', 'parent_interested'),
  ('bbbb1313-1313-1313-1313-131313131313', 'aaaa1313-1313-1313-1313-131313131313', '11111111-1111-1111-1111-111111111111', '33333333-3333-3333-3333-333333333333', 'parent_interested'),
  ('bbbb1414-1414-1414-1414-141414141414', 'aaaa1414-1414-1414-1414-141414141414', '11111111-1111-1111-1111-111111111111', '33333333-3333-3333-3333-333333333333', 'parent_interested'),
  ('bbbb2626-2626-2626-2626-262626262626', 'aaaa2626-2626-2626-2626-262626262626', '11111111-1111-1111-1111-111111111111', '55555555-5555-5555-5555-555555555555', 'parent_interested');

INSERT INTO public.payment_orders (id, user_id, match_id, purpose, client_idempotency_key, amount_minor, currency, gateway, gateway_order_id, status, expires_at) VALUES
  ('dddd1111-1111-1111-1111-111111111111', '33333333-3333-3333-3333-333333333333', 'bbbb1111-1111-1111-1111-111111111111', 'contact_unlock', 'k_n03', 19900, 'INR', 'razorpay', 'order_n03_primary', 'created', now() + interval '30 minutes'),
  ('dddd1313-1313-1313-1313-131313131313', '33333333-3333-3333-3333-333333333333', 'bbbb1313-1313-1313-1313-131313131313', 'contact_unlock', 'k_n13', 19900, 'INR', 'razorpay', 'order_n13_other', 'created', now() + interval '30 minutes'),
  ('dddd1414-1414-1414-1414-141414141414', '33333333-3333-3333-3333-333333333333', 'bbbb1414-1414-1414-1414-141414141414', 'contact_unlock', 'k_n14', 19900, 'INR', 'razorpay', 'order_n14_failed', 'failed', now() - interval '10 minutes'),
  ('dddd2626-2626-2626-2626-262626262626', '55555555-5555-5555-5555-555555555555', 'bbbb2626-2626-2626-2626-262626262626', 'contact_unlock', 'k_n26', 19900, 'INR', 'razorpay', 'order_n26_pending_teacher', 'captured', now() + interval '30 minutes');

INSERT INTO public.teacher_unlocks (match_id, teacher_id, payment_order_id, purpose) VALUES
  ('bbbb2626-2626-2626-2626-262626262626', '55555555-5555-5555-5555-555555555555', 'dddd2626-2626-2626-2626-262626262626', 'contact_unlock');

INSERT INTO public.payment_webhooks (gateway, event_id, event_type, payload, status, processed_at) VALUES
  ('razorpay', 'evt_n04_retry', 'order.paid', '{}'::jsonb, 'failed', NULL);

INSERT INTO public.support_tickets (id, user_id, subject, description, status) VALUES
  ('f1111111-1111-1111-1111-111111111111', '11111111-1111-1111-1111-111111111111', 'Resolved Issue', 'Ticket body', 'resolved');

INSERT INTO storage.buckets (id, name, public, file_size_limit, allowed_mime_types) VALUES
  ('profile-avatars', 'profile-avatars', false, 2097152, ARRAY['image/jpeg','image/png','image/webp']),
  ('teacher-documents', 'teacher-documents', false, 5242880, ARRAY['application/pdf','image/jpeg','image/png']),
  ('qualification-certificates', 'qualification-certificates', false, 5242880, ARRAY['application/pdf','image/jpeg','image/png']),
  ('support-attachments', 'support-attachments', false, 5242880, ARRAY['image/jpeg','image/png','image/webp','application/pdf'])
ON CONFLICT (id) DO NOTHING;

INSERT INTO storage.objects (bucket_id, name, owner, metadata) VALUES
  ('teacher-documents', '33333333-3333-3333-3333-333333333333/pending_doc.pdf', '33333333-3333-3333-3333-333333333333', '{"mimetype":"application/pdf"}'::jsonb),
  ('profile-avatars', '33333333-3333-3333-3333-333333333333/avatar.png', '33333333-3333-3333-3333-333333333333', '{"mimetype":"image/png"}'::jsonb),
  ('qualification-certificates', '33333333-3333-3333-3333-333333333333/cert.pdf', '33333333-3333-3333-3333-333333333333', '{"mimetype":"application/pdf"}'::jsonb),
  ('support-attachments', '11111111-1111-1111-1111-111111111111/f1111111-1111-1111-1111-111111111111/att.png', '11111111-1111-1111-1111-111111111111', '{"mimetype":"image/png"}'::jsonb);

INSERT INTO public.teacher_documents (id, teacher_id, document_type, storage_bucket, storage_path, status) VALUES
  ('77773333-3333-3333-3333-333333333333', '33333333-3333-3333-3333-333333333333', 'id_proof', 'teacher-documents', '33333333-3333-3333-3333-333333333333/pending_doc.pdf', 'pending');

-- Execute N-03a..N-04 setup capture
SET LOCAL ROLE service_role;
SELECT public.process_razorpay_capture_webhook(
  'razorpay', 'evt_n03_primary', 'payment.captured',
  'order_n03_primary', 'pay_n03_primary', 19900, 'INR', '{}'::jsonb
) AS _n03_result;
RESET ROLE;

-- 1. N-03a: payment_orders transitions to captured
SELECT is(
  (SELECT status::text FROM public.payment_orders WHERE id = 'dddd1111-1111-1111-1111-111111111111'),
  'captured',
  'N-03a: payment_orders status transitions to captured after valid webhook'
);

-- 2. N-03b: matches transitions to contact_unlocked
SELECT is(
  (SELECT status::text FROM public.matches WHERE id = 'bbbb1111-1111-1111-1111-111111111111'),
  'contact_unlocked',
  'N-03b: matches status transitions to contact_unlocked after valid capture'
);

-- 3. N-03c: match_status_history records contact_unlocked transition
SELECT is(
  (SELECT count(*)::int FROM public.match_status_history
   WHERE match_id = 'bbbb1111-1111-1111-1111-111111111111' AND to_status = 'contact_unlocked'),
  1,
  'N-03c: match_status_history logs contact_unlocked transition'
);

-- 4. N-04: Failed webhook replay updates status and processed_at
SET LOCAL ROLE service_role;
SELECT public.process_razorpay_capture_webhook(
  'razorpay', 'evt_n04_retry', 'order.paid',
  'order_n03_primary', 'pay_n03_primary', 19900, 'INR', '{}'::jsonb
) AS _n04_result;
RESET ROLE;
SELECT is(
  (SELECT (status = 'processed' AND processed_at IS NOT NULL)
   FROM public.payment_webhooks
   WHERE gateway = 'razorpay' AND event_id = 'evt_n04_retry'),
  true,
  'N-04: Replayed failed webhook updates status to processed and sets processed_at'
);

-- 5. N-05: Super admin permission grant populates exact action and metadata in admin_audit_logs
SET LOCAL ROLE authenticated;
SET LOCAL request.jwt.claim.role = 'authenticated';
SET LOCAL request.jwt.claim.sub = '88888888-8888-8888-8888-888888888888';
INSERT INTO public.admin_permissions (user_id, permission_key, granted_by)
VALUES ('66666666-6666-6666-6666-666666666666', 'payments.read', '88888888-8888-8888-8888-888888888888');
RESET ROLE;
SELECT is(
  (SELECT count(*)::int FROM public.admin_audit_logs
   WHERE actor_id = '88888888-8888-8888-8888-888888888888'
     AND target_table = 'admin_permissions'
     AND metadata->>'permission_key' = 'payments.read'),
  1,
  'N-05: Super admin grant records actor_id and metadata permission_key in admin_audit_logs'
);
DELETE FROM public.admin_permissions
WHERE user_id = '66666666-6666-6666-6666-666666666666' AND permission_key = 'payments.read';

-- 6. N-06a: anon lacks CREATE on public, auth, storage, extensions
SELECT is(
  (SELECT NOT has_schema_privilege('anon', 'public', 'CREATE')
      AND NOT has_schema_privilege('anon', 'auth', 'CREATE')
      AND NOT has_schema_privilege('anon', 'storage', 'CREATE')
      AND NOT has_schema_privilege('anon', 'extensions', 'CREATE')),
  true,
  'N-06a: anon lacks CREATE privilege across public, auth, storage, extensions'
);

-- 7. N-06b: authenticated lacks CREATE on public, auth, storage, extensions
SELECT is(
  (SELECT NOT has_schema_privilege('authenticated', 'public', 'CREATE')
      AND NOT has_schema_privilege('authenticated', 'auth', 'CREATE')
      AND NOT has_schema_privilege('authenticated', 'storage', 'CREATE')
      AND NOT has_schema_privilege('authenticated', 'extensions', 'CREATE')),
  true,
  'N-06b: authenticated lacks CREATE privilege across public, auth, storage, extensions'
);

-- 8. N-07: authenticated holds zero EXECUTE grants on trigger functions or handle_new_user
SELECT is(
  (SELECT count(*)::int
   FROM pg_proc p
   JOIN pg_namespace n ON n.oid = p.pronamespace
   WHERE n.nspname = 'public'
     AND (p.proname LIKE 'trg_%' OR p.proname = 'handle_new_user')
     AND has_function_privilege('authenticated', p.oid, 'EXECUTE')),
  0,
  'N-07: authenticated holds zero EXECUTE privileges on trigger functions'
);

-- 9. N-08: Parent-only user denied INSERT into teacher-documents (42501)
SET LOCAL ROLE authenticated;
SET LOCAL request.jwt.claim.role = 'authenticated';
SET LOCAL request.jwt.claim.sub = '11111111-1111-1111-1111-111111111111';
SELECT throws_ok(
  $$ INSERT INTO storage.objects (bucket_id, name, owner, metadata)
     VALUES ('teacher-documents', '11111111-1111-1111-1111-111111111111/doc.pdf', '11111111-1111-1111-1111-111111111111', '{"mimetype":"application/pdf"}'::jsonb) $$,
  '42501',
  NULL,
  'N-08: Parent-only user cannot upload into teacher-documents'
);

-- 10 & 11. N-09a & N-09b: Teacher A CAN UPDATE and DELETE own pending document object
SET LOCAL request.jwt.claim.sub = '33333333-3333-3333-3333-333333333333';
SELECT lives_ok(
  $$ UPDATE storage.objects SET metadata = '{"mimetype":"application/pdf","v":2}'::jsonb
     WHERE bucket_id = 'teacher-documents' AND name = '33333333-3333-3333-3333-333333333333/pending_doc.pdf' $$,
  'N-09a: Teacher can UPDATE own pending document object in storage.objects'
);
SELECT lives_ok(
  $$ DELETE FROM storage.objects
     WHERE bucket_id = 'teacher-documents' AND name = '33333333-3333-3333-3333-333333333333/pending_doc.pdf' $$,
  'N-09b: Teacher can DELETE own pending document object in storage.objects'
);

-- 12. N-10a: Cross-user SELECT denied on profile-avatars
SET LOCAL request.jwt.claim.sub = '44444444-4444-4444-4444-444444444444';
SELECT is_empty(
  $$ SELECT name FROM storage.objects
     WHERE bucket_id = 'profile-avatars' AND name = '33333333-3333-3333-3333-333333333333/avatar.png' $$,
  'N-10a: Another user cannot SELECT private profile-avatars object'
);

-- 13. N-10b: Cross-user SELECT denied on qualification-certificates
SELECT is_empty(
  $$ SELECT name FROM storage.objects
     WHERE bucket_id = 'qualification-certificates' AND name = '33333333-3333-3333-3333-333333333333/cert.pdf' $$,
  'N-10b: Another user cannot SELECT private qualification-certificates object'
);

-- 14. N-10c: Owner cannot DELETE support-attachments on resolved ticket
SET LOCAL request.jwt.claim.sub = '11111111-1111-1111-1111-111111111111';
SELECT is_empty(
  $$ DELETE FROM storage.objects
     WHERE bucket_id = 'support-attachments' AND name = '11111111-1111-1111-1111-111111111111/f1111111-1111-1111-1111-111111111111/att.png'
     RETURNING id $$,
  'N-10c: Owner cannot DELETE support-attachments on resolved ticket'
);

-- 15. N-11: Limited admin denied DELETE on user_roles
SET LOCAL request.jwt.claim.sub = '66666666-6666-6666-6666-666666666666';
SELECT is_empty(
  $$ DELETE FROM public.user_roles WHERE user_id = '33333333-3333-3333-3333-333333333333' RETURNING id $$,
  'N-11: Limited admin cannot DELETE user_roles rows'
);

-- 16. N-12: Limited admin denied UPDATE on admin_permissions
SELECT is_empty(
  $$ UPDATE public.admin_permissions SET permission_key = 'payments.refund'
     WHERE user_id = '77777777-7777-7777-7777-777777777777' RETURNING id $$,
  'N-12: Limited admin cannot UPDATE admin_permissions rows'
);
RESET ROLE;

-- 17, 18, 19. N-13a/b/c: Cross-order gateway_payment_id reuse throws 23514 and leaves second order uncaptured
SET LOCAL ROLE service_role;
SELECT throws_ok(
  $$ SELECT public.process_razorpay_capture_webhook('razorpay', 'evt_n13_reuse', 'payment.captured', 'order_n13_other', 'pay_n03_primary', 19900, 'INR', '{}'::jsonb) $$,
  '23514',
  NULL,
  'N-13a: Cross-order gateway_payment_id reuse must be rejected with 23514'
);
SELECT is(
  (SELECT status::text FROM public.payment_orders WHERE id = 'dddd1313-1313-1313-1313-131313131313'),
  'created',
  'N-13b: Order rejected for gateway_payment_id reuse stays created'
);
SELECT is(
  (SELECT count(*)::int FROM public.teacher_unlocks WHERE match_id = 'bbbb1313-1313-1313-1313-131313131313'),
  0,
  'N-13c: Order rejected for gateway_payment_id reuse creates zero unlocks'
);

-- 20..25. N-14a..f: Late capture on failed order
SELECT is(
  (SELECT public.process_razorpay_capture_webhook('razorpay', 'evt_n14_late', 'payment.captured', 'order_n14_failed', 'pay_n14_late', 19900, 'INR', '{}'::jsonb)),
  'late_capture_manual_review',
  'N-14a: Late capture on failed order returns late_capture_manual_review'
);
SELECT is(
  (SELECT status::text FROM public.payment_orders WHERE id = 'dddd1414-1414-1414-1414-141414141414'),
  'failed',
  'N-14b: Late-captured order keeps status failed'
);
SELECT is(
  (SELECT status::text FROM public.matches WHERE id = 'bbbb1414-1414-1414-1414-141414141414'),
  'parent_interested',
  'N-14c: Late-captured match does NOT unlock or change status'
);
SELECT is(
  (SELECT count(*)::int FROM public.teacher_unlocks WHERE match_id = 'bbbb1414-1414-1414-1414-141414141414'),
  0,
  'N-14d: Late capture creates zero teacher_unlocks rows'
);
SELECT is(
  (SELECT reconciliation_flag FROM public.payment_transactions WHERE gateway_payment_id = 'pay_n14_late'),
  'late_capture',
  'N-14e: Late capture transaction records reconciliation_flag = late_capture'
);
SELECT is(
  (SELECT count(*)::int FROM public.admin_audit_logs
   WHERE target_table = 'payment_transactions'
     AND metadata->>'reconciliation_flag' = 'late_capture'),
  1,
  'N-14f: Late capture triggers admin_audit_logs manual-review alert'
);

-- 26. N-15: teacher_unlocks immutable on UPDATE (42501)
SELECT throws_ok(
  $$ UPDATE public.teacher_unlocks SET teacher_id = '44444444-4444-4444-4444-444444444444'
     WHERE match_id = 'bbbb1111-1111-1111-1111-111111111111' $$,
  '42501',
  NULL,
  'N-15: teacher_unlocks must be immutable against UPDATE'
);

-- 27. N-16: Second active requested refund on same transaction blocked by uq_refunds_active_tx (23505)
INSERT INTO public.refunds (transaction_id, requested_by, amount_minor, reason, status)
VALUES (
  (SELECT id FROM public.payment_transactions WHERE gateway_payment_id = 'pay_n03_primary'),
  '88888888-8888-8888-8888-888888888888', 5000, 'First active request', 'requested'
);
SELECT throws_ok(
  $$ INSERT INTO public.refunds (transaction_id, requested_by, amount_minor, reason, status)
     VALUES (
       (SELECT id FROM public.payment_transactions WHERE gateway_payment_id = 'pay_n03_primary'),
       '88888888-8888-8888-8888-888888888888', 5000, 'Concurrent active request', 'requested'
     ) $$,
  '23505',
  NULL,
  'N-16: Second active refund on same transaction blocked by uq_refunds_active_tx'
);

-- 28 & 29. N-17a & N-17b: Unknown gateway_order_id and unsupported event_type rejected (23514)
SELECT throws_ok(
  $$ SELECT public.process_razorpay_capture_webhook('razorpay', 'evt_n17_unk', 'payment.captured', 'order_unknown_999', 'pay_unk_999', 19900, 'INR', '{}'::jsonb) $$,
  '23514',
  NULL,
  'N-17a: Unknown gateway_order_id rejected with 23514'
);
SELECT throws_ok(
  $$ SELECT public.process_razorpay_capture_webhook('razorpay', 'evt_n17_type', 'payment.failed', 'order_n03_primary', 'pay_n17_type', 19900, 'INR', '{}'::jsonb) $$,
  '23514',
  NULL,
  'N-17b: Unsupported event_type rejected with 23514'
);
RESET ROLE;

-- 30 & 31. N-18a & N-18b: authenticated denied UPDATE on payment_orders and DELETE on refunds
SET LOCAL ROLE authenticated;
SET LOCAL request.jwt.claim.role = 'authenticated';
SET LOCAL request.jwt.claim.sub = '33333333-3333-3333-3333-333333333333';
SELECT throws_ok(
  $$ UPDATE public.payment_orders SET status = 'captured' WHERE id = 'dddd1313-1313-1313-1313-131313131313' $$,
  '42501',
  NULL,
  'N-18a: authenticated cannot UPDATE payment_orders'
);
SELECT throws_ok(
  $$ DELETE FROM public.refunds WHERE reason = 'First active request' $$,
  '42501',
  NULL,
  'N-18b: authenticated cannot DELETE refunds'
);
RESET ROLE;

-- 32, 33, 34. N-19a/b/c: is_contact_unlocked(uuid) boundaries
SET LOCAL ROLE anon;
SELECT throws_ok(
  $$ SELECT public.is_contact_unlocked('bbbb1111-1111-1111-1111-111111111111') $$,
  '42501',
  NULL,
  'N-19a: anon denied EXECUTE on is_contact_unlocked'
);
RESET ROLE;
SET LOCAL ROLE authenticated;
SET LOCAL request.jwt.claim.role = 'authenticated';
SET LOCAL request.jwt.claim.sub = '44444444-4444-4444-4444-444444444444';
SELECT is(
  public.is_contact_unlocked('bbbb1111-1111-1111-1111-111111111111'),
  false,
  'N-19b: is_contact_unlocked returns false for non-participant teacher'
);
SET LOCAL request.jwt.claim.sub = '33333333-3333-3333-3333-333333333333';
SELECT is(
  public.is_contact_unlocked('bbbb1111-1111-1111-1111-111111111111'),
  true,
  'N-19c: is_contact_unlocked returns true for unlocked teacher participant'
);
RESET ROLE;

-- 35, 36, 37. N-20a/b/c: list_approved_teachers(...)
SET LOCAL ROLE anon;
SELECT throws_ok(
  $$ SELECT * FROM public.list_approved_teachers(p_limit => 10) $$,
  '42501',
  NULL,
  'N-20a: anon denied EXECUTE on list_approved_teachers'
);
RESET ROLE;
SET LOCAL ROLE authenticated;
SET LOCAL request.jwt.claim.role = 'authenticated';
SET LOCAL request.jwt.claim.sub = '11111111-1111-1111-1111-111111111111';
SELECT throws_ok(
  $$ SELECT * FROM public.list_approved_teachers(p_limit => 51) $$,
  '22023',
  NULL,
  'N-20b: list_approved_teachers rejects p_limit > 50 with 22023'
);
SELECT is(
  (SELECT count(*)::int FROM public.list_approved_teachers(p_limit => 50)
   WHERE teacher_id IN ('55555555-5555-5555-5555-555555555555', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa')),
  0,
  'N-20c: list_approved_teachers excludes pending and suspended teachers'
);

-- 38, 39, 40. N-21a/b/c: transition_match_status & trg_matches_verify_unlock
SET LOCAL request.jwt.claim.sub = '33333333-3333-3333-3333-333333333333';
SELECT throws_ok(
  $$ SELECT public.transition_match_status('bbbb1313-1313-1313-1313-131313131313', 'contact_unlocked', NULL) $$,
  '42501',
  NULL,
  'N-21a: Client cannot transition match directly to contact_unlocked'
);
SELECT throws_ok(
  $$ SELECT public.transition_match_status('bbbb1313-1313-1313-1313-131313131313', 'teacher_accepted', NULL) $$,
  '42501',
  NULL,
  'N-21b: Unapproved C-02 participant match transitions fail closed with 42501'
);
RESET ROLE;
SELECT throws_ok(
  $$ UPDATE public.matches SET status = 'contact_unlocked' WHERE id = 'bbbb1313-1313-1313-1313-131313131313' $$,
  '23514',
  NULL,
  'N-21c: Direct UPDATE of matches to contact_unlocked without teacher_unlocks throws 23514'
);

-- 41, 42, 43. N-22a/b/c: match_status_history immutability & profiles.active_user_role validation
SET LOCAL ROLE service_role;
SELECT throws_ok(
  $$ DELETE FROM public.match_status_history WHERE match_id = 'bbbb1111-1111-1111-1111-111111111111' $$,
  '42501',
  NULL,
  'N-22a: match_status_history cannot be deleted even by service_role'
);
RESET ROLE;
SET LOCAL ROLE authenticated;
SET LOCAL request.jwt.claim.role = 'authenticated';
SET LOCAL request.jwt.claim.sub = '11111111-1111-1111-1111-111111111111';
SELECT throws_ok(
  $$ UPDATE public.profiles SET active_user_role = 'admin' WHERE id = '11111111-1111-1111-1111-111111111111' $$,
  '23514',
  NULL,
  'N-22b: profiles.active_user_role rejects non-user-app admin role (23514)'
);
SELECT throws_ok(
  $$ UPDATE public.profiles SET active_user_role = 'teacher' WHERE id = '11111111-1111-1111-1111-111111111111' $$,
  '42501',
  NULL,
  'N-22c: Parent-only user cannot set active_user_role to unheld teacher role (42501)'
);
RESET ROLE;

-- ============================================================================
-- NEW V1.6.3 DEFECT FIX TESTS (N-23 .. N-29)
-- ============================================================================

-- 44. N-23 (V1.6.3 A1): Same order + SAME gateway_payment_id returns already_captured
SET LOCAL ROLE service_role;
SELECT is(
  (SELECT public.process_razorpay_capture_webhook('razorpay', 'evt_n23_same_pay', 'order.paid', 'order_n03_primary', 'pay_n03_primary', 19900, 'INR', '{}'::jsonb)),
  'already_captured',
  'N-23: Re-delivery of SAME gateway_payment_id on captured order returns already_captured'
);

-- 45..48. N-24a..d (V1.6.3 A1): Same order + SECOND DISTINCT gateway_payment_id triggers manual review, never second unlock
SELECT is(
  (SELECT public.process_razorpay_capture_webhook('razorpay', 'evt_n24_second_pay', 'payment.captured', 'order_n03_primary', 'pay_n24_second', 19900, 'INR', '{}'::jsonb)),
  'second_charge_manual_review',
  'N-24a: Second DISTINCT gateway_payment_id on captured order returns second_charge_manual_review'
);
SELECT is(
  (SELECT reconciliation_flag FROM public.payment_transactions WHERE gateway_payment_id = 'pay_n24_second'),
  'second_charge',
  'N-24b: Second charge transaction records reconciliation_flag = second_charge'
);
SELECT is(
  (SELECT count(*)::int FROM public.admin_audit_logs
   WHERE target_table = 'payment_transactions'
     AND metadata->>'reconciliation_flag' = 'second_charge'),
  1,
  'N-24c: Second charge triggers admin_audit_logs manual-review entry'
);
SELECT is(
  (SELECT count(*)::int FROM public.teacher_unlocks WHERE match_id = 'bbbb1111-1111-1111-1111-111111111111'),
  1,
  'N-24d: Second distinct charge creates zero additional teacher_unlocks'
);

-- 49 & 50. N-25a/b (V1.6.3 A3): Second order arriving for match already unlocked by another order
INSERT INTO public.payment_orders (id, user_id, match_id, purpose, client_idempotency_key, amount_minor, currency, gateway, gateway_order_id, status, expires_at)
VALUES ('dddd2525-2525-2525-2525-252525252525', '33333333-3333-3333-3333-333333333333', 'bbbb1111-1111-1111-1111-111111111111', 'contact_unlock', 'k_n25_dup_order', 19900, 'INR', 'razorpay', 'order_n25_dup_match', 'created', now() + interval '30 minutes');
SELECT is(
  (SELECT public.process_razorpay_capture_webhook('razorpay', 'evt_n25_dup_match', 'payment.captured', 'order_n25_dup_match', 'pay_n25_dup', 19900, 'INR', '{}'::jsonb)),
  'duplicate_match_charge_manual_review',
  'N-25a: Second order captured on already-unlocked match returns duplicate_match_charge_manual_review'
);
SELECT is(
  (SELECT status::text FROM public.payment_orders WHERE id = 'dddd2525-2525-2525-2525-252525252525'),
  'failed',
  'N-25b: Duplicate-match order is transitioned to failed while preserving payment_transactions evidence'
);
RESET ROLE;

-- 51. N-25c: Duplicate match charge transaction records reconciliation_flag = duplicate_match_charge
SELECT is(
  (SELECT reconciliation_flag FROM public.payment_transactions WHERE gateway_payment_id = 'pay_n25_dup'),
  'duplicate_match_charge',
  'N-25c: Duplicate match charge transaction records reconciliation_flag = duplicate_match_charge'
);

-- N-26 (V1.6.3 E): Pending verification teacher WITH unlock row still denied get_unlocked_parent_contact
SET LOCAL ROLE authenticated;
SET LOCAL request.jwt.claim.role = 'authenticated';
SET LOCAL request.jwt.claim.sub = '55555555-5555-5555-5555-555555555555';
SELECT throws_ok(
  $$ SELECT * FROM public.get_unlocked_parent_contact('bbbb2626-2626-2626-2626-262626262626') $$,
  '42501',
  NULL,
  'N-26: Unapproved (pending) teacher denied get_unlocked_parent_contact even when unlock exists'
);
RESET ROLE;

-- N-27 (V1.6.3 B): Exact 30 intended public tables match canonical sorted array
SELECT is(
  (SELECT array_agg(c.relname ORDER BY c.relname)
   FROM pg_class c
   JOIN pg_namespace n ON n.oid = c.relnamespace
   WHERE n.nspname = 'public'
     AND c.relkind IN ('r', 'p')
     AND NOT c.relispartition
     AND c.relname NOT IN ('spatial_ref_sys')),
  ARRAY[
    'admin_audit_logs',
    'admin_permissions',
    'conversation_participants',
    'conversations',
    'match_status_history',
    'matches',
    'messages',
    'notifications',
    'parent_addresses',
    'parent_preferences',
    'parent_profiles',
    'payment_orders',
    'payment_transactions',
    'payment_webhooks',
    'profiles',
    'refunds',
    'reviews',
    'support_tickets',
    'system_settings',
    'teacher_availability',
    'teacher_documents',
    'teacher_experience',
    'teacher_profiles',
    'teacher_qualifications',
    'teacher_subjects',
    'teacher_unlocks',
    'tuition_preferences',
    'tuition_requirements',
    'tuition_subjects',
    'user_roles'
  ]::name[],
  'N-27: Exact canonical 30 intended public tables exist with zero missing or extra tables'
);

-- N-28 & N-29a/b (V1.6.3 C): Narrow permission-scoped admin SELECT boundaries (payments.read, support.manage)
SET LOCAL ROLE authenticated;
SET LOCAL request.jwt.claim.role = 'authenticated';
SET LOCAL request.jwt.claim.sub = '66666666-6666-6666-6666-666666666666';
SELECT is_empty(
  $$ SELECT id FROM public.payment_orders WHERE id = 'dddd1111-1111-1111-1111-111111111111' $$,
  'N-28: Limited admin without payments.read cannot SELECT payment_orders'
);
SELECT is_empty(
  $$ SELECT id FROM public.support_tickets WHERE id = 'f1111111-1111-1111-1111-111111111111' $$,
  'N-29a: Limited admin without support.manage cannot SELECT support_tickets'
);
SET LOCAL request.jwt.claim.sub = '77777777-7777-7777-7777-777777777777';
SELECT is(
  (SELECT count(*)::int FROM public.support_tickets WHERE id = 'f1111111-1111-1111-1111-111111111111'),
  1,
  'N-29b: Support admin with support.manage CAN SELECT support_tickets'
);
RESET ROLE;

-- N-30 (V1.6.3 C): Narrowed admin SELECT boundary denies Limited Admin access to parent_addresses
SET LOCAL ROLE authenticated;
SET LOCAL request.jwt.claim.role = 'authenticated';
SET LOCAL request.jwt.claim.sub = '66666666-6666-6666-6666-666666666666';
SELECT is_empty(
  $$ SELECT id FROM public.parent_addresses WHERE parent_id = '11111111-1111-1111-1111-111111111111' $$,
  'N-30: Limited admin without users.manage or matching.manage cannot SELECT parent_addresses'
);
RESET ROLE;

-- N-31 (V1.6.3 A2): Same-order replay with wrong amount rejected (23514) before returning already_captured
SET LOCAL ROLE service_role;
SELECT throws_ok(
  $$ SELECT public.process_razorpay_capture_webhook('razorpay', 'evt_n31_bad_amt', 'order.paid', 'order_n03_primary', 'pay_n03_primary', 100, 'INR', '{}'::jsonb) $$,
  '23514',
  NULL,
  'N-31: Same-order replay with mismatched amount_minor fails with 23514'
);

-- N-32 (V1.6.3 A5): Duplicate gateway_refund_id rejected (23505) to enforce refund gateway idempotency
UPDATE public.refunds
SET gateway_refund_id = 'rfnd_n32_unique', status = 'succeeded'
WHERE reason = 'First active request';

SELECT throws_ok(
  $$ INSERT INTO public.refunds (transaction_id, requested_by, amount_minor, reason, gateway_refund_id, status)
     VALUES (
       (SELECT id FROM public.payment_transactions WHERE gateway_payment_id = 'pay_n03_primary'),
       '88888888-8888-8888-8888-888888888888', 1000, 'Duplicate gateway refund', 'rfnd_n32_unique', 'succeeded'
     ) $$,
  '23505',
  NULL,
  'N-32: Duplicate gateway_refund_id rejected by unique constraint (23505)'
);
RESET ROLE;

SELECT * FROM finish();
ROLLBACK;
