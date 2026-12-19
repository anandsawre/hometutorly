-- V1.5.2 Authored (Not Yet Executed — pending 0001-0007 migrations)
-- Covers: Unauthorized RPC execution, suspended account blocks, unlocked vs locked contact access,
-- role escalation via INSERT and UPDATE, limited admin -> super_admin block, admin permission enforcement,
-- role/permission grant & revocation audit logging, and admin_audit_logs immutability.
BEGIN;
SELECT plan(25);

INSERT INTO auth.users (
  instance_id, id, aud, role, email, encrypted_password,
  email_confirmed_at, raw_app_meta_data, raw_user_meta_data, created_at, updated_at
) VALUES
  ('00000000-0000-0000-0000-000000000000', '11111111-1111-1111-1111-111111111111', 'authenticated', 'authenticated', 'parent_a@test.local', '', now(), '{"provider":"email","providers":["email"]}'::jsonb, '{}'::jsonb, now(), now()),
  ('00000000-0000-0000-0000-000000000000', '33333333-3333-3333-3333-333333333333', 'authenticated', 'authenticated', 'teacher_a@test.local', '', now(), '{"provider":"email","providers":["email"]}'::jsonb, '{}'::jsonb, now(), now()),
  ('00000000-0000-0000-0000-000000000000', '44444444-4444-4444-4444-444444444444', 'authenticated', 'authenticated', 'teacher_b@test.local', '', now(), '{"provider":"email","providers":["email"]}'::jsonb, '{}'::jsonb, now(), now()),
  ('00000000-0000-0000-0000-000000000000', '55555555-5555-5555-5555-555555555555', 'authenticated', 'authenticated', 'suspended@test.local', '', now(), '{"provider":"email","providers":["email"]}'::jsonb, '{}'::jsonb, now(), now()),
  ('00000000-0000-0000-0000-000000000000', '66666666-6666-6666-6666-666666666666', 'authenticated', 'authenticated', 'limited_admin@test.local', '', now(), '{"provider":"email","providers":["email"]}'::jsonb, '{}'::jsonb, now(), now()),
  ('00000000-0000-0000-0000-000000000000', '88888888-8888-8888-8888-888888888888', 'authenticated', 'authenticated', 'super_admin@test.local', '', now(), '{"provider":"email","providers":["email"]}'::jsonb, '{}'::jsonb, now(), now()),
  ('00000000-0000-0000-0000-000000000000', '99999999-9999-9999-9999-999999999999', 'authenticated', 'authenticated', 'teacher_c@test.local', '', now(), '{"provider":"email","providers":["email"]}'::jsonb, '{}'::jsonb, now(), now())
ON CONFLICT (id) DO NOTHING;

-- Use ON CONFLICT DO UPDATE so auth.users AFTER INSERT trigger does not leave status='active' or phone=NULL
INSERT INTO public.profiles (id, email, phone, full_name, status) VALUES
  ('11111111-1111-1111-1111-111111111111', 'parent_a@test.local', '+919800000001', 'Parent A', 'active'),
  ('33333333-3333-3333-3333-333333333333', 'teacher_a@test.local', '+919800000003', 'Teacher A', 'active'),
  ('44444444-4444-4444-4444-444444444444', 'teacher_b@test.local', '+919800000004', 'Teacher B', 'active'),
  ('55555555-5555-5555-5555-555555555555', 'suspended@test.local', '+919800000005', 'Suspended User', 'suspended'),
  ('66666666-6666-6666-6666-666666666666', 'limited_admin@test.local', NULL, 'Limited Admin', 'active'),
  ('88888888-8888-8888-8888-888888888888', 'super_admin@test.local', NULL, 'Super Admin', 'active'),
  ('99999999-9999-9999-9999-999999999999', 'teacher_c@test.local', '+919800000009', 'Teacher C', 'active')
ON CONFLICT (id) DO UPDATE SET
  email = EXCLUDED.email,
  phone = EXCLUDED.phone,
  full_name = EXCLUDED.full_name,
  status = EXCLUDED.status;

INSERT INTO public.user_roles (user_id, role) VALUES
  ('11111111-1111-1111-1111-111111111111', 'parent'),
  ('33333333-3333-3333-3333-333333333333', 'teacher'),
  ('44444444-4444-4444-4444-444444444444', 'teacher'),
  ('55555555-5555-5555-5555-555555555555', 'teacher'),
  ('66666666-6666-6666-6666-666666666666', 'admin'),
  ('88888888-8888-8888-8888-888888888888', 'super_admin'),
  ('99999999-9999-9999-9999-999999999999', 'teacher');

INSERT INTO public.parent_profiles (user_id) VALUES ('11111111-1111-1111-1111-111111111111');
INSERT INTO public.teacher_profiles (user_id, verification_status) VALUES
  ('33333333-3333-3333-3333-333333333333', 'pending'),
  ('44444444-4444-4444-4444-444444444444', 'approved'),
  ('55555555-5555-5555-5555-555555555555', 'approved'),
  ('99999999-9999-9999-9999-999999999999', 'approved');

INSERT INTO public.teacher_documents (id, teacher_id, document_type, storage_bucket, storage_path, status) VALUES
  ('77771111-1111-1111-1111-111111111111', '33333333-3333-3333-3333-333333333333', 'id_proof', 'teacher-documents', '33333333-3333-3333-3333-333333333333/doc1.pdf', 'pending');

INSERT INTO public.parent_addresses (id, parent_id, address_line_1, city, state, postal_code, latitude, longitude) VALUES
  ('a1111111-1111-1111-1111-111111111111', '11111111-1111-1111-1111-111111111111', '101 A St', 'Delhi', 'DL', '110001', 28.6139, 77.2090);

INSERT INTO public.tuition_requirements (id, parent_id, address_id, student_grade, status) VALUES
  ('aaaa1111-1111-1111-1111-111111111111', '11111111-1111-1111-1111-111111111111', 'a1111111-1111-1111-1111-111111111111', 'Grade 10', 'open');

INSERT INTO public.matches (id, requirement_id, parent_id, teacher_id, status) VALUES
  ('bbbb1111-1111-1111-1111-111111111111', 'aaaa1111-1111-1111-1111-111111111111', '11111111-1111-1111-1111-111111111111', '33333333-3333-3333-3333-333333333333', 'parent_interested'),
  ('bbbb2222-2222-2222-2222-222222222222', 'aaaa1111-1111-1111-1111-111111111111', '11111111-1111-1111-1111-111111111111', '55555555-5555-5555-5555-555555555555', 'contact_unlocked'),
  ('bbbb3333-3333-3333-3333-333333333333', 'aaaa1111-1111-1111-1111-111111111111', '11111111-1111-1111-1111-111111111111', '99999999-9999-9999-9999-999999999999', 'parent_interested');

INSERT INTO public.payment_orders (id, user_id, match_id, purpose, client_idempotency_key, amount_minor, currency, gateway, status) VALUES
  ('cccc1111-1111-1111-1111-111111111111', '55555555-5555-5555-5555-555555555555', 'bbbb2222-2222-2222-2222-222222222222', 'contact_unlock', 'idem_1', 19900, 'INR', 'razorpay', 'captured'),
  ('cccc3333-3333-3333-3333-333333333333', '99999999-9999-9999-9999-999999999999', 'bbbb3333-3333-3333-3333-333333333333', 'contact_unlock', 'idem_3', 19900, 'INR', 'razorpay', 'captured');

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

-- 2. Teacher A cannot access locked contact before teacher_unlocks exists (raises 42501)
SET LOCAL ROLE authenticated;
SET LOCAL request.jwt.claim.role = 'authenticated';
SET LOCAL request.jwt.claim.sub = '33333333-3333-3333-3333-333333333333';
SELECT throws_ok(
  $$ SELECT * FROM public.get_unlocked_parent_contact('bbbb1111-1111-1111-1111-111111111111') $$,
  '42501',
  NULL,
  'Teacher A cannot access locked contact before unlock exists'
);

-- 3. Approved Teacher C CAN access contact after valid unlock is inserted (V1.6.3 Section E aligned)
RESET ROLE;
INSERT INTO public.teacher_unlocks (match_id, teacher_id, payment_order_id, purpose) VALUES
  ('bbbb3333-3333-3333-3333-333333333333', '99999999-9999-9999-9999-999999999999', 'cccc3333-3333-3333-3333-333333333333', 'contact_unlock');
SET LOCAL ROLE authenticated;
SET LOCAL request.jwt.claim.role = 'authenticated';
SET LOCAL request.jwt.claim.sub = '99999999-9999-9999-9999-999999999999';
SELECT is(
  (SELECT count(*)::int FROM public.get_unlocked_parent_contact('bbbb3333-3333-3333-3333-333333333333')),
  1,
  'Approved Teacher C can access Parent A contact after valid unlock'
);

-- 4. Teacher B cannot access Teacher C unlocked match contact (raises 42501)
SET LOCAL request.jwt.claim.sub = '44444444-4444-4444-4444-444444444444';
SELECT throws_ok(
  $$ SELECT * FROM public.get_unlocked_parent_contact('bbbb3333-3333-3333-3333-333333333333') $$,
  '42501',
  NULL,
  'Non-matching Teacher B cannot access Teacher C unlocked contact'
);

-- 5. Suspended user cannot access even their own unlocked contact (raises 42501)
SET LOCAL request.jwt.claim.sub = '55555555-5555-5555-5555-555555555555';
SELECT throws_ok(
  $$ SELECT * FROM public.get_unlocked_parent_contact('bbbb2222-2222-2222-2222-222222222222') $$,
  '42501',
  NULL,
  'Suspended user must be denied contact RPC'
);

-- 6. Normal/suspended user cannot escalate profiles.status (trg_profiles_guard raises 42501)
SELECT throws_ok(
  $$ UPDATE public.profiles SET status = 'active' WHERE id = '55555555-5555-5555-5555-555555555555' $$,
  '42501',
  NULL,
  'Non-admin user cannot modify profiles.status'
);

-- 7. Normal user cannot assign themselves admin role via INSERT (RLS 42501)
SET LOCAL request.jwt.claim.sub = '33333333-3333-3333-3333-333333333333';
SELECT throws_ok(
  $$ INSERT INTO public.user_roles (user_id, role) VALUES ('33333333-3333-3333-3333-333333333333', 'admin') $$,
  '42501',
  NULL,
  'Normal user cannot assign admin role via INSERT'
);

-- 8. Normal user cannot escalate own existing user_roles row via UPDATE
SELECT is_empty(
  $$ UPDATE public.user_roles SET role = 'super_admin'
     WHERE user_id = '33333333-3333-3333-3333-333333333333' RETURNING id $$,
  'Normal user cannot escalate existing user_roles row via UPDATE'
);

-- 9. Teacher cannot self-approve verification_status (trg_teacher_profiles_guard raises 42501)
SELECT throws_ok(
  $$ UPDATE public.teacher_profiles SET verification_status = 'approved' WHERE user_id = '33333333-3333-3333-3333-333333333333' $$,
  '42501',
  NULL,
  'Teacher cannot self-approve verification_status'
);

-- 10. Limited admin cannot grant super_admin role via INSERT (RLS 42501)
SET LOCAL request.jwt.claim.sub = '66666666-6666-6666-6666-666666666666';
SELECT throws_ok(
  $$ INSERT INTO public.user_roles (user_id, role) VALUES ('66666666-6666-6666-6666-666666666666', 'super_admin') $$,
  '42501',
  NULL,
  'Limited admin cannot become super_admin via INSERT'
);

-- 11. Limited admin cannot escalate own existing user_roles row via UPDATE
SELECT is_empty(
  $$ UPDATE public.user_roles SET role = 'super_admin'
     WHERE user_id = '66666666-6666-6666-6666-666666666666' RETURNING id $$,
  'Limited admin cannot escalate own user_roles row via UPDATE'
);

-- 12. Limited admin cannot self-grant teachers.verify in admin_permissions (RLS 42501)
SELECT throws_ok(
  $$ INSERT INTO public.admin_permissions (user_id, permission_key)
     VALUES ('66666666-6666-6666-6666-666666666666', 'teachers.verify') $$,
  '42501',
  NULL,
  'Limited admin cannot self-grant teachers.verify permission'
);

-- 13. Limited admin without teachers.verify permission cannot approve existing teacher_documents row
SELECT is_empty(
  $$ UPDATE public.teacher_documents SET status = 'approved'
     WHERE id = '77771111-1111-1111-1111-111111111111' RETURNING id $$,
  'Limited admin without teachers.verify permission cannot approve teacher_documents'
);

-- 14. Verify teacher_documents row remained pending
RESET ROLE;
SELECT is(
  (SELECT status::text FROM public.teacher_documents WHERE id = '77771111-1111-1111-1111-111111111111'),
  'pending',
  'teacher_documents status must remain pending after denied limited_admin update'
);

-- 15. Permission grant by super_admin is audited in admin_audit_logs
SET LOCAL ROLE authenticated;
SET LOCAL request.jwt.claim.role = 'authenticated';
SET LOCAL request.jwt.claim.sub = '88888888-8888-8888-8888-888888888888';
INSERT INTO public.admin_permissions (user_id, permission_key, granted_by)
VALUES ('66666666-6666-6666-6666-666666666666', 'support.manage', '88888888-8888-8888-8888-888888888888');
SELECT is(
  (SELECT count(*)::int
   FROM public.admin_audit_logs
   WHERE actor_id = '88888888-8888-8888-8888-888888888888'
     AND target_table = 'admin_permissions'),
  1,
  'Super admin permission grant must create an admin_audit_logs record'
);

-- 16. Permission revocation by super_admin is audited in admin_audit_logs
DELETE FROM public.admin_permissions
WHERE user_id = '66666666-6666-6666-6666-666666666666'
  AND permission_key = 'support.manage';
SELECT is(
  (SELECT count(*)::int
   FROM public.admin_audit_logs
   WHERE actor_id = '88888888-8888-8888-8888-888888888888'
     AND target_table = 'admin_permissions'),
  2,
  'Super admin permission revocation must create an admin_audit_logs record'
);

-- 17. Role assignment by super_admin is audited in admin_audit_logs
INSERT INTO public.user_roles (user_id, role, granted_by)
VALUES ('44444444-4444-4444-4444-444444444444', 'admin', '88888888-8888-8888-8888-888888888888');
SELECT is(
  (SELECT count(*)::int
   FROM public.admin_audit_logs
   WHERE actor_id = '88888888-8888-8888-8888-888888888888'
     AND target_table = 'user_roles'
     AND action = 'grant_role'
     AND metadata->>'user_id' = '44444444-4444-4444-4444-444444444444'
     AND metadata->>'role' = 'admin'),
  1,
  'Super admin role assignment must create an admin_audit_logs record'
);

-- 18. Role revocation by super_admin is audited in admin_audit_logs
UPDATE public.user_roles
SET revoked_at = now()
WHERE user_id = '44444444-4444-4444-4444-444444444444'
  AND role = 'admin'
  AND revoked_at IS NULL;
SELECT is(
  (SELECT count(*)::int
   FROM public.admin_audit_logs
   WHERE actor_id = '88888888-8888-8888-8888-888888888888'
     AND target_table = 'user_roles'
     AND action = 'revoke_role'
     AND metadata->>'user_id' = '44444444-4444-4444-4444-444444444444'
     AND metadata->>'role' = 'admin'),
  1,
  'Super admin role revocation must create an admin_audit_logs record'
);

-- 19. Limited admin cannot INSERT into admin_audit_logs
SET LOCAL request.jwt.claim.sub = '66666666-6666-6666-6666-666666666666';
SELECT throws_ok(
  $$ INSERT INTO public.admin_audit_logs (actor_id, action, target_table, target_id)
     VALUES ('66666666-6666-6666-6666-666666666666', 'fake', 'user_roles', '44444444-4444-4444-4444-444444444444') $$,
  '42501',
  NULL,
  'Limited admin cannot insert into admin_audit_logs'
);

-- 20. Limited admin cannot UPDATE existing admin_audit_logs
SELECT throws_ok(
  $$ UPDATE public.admin_audit_logs SET action = 'tampered'
     WHERE actor_id = '88888888-8888-8888-8888-888888888888' $$,
  '42501',
  NULL,
  'Limited admin cannot update admin_audit_logs'
);

-- 21. Limited admin cannot DELETE existing admin_audit_logs
SELECT throws_ok(
  $$ DELETE FROM public.admin_audit_logs
     WHERE actor_id = '88888888-8888-8888-8888-888888888888' $$,
  '42501',
  NULL,
  'Limited admin cannot delete admin_audit_logs'
);

-- 22. Super admin cannot UPDATE existing admin_audit_logs
SET LOCAL request.jwt.claim.sub = '88888888-8888-8888-8888-888888888888';
SELECT throws_ok(
  $$ UPDATE public.admin_audit_logs SET action = 'tampered'
     WHERE actor_id = '88888888-8888-8888-8888-888888888888' $$,
  '42501',
  NULL,
  'Super admin cannot update existing admin_audit_logs'
);

-- 23. Super admin cannot DELETE existing admin_audit_logs
SELECT throws_ok(
  $$ DELETE FROM public.admin_audit_logs
     WHERE actor_id = '88888888-8888-8888-8888-888888888888' $$,
  '42501',
  NULL,
  'Super admin cannot delete existing admin_audit_logs'
);
RESET ROLE;

-- 24. service_role cannot UPDATE existing admin_audit_logs (trg_admin_audit_logs_immutable)
SET LOCAL ROLE service_role;
SELECT throws_ok(
  $$ UPDATE public.admin_audit_logs SET action = 'tampered'
     WHERE actor_id = '88888888-8888-8888-8888-888888888888' $$,
  '42501',
  NULL,
  'service_role cannot update existing admin_audit_logs'
);

-- 25. service_role cannot DELETE existing admin_audit_logs (trg_admin_audit_logs_immutable)
SELECT throws_ok(
  $$ DELETE FROM public.admin_audit_logs
     WHERE actor_id = '88888888-8888-8888-8888-888888888888' $$,
  '42501',
  NULL,
  'service_role cannot delete existing admin_audit_logs'
);
RESET ROLE;

SELECT * FROM finish();
ROLLBACK;
