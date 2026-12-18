-- V1.5.2 Authored (Not Yet Executed — pending 0001-0007 migrations)
-- Covers: All 30 intended public tables (relkind IN ('r','p'), excluding partitions and extension tables)
-- have RLS enabled, Parent/Teacher ownership isolation, composite FKs, self-match guard,
-- column-level UPDATE guards, chat/notification isolation, and storage bucket ownership + approved doc lock.
BEGIN;
SELECT plan(18);

-- Deterministic fixture UUIDs
-- Parent A: 11111111-1111-1111-1111-111111111111
-- Parent B: 22222222-2222-2222-2222-222222222222
-- Teacher A: 33333333-3333-3333-3333-333333333333
-- Teacher B (outsider): 44444444-4444-4444-4444-444444444444

INSERT INTO auth.users (
  instance_id, id, aud, role, email, encrypted_password,
  email_confirmed_at, raw_app_meta_data, raw_user_meta_data, created_at, updated_at
) VALUES
  ('00000000-0000-0000-0000-000000000000', '11111111-1111-1111-1111-111111111111', 'authenticated', 'authenticated', 'parent_a@test.local', '', now(), '{"provider":"email","providers":["email"]}'::jsonb, '{}'::jsonb, now(), now()),
  ('00000000-0000-0000-0000-000000000000', '22222222-2222-2222-2222-222222222222', 'authenticated', 'authenticated', 'parent_b@test.local', '', now(), '{"provider":"email","providers":["email"]}'::jsonb, '{}'::jsonb, now(), now()),
  ('00000000-0000-0000-0000-000000000000', '33333333-3333-3333-3333-333333333333', 'authenticated', 'authenticated', 'teacher_a@test.local', '', now(), '{"provider":"email","providers":["email"]}'::jsonb, '{}'::jsonb, now(), now()),
  ('00000000-0000-0000-0000-000000000000', '44444444-4444-4444-4444-444444444444', 'authenticated', 'authenticated', 'teacher_b@test.local', '', now(), '{"provider":"email","providers":["email"]}'::jsonb, '{}'::jsonb, now(), now())
ON CONFLICT (id) DO NOTHING;

INSERT INTO public.profiles (id, email, full_name, status) VALUES
  ('11111111-1111-1111-1111-111111111111', 'parent_a@test.local', 'Parent A', 'active'),
  ('22222222-2222-2222-2222-222222222222', 'parent_b@test.local', 'Parent B', 'active'),
  ('33333333-3333-3333-3333-333333333333', 'teacher_a@test.local', 'Teacher A', 'active'),
  ('44444444-4444-4444-4444-444444444444', 'teacher_b@test.local', 'Teacher B', 'active')
ON CONFLICT (id) DO UPDATE SET
  email = EXCLUDED.email,
  full_name = EXCLUDED.full_name,
  status = EXCLUDED.status;

INSERT INTO public.user_roles (user_id, role) VALUES
  ('11111111-1111-1111-1111-111111111111', 'parent'),
  ('22222222-2222-2222-2222-222222222222', 'parent'),
  ('33333333-3333-3333-3333-333333333333', 'teacher'),
  ('44444444-4444-4444-4444-444444444444', 'teacher');

INSERT INTO public.parent_profiles (user_id) VALUES
  ('11111111-1111-1111-1111-111111111111'),
  ('22222222-2222-2222-2222-222222222222');

INSERT INTO public.teacher_profiles (user_id, verification_status) VALUES
  ('33333333-3333-3333-3333-333333333333', 'approved'),
  ('44444444-4444-4444-4444-444444444444', 'approved');

INSERT INTO public.parent_addresses (id, parent_id, address_line_1, city, state, postal_code, latitude, longitude) VALUES
  ('a1111111-1111-1111-1111-111111111111', '11111111-1111-1111-1111-111111111111', '101 A St', 'Delhi', 'DL', '110001', 28.6139, 77.2090),
  ('a2222222-2222-2222-2222-222222222222', '22222222-2222-2222-2222-222222222222', '202 B St', 'Delhi', 'DL', '110002', 28.6200, 77.2100);

INSERT INTO public.tuition_requirements (id, parent_id, address_id, student_grade, status) VALUES
  ('aaaa1111-1111-1111-1111-111111111111', '11111111-1111-1111-1111-111111111111', 'a1111111-1111-1111-1111-111111111111', 'Grade 10', 'open');

INSERT INTO public.matches (id, requirement_id, parent_id, teacher_id, status) VALUES
  ('bbbb1111-1111-1111-1111-111111111111', 'aaaa1111-1111-1111-1111-111111111111', '11111111-1111-1111-1111-111111111111', '33333333-3333-3333-3333-333333333333', 'parent_interested');

INSERT INTO public.conversations (id, match_id) VALUES
  ('cccc1111-1111-1111-1111-111111111111', 'bbbb1111-1111-1111-1111-111111111111');

INSERT INTO public.conversation_participants (conversation_id, user_id) VALUES
  ('cccc1111-1111-1111-1111-111111111111', '11111111-1111-1111-1111-111111111111'),
  ('cccc1111-1111-1111-1111-111111111111', '33333333-3333-3333-3333-333333333333');

INSERT INTO public.messages (id, conversation_id, sender_id, body) VALUES
  ('dddd1111-1111-1111-1111-111111111111', 'cccc1111-1111-1111-1111-111111111111', '11111111-1111-1111-1111-111111111111', 'Hello Teacher');

INSERT INTO public.notifications (id, user_id, type, title, body) VALUES
  ('eeee1111-1111-1111-1111-111111111111', '11111111-1111-1111-1111-111111111111', 'match_update', 'New Match', 'Teacher matched');

-- Ensure teacher-documents bucket exists and seed an approved verification doc object
INSERT INTO storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
VALUES ('teacher-documents', 'teacher-documents', false, 5242880, ARRAY['application/pdf', 'image/jpeg', 'image/png'])
ON CONFLICT (id) DO NOTHING;

INSERT INTO storage.objects (bucket_id, name, owner)
VALUES ('teacher-documents', '33333333-3333-3333-3333-333333333333/approved_doc.pdf', '33333333-3333-3333-3333-333333333333');

INSERT INTO public.teacher_documents (id, teacher_id, document_type, storage_bucket, storage_path, status)
VALUES ('77772222-2222-2222-2222-222222222222', '33333333-3333-3333-3333-333333333333', 'id_proof', 'teacher-documents', '33333333-3333-3333-3333-333333333333/approved_doc.pdf', 'approved');

-- 1. Exactly 30 intended public tables exist (ordinary + partitioned, excluding child partitions and extension-owned tables)
SELECT is(
  (SELECT count(*)::int
   FROM pg_class c
   JOIN pg_namespace n ON n.oid = c.relnamespace
   WHERE n.nspname = 'public'
     AND c.relkind IN ('r', 'p')
     AND NOT c.relispartition
     AND NOT EXISTS (
       SELECT 1 FROM pg_depend d
       WHERE d.objid = c.oid AND d.deptype = 'e'
     )),
  30,
  'Exactly 30 intended public tables must exist'
);

-- 2. Zero intended public tables have RLS disabled
SELECT is(
  (SELECT count(*)::int
   FROM pg_class c
   JOIN pg_namespace n ON n.oid = c.relnamespace
   WHERE n.nspname = 'public'
     AND c.relkind IN ('r', 'p')
     AND NOT c.relispartition
     AND NOT EXISTS (
       SELECT 1 FROM pg_depend d
       WHERE d.objid = c.oid AND d.deptype = 'e'
     )
     AND c.relrowsecurity = false),
  0,
  'All intended public tables must have Row Level Security enabled'
);

-- 3. Parent A cannot attach Parent B existing address_id to tuition_requirements
SELECT throws_ok(
  $$ INSERT INTO public.tuition_requirements (parent_id, address_id, student_grade)
     VALUES ('11111111-1111-1111-1111-111111111111', 'a2222222-2222-2222-2222-222222222222', 'Grade 9') $$,
  '23503',
  NULL,
  'Parent A cannot reference Parent B existing address_id'
);

-- 4. Match parent_id must equal existing requirement owner (Parent A)
SELECT throws_ok(
  $$ INSERT INTO public.matches (requirement_id, parent_id, teacher_id)
     VALUES ('aaaa1111-1111-1111-1111-111111111111', '22222222-2222-2222-2222-222222222222', '44444444-4444-4444-4444-444444444444') $$,
  '23503',
  NULL,
  'Match parent_id must match existing requirement owner'
);

-- 5. Multi-role user cannot match with themselves (using existing requirement)
SELECT throws_ok(
  $$ INSERT INTO public.matches (requirement_id, parent_id, teacher_id)
     VALUES ('aaaa1111-1111-1111-1111-111111111111', '11111111-1111-1111-1111-111111111111', '11111111-1111-1111-1111-111111111111') $$,
  '23514',
  NULL,
  'Self-match is rejected by CHECK (parent_id <> teacher_id)'
);

-- 6. Zero pricing in system_settings is rejected
SELECT throws_ok(
  $$ INSERT INTO public.system_settings (key, value)
     VALUES ('contact_unlock_pricing', '{"amount_minor": 0, "currency": "INR"}'::jsonb) $$,
  '23514',
  NULL,
  'Zero contact_unlock_pricing must be rejected'
);

-- 7. Parent B cannot read Parent A addresses
SET LOCAL ROLE authenticated;
SET LOCAL request.jwt.claim.role = 'authenticated';
SET LOCAL request.jwt.claim.sub = '22222222-2222-2222-2222-222222222222';
SELECT is_empty(
  $$ SELECT id FROM public.parent_addresses WHERE id = 'a1111111-1111-1111-1111-111111111111' $$,
  'Parent B cannot read Parent A private address'
);

-- 8. Parent B cannot update Parent A tuition_requirements
SELECT is_empty(
  $$ UPDATE public.tuition_requirements SET student_grade = 'Grade 1'
     WHERE id = 'aaaa1111-1111-1111-1111-111111111111' RETURNING id $$,
  'Parent B cannot update Parent A tuition requirement'
);

-- 9. Teacher B (non-participant) cannot read conversation messages
SET LOCAL request.jwt.claim.sub = '44444444-4444-4444-4444-444444444444';
SELECT is_empty(
  $$ SELECT id FROM public.messages WHERE conversation_id = 'cccc1111-1111-1111-1111-111111111111' $$,
  'Non-participant Teacher B cannot read conversation messages'
);

-- 10. Teacher B (non-participant) cannot insert message into conversation
SELECT throws_ok(
  $$ INSERT INTO public.messages (conversation_id, sender_id, body)
     VALUES ('cccc1111-1111-1111-1111-111111111111', '44444444-4444-4444-4444-444444444444', 'Spam') $$,
  '42501',
  NULL,
  'Non-participant Teacher B cannot insert into conversation messages'
);

-- 11. Parent A can update conversation_participants.last_read_at
SET LOCAL request.jwt.claim.sub = '11111111-1111-1111-1111-111111111111';
SELECT lives_ok(
  $$ UPDATE public.conversation_participants SET last_read_at = now()
     WHERE conversation_id = 'cccc1111-1111-1111-1111-111111111111'
       AND user_id = '11111111-1111-1111-1111-111111111111' $$,
  'Participant can update own last_read_at'
);

-- 12. Parent A cannot update protected user_id on conversation_participants
SELECT throws_ok(
  $$ UPDATE public.conversation_participants SET user_id = '22222222-2222-2222-2222-222222222222'
     WHERE conversation_id = 'cccc1111-1111-1111-1111-111111111111'
       AND user_id = '11111111-1111-1111-1111-111111111111' $$,
  '42501',
  NULL,
  'Participant cannot modify protected user_id column on conversation_participants'
);

-- 13. Parent A can update notifications.read_at
SELECT lives_ok(
  $$ UPDATE public.notifications SET read_at = now()
     WHERE id = 'eeee1111-1111-1111-1111-111111111111' $$,
  'User can update own notifications.read_at'
);

-- 14. Parent A cannot modify protected title column on notifications
SELECT throws_ok(
  $$ UPDATE public.notifications SET title = 'Hacked'
     WHERE id = 'eeee1111-1111-1111-1111-111111111111' $$,
  '42501',
  NULL,
  'User cannot modify protected title column on notifications'
);

-- 15. Teacher A CAN upload to Teacher A own storage folder (proves bucket + RLS allow valid owner)
SET LOCAL request.jwt.claim.sub = '33333333-3333-3333-3333-333333333333';
SELECT lives_ok(
  $$ INSERT INTO storage.objects (bucket_id, name, owner)
     VALUES ('teacher-documents', '33333333-3333-3333-3333-333333333333/own_id.pdf', '33333333-3333-3333-3333-333333333333') $$,
  'Teacher A can upload into own teacher-documents storage folder'
);

-- 16. Teacher B cannot upload to Teacher A storage folder (fails with 42501 RLS violation, not missing bucket)
SET LOCAL request.jwt.claim.sub = '44444444-4444-4444-4444-444444444444';
SELECT throws_ok(
  $$ INSERT INTO storage.objects (bucket_id, name, owner)
     VALUES ('teacher-documents', '33333333-3333-3333-3333-333333333333/id.pdf', '44444444-4444-4444-4444-444444444444') $$,
  '42501',
  NULL,
  'Teacher B cannot upload into Teacher A storage folder'
);

-- 17. Teacher B cannot delete Teacher A existing storage object
SELECT is_empty(
  $$ DELETE FROM storage.objects
     WHERE bucket_id = 'teacher-documents'
       AND name = '33333333-3333-3333-3333-333333333333/own_id.pdf'
     RETURNING id $$,
  'Teacher B cannot delete Teacher A existing storage object'
);

-- 18. Teacher A cannot delete own approved teacher_documents storage object
SET LOCAL request.jwt.claim.sub = '33333333-3333-3333-3333-333333333333';
SELECT is_empty(
  $$ DELETE FROM storage.objects
     WHERE bucket_id = 'teacher-documents'
       AND name = '33333333-3333-3333-3333-333333333333/approved_doc.pdf'
     RETURNING id $$,
  'Teacher A cannot delete approved teacher_documents storage object'
);
RESET ROLE;

SELECT * FROM finish();
ROLLBACK;
