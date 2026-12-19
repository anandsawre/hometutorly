-- Home Tutorly — Migration 0007: Private Storage Buckets & Separated Object RLS Policies
-- Sources: RLS_SECURITY_MATRIX_V1.6.3.md §4
-- NOTE: PG 17 storage.objects already has RLS enabled and exposes owner (uuid),
--       owner_id (text), and storage.foldername(name text) (verified on dibsufmhzoodhzmrkixu).
--       Policies enforce folder prefix = auth.uid()::text, block path traversal ('..'),
--       and lock approved verification documents against overwrite, rename, or deletion.

-- ============================================================================
-- 1. Four Private Storage Buckets
-- ============================================================================
INSERT INTO storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
VALUES
  (
    'profile-avatars',
    'profile-avatars',
    false,
    2097152,
    ARRAY['image/jpeg', 'image/png', 'image/webp']
  ),
  (
    'teacher-documents',
    'teacher-documents',
    false,
    5242880,
    ARRAY['application/pdf', 'image/jpeg', 'image/png']
  ),
  (
    'qualification-certificates',
    'qualification-certificates',
    false,
    5242880,
    ARRAY['application/pdf', 'image/jpeg', 'image/png']
  ),
  (
    'support-attachments',
    'support-attachments',
    false,
    5242880,
    ARRAY['image/jpeg', 'image/png', 'image/webp', 'application/pdf']
  )
ON CONFLICT (id) DO UPDATE SET
  name = EXCLUDED.name,
  public = EXCLUDED.public,
  file_size_limit = EXCLUDED.file_size_limit,
  allowed_mime_types = EXCLUDED.allowed_mime_types;

-- ============================================================================
-- 2. profile-avatars Policies (Owner Isolation)
-- ============================================================================
CREATE POLICY profile_avatars_insert_policy ON storage.objects
  FOR INSERT TO authenticated
  WITH CHECK (
    bucket_id = 'profile-avatars'
    AND public.current_user_is_active()
    AND (storage.foldername(name))[1] = auth.uid()::text
    AND pg_catalog.position('..' in name) = 0
  );

CREATE POLICY profile_avatars_select_policy ON storage.objects
  FOR SELECT TO authenticated
  USING (
    bucket_id = 'profile-avatars'
    AND public.current_user_is_active()
    AND (storage.foldername(name))[1] = auth.uid()::text
  );

CREATE POLICY profile_avatars_update_policy ON storage.objects
  FOR UPDATE TO authenticated
  USING (
    bucket_id = 'profile-avatars'
    AND public.current_user_is_active()
    AND (storage.foldername(name))[1] = auth.uid()::text
  )
  WITH CHECK (
    bucket_id = 'profile-avatars'
    AND public.current_user_is_active()
    AND (storage.foldername(name))[1] = auth.uid()::text
    AND pg_catalog.position('..' in name) = 0
  );

CREATE POLICY profile_avatars_delete_policy ON storage.objects
  FOR DELETE TO authenticated
  USING (
    bucket_id = 'profile-avatars'
    AND public.current_user_is_active()
    AND (storage.foldername(name))[1] = auth.uid()::text
  );

-- ============================================================================
-- 3. teacher-documents Policies (Teacher Upload, Verifier Read, Approved Lock)
-- ============================================================================
CREATE POLICY teacher_documents_storage_insert_policy ON storage.objects
  FOR INSERT TO authenticated
  WITH CHECK (
    bucket_id = 'teacher-documents'
    AND public.current_user_is_active()
    AND public.has_role('teacher'::public.app_role)
    AND (storage.foldername(name))[1] = auth.uid()::text
    AND pg_catalog.position('..' in name) = 0
  );

CREATE POLICY teacher_documents_storage_select_policy ON storage.objects
  FOR SELECT TO authenticated
  USING (
    bucket_id = 'teacher-documents'
    AND public.current_user_is_active()
    AND (
      (storage.foldername(name))[1] = auth.uid()::text
      OR public.has_admin_permission('teachers.verify')
    )
  );

CREATE POLICY teacher_documents_storage_update_policy ON storage.objects
  FOR UPDATE TO authenticated
  USING (
    bucket_id = 'teacher-documents'
    AND public.current_user_is_active()
    AND public.has_role('teacher'::public.app_role)
    AND (storage.foldername(name))[1] = auth.uid()::text
    AND NOT EXISTS (
      SELECT 1
      FROM public.teacher_documents td
      WHERE td.storage_bucket = storage.objects.bucket_id
        AND td.storage_path = storage.objects.name
        AND td.status = 'approved'::public.verification_status
    )
  )
  WITH CHECK (
    bucket_id = 'teacher-documents'
    AND public.current_user_is_active()
    AND public.has_role('teacher'::public.app_role)
    AND (storage.foldername(name))[1] = auth.uid()::text
    AND pg_catalog.position('..' in name) = 0
    AND NOT EXISTS (
      SELECT 1
      FROM public.teacher_documents td
      WHERE td.storage_bucket = storage.objects.bucket_id
        AND td.storage_path = storage.objects.name
        AND td.status = 'approved'::public.verification_status
    )
  );

CREATE POLICY teacher_documents_storage_delete_policy ON storage.objects
  FOR DELETE TO authenticated
  USING (
    bucket_id = 'teacher-documents'
    AND public.current_user_is_active()
    AND public.has_role('teacher'::public.app_role)
    AND (storage.foldername(name))[1] = auth.uid()::text
    AND NOT EXISTS (
      SELECT 1
      FROM public.teacher_documents td
      WHERE td.storage_bucket = storage.objects.bucket_id
        AND td.storage_path = storage.objects.name
        AND td.status = 'approved'::public.verification_status
    )
  );

-- ============================================================================
-- 4. qualification-certificates Policies
-- ============================================================================
CREATE POLICY qualification_certs_insert_policy ON storage.objects
  FOR INSERT TO authenticated
  WITH CHECK (
    bucket_id = 'qualification-certificates'
    AND public.current_user_is_active()
    AND public.has_role('teacher'::public.app_role)
    AND (storage.foldername(name))[1] = auth.uid()::text
    AND pg_catalog.position('..' in name) = 0
    AND NOT EXISTS (
      SELECT 1
      FROM public.teacher_documents td
      WHERE td.storage_bucket = storage.objects.bucket_id
        AND td.storage_path = storage.objects.name
        AND td.status = 'approved'::public.verification_status
    )
  );

CREATE POLICY qualification_certs_select_policy ON storage.objects
  FOR SELECT TO authenticated
  USING (
    bucket_id = 'qualification-certificates'
    AND public.current_user_is_active()
    AND (
      (storage.foldername(name))[1] = auth.uid()::text
      OR public.has_admin_permission('teachers.verify')
    )
  );

CREATE POLICY qualification_certs_update_policy ON storage.objects
  FOR UPDATE TO authenticated
  USING (
    bucket_id = 'qualification-certificates'
    AND public.current_user_is_active()
    AND public.has_role('teacher'::public.app_role)
    AND (storage.foldername(name))[1] = auth.uid()::text
    AND NOT EXISTS (
      SELECT 1
      FROM public.teacher_documents td
      WHERE td.storage_bucket = storage.objects.bucket_id
        AND td.storage_path = storage.objects.name
        AND td.status = 'approved'::public.verification_status
    )
  )
  WITH CHECK (
    bucket_id = 'qualification-certificates'
    AND public.current_user_is_active()
    AND public.has_role('teacher'::public.app_role)
    AND (storage.foldername(name))[1] = auth.uid()::text
    AND pg_catalog.position('..' in name) = 0
    AND NOT EXISTS (
      SELECT 1
      FROM public.teacher_documents td
      WHERE td.storage_bucket = storage.objects.bucket_id
        AND td.storage_path = storage.objects.name
        AND td.status = 'approved'::public.verification_status
    )
  );

CREATE POLICY qualification_certs_delete_policy ON storage.objects
  FOR DELETE TO authenticated
  USING (
    bucket_id = 'qualification-certificates'
    AND public.current_user_is_active()
    AND public.has_role('teacher'::public.app_role)
    AND (storage.foldername(name))[1] = auth.uid()::text
    AND NOT EXISTS (
      SELECT 1
      FROM public.teacher_documents td
      WHERE td.storage_bucket = storage.objects.bucket_id
        AND td.storage_path = storage.objects.name
        AND td.status = 'approved'::public.verification_status
    )
  );

-- ============================================================================
-- 5. support-attachments Policies (<user_id>/<ticket_id>/<filename>)
-- ============================================================================
CREATE POLICY support_attachments_insert_policy ON storage.objects
  FOR INSERT TO authenticated
  WITH CHECK (
    bucket_id = 'support-attachments'
    AND public.current_user_is_active()
    AND (storage.foldername(name))[1] = auth.uid()::text
    AND pg_catalog.position('..' in name) = 0
    AND EXISTS (
      SELECT 1
      FROM public.support_tickets st
      WHERE st.id::text = (storage.foldername(name))[2]
        AND st.user_id = auth.uid()
        AND st.status NOT IN (
          'resolved'::public.ticket_status,
          'closed'::public.ticket_status
        )
    )
  );

CREATE POLICY support_attachments_select_policy ON storage.objects
  FOR SELECT TO authenticated
  USING (
    bucket_id = 'support-attachments'
    AND public.current_user_is_active()
    AND (
      (storage.foldername(name))[1] = auth.uid()::text
      OR public.has_admin_permission('support.manage')
    )
  );

CREATE POLICY support_attachments_update_policy ON storage.objects
  FOR UPDATE TO authenticated
  USING (
    bucket_id = 'support-attachments'
    AND public.current_user_is_active()
    AND (storage.foldername(name))[1] = auth.uid()::text
    AND NOT EXISTS (
      SELECT 1
      FROM public.support_tickets st
      WHERE st.id::text = (storage.foldername(name))[2]
        AND st.status IN (
          'resolved'::public.ticket_status,
          'closed'::public.ticket_status
        )
    )
  )
  WITH CHECK (
    bucket_id = 'support-attachments'
    AND public.current_user_is_active()
    AND (storage.foldername(name))[1] = auth.uid()::text
    AND pg_catalog.position('..' in name) = 0
    AND NOT EXISTS (
      SELECT 1
      FROM public.support_tickets st
      WHERE st.id::text = (storage.foldername(name))[2]
        AND st.status IN (
          'resolved'::public.ticket_status,
          'closed'::public.ticket_status
        )
    )
  );

CREATE POLICY support_attachments_delete_policy ON storage.objects
  FOR DELETE TO authenticated
  USING (
    bucket_id = 'support-attachments'
    AND public.current_user_is_active()
    AND (storage.foldername(name))[1] = auth.uid()::text
    AND NOT EXISTS (
      SELECT 1
      FROM public.support_tickets st
      WHERE st.id::text = (storage.foldername(name))[2]
        AND st.status IN (
          'resolved'::public.ticket_status,
          'closed'::public.ticket_status
        )
    )
  );
