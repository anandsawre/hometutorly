-- Home Tutorly — Migration 0003: Parent & Teacher Domains + Teacher Discovery RPC
-- Sources: DATABASE_SCHEMA_V1.6.3.md §3B–§3C & §5 #1, RLS_SECURITY_MATRIX_V1.6.3.md §2–§3

-- ============================================================================
-- 1. Domain B Tables — Parent Management (#5 - #7)
-- ============================================================================
CREATE TABLE public.parent_profiles (
  user_id uuid PRIMARY KEY REFERENCES public.profiles(id) ON DELETE CASCADE,
  guardian_relation text NULL,
  emergency_contact_phone text NULL,
  created_at timestamptz NOT NULL DEFAULT pg_catalog.now(),
  updated_at timestamptz NOT NULL DEFAULT pg_catalog.now()
);

CREATE TRIGGER trg_parent_profiles_updated_at
  BEFORE UPDATE ON public.parent_profiles
  FOR EACH ROW
  EXECUTE FUNCTION public.trg_touch_updated_at();

CREATE TABLE public.parent_addresses (
  id uuid PRIMARY KEY DEFAULT extensions.gen_random_uuid(),
  parent_id uuid NOT NULL REFERENCES public.parent_profiles(user_id) ON DELETE CASCADE,
  label text NOT NULL DEFAULT 'Home',
  address_line_1 text NOT NULL,
  address_line_2 text NULL,
  city text NOT NULL,
  state text NOT NULL,
  postal_code text NOT NULL,
  latitude double precision NOT NULL CHECK (latitude BETWEEN -90 AND 90),
  longitude double precision NOT NULL CHECK (longitude BETWEEN -180 AND 180),
  location extensions.geography(Point, 4326) GENERATED ALWAYS AS (
    extensions.ST_SetSRID(extensions.ST_MakePoint(longitude, latitude), 4326)::extensions.geography
  ) STORED,
  is_primary boolean NOT NULL DEFAULT false,
  created_at timestamptz NOT NULL DEFAULT pg_catalog.now(),
  CONSTRAINT uq_parent_addresses_id_parent UNIQUE (id, parent_id)
);

CREATE INDEX idx_parent_addresses_parent ON public.parent_addresses (parent_id);
CREATE INDEX idx_parent_addresses_geo ON public.parent_addresses USING GIST (location);

CREATE TABLE public.parent_preferences (
  parent_id uuid PRIMARY KEY REFERENCES public.parent_profiles(user_id) ON DELETE CASCADE,
  preferred_tutor_gender text NULL,
  preferred_mode text NULL CHECK (preferred_mode IS NULL OR preferred_mode IN ('home', 'online', 'both')),
  preferred_language text NULL,
  max_distance_km integer NULL CHECK (max_distance_km IS NULL OR max_distance_km > 0),
  updated_at timestamptz NOT NULL DEFAULT pg_catalog.now()
);

CREATE TRIGGER trg_parent_preferences_updated_at
  BEFORE UPDATE ON public.parent_preferences
  FOR EACH ROW
  EXECUTE FUNCTION public.trg_touch_updated_at();

-- ============================================================================
-- 2. Domain C Tables — Teacher Management (#8 - #13)
-- ============================================================================
CREATE TABLE public.teacher_profiles (
  user_id uuid PRIMARY KEY REFERENCES public.profiles(id) ON DELETE CASCADE,
  headline text NULL,
  bio text NULL,
  verification_status public.verification_status NOT NULL DEFAULT 'unsubmitted',
  verified_at timestamptz NULL,
  verified_by uuid NULL REFERENCES public.profiles(id),
  rejection_reason text NULL,
  base_city text NULL,
  base_latitude double precision NULL CHECK (base_latitude IS NULL OR base_latitude BETWEEN -90 AND 90),
  base_longitude double precision NULL CHECK (base_longitude IS NULL OR base_longitude BETWEEN -180 AND 180),
  base_location extensions.geography(Point, 4326) GENERATED ALWAYS AS (
    CASE
      WHEN base_latitude IS NOT NULL AND base_longitude IS NOT NULL
      THEN extensions.ST_SetSRID(extensions.ST_MakePoint(base_longitude, base_latitude), 4326)::extensions.geography
      ELSE NULL
    END
  ) STORED,
  service_radius_km integer NOT NULL DEFAULT 10 CHECK (service_radius_km > 0 AND service_radius_km <= 100),
  hourly_rate_min numeric(10, 2) NULL CHECK (hourly_rate_min IS NULL OR hourly_rate_min >= 0),
  hourly_rate_max numeric(10, 2) NULL CHECK (
    hourly_rate_max IS NULL OR hourly_rate_min IS NULL OR hourly_rate_max >= hourly_rate_min
  ),
  is_accepting_students boolean NOT NULL DEFAULT true,
  created_at timestamptz NOT NULL DEFAULT pg_catalog.now(),
  updated_at timestamptz NOT NULL DEFAULT pg_catalog.now()
);

CREATE INDEX idx_teacher_profiles_verification ON public.teacher_profiles (verification_status);
CREATE INDEX idx_teacher_profiles_city ON public.teacher_profiles (base_city);
CREATE INDEX idx_teacher_profiles_geo ON public.teacher_profiles USING GIST (base_location);

CREATE TABLE public.teacher_qualifications (
  id uuid PRIMARY KEY DEFAULT extensions.gen_random_uuid(),
  teacher_id uuid NOT NULL REFERENCES public.teacher_profiles(user_id) ON DELETE CASCADE,
  degree text NOT NULL,
  institution text NOT NULL,
  graduation_year smallint NULL,
  certificate_path text NULL,
  created_at timestamptz NOT NULL DEFAULT pg_catalog.now()
);

CREATE INDEX idx_teacher_qualifications_teacher ON public.teacher_qualifications (teacher_id);

CREATE TABLE public.teacher_experience (
  id uuid PRIMARY KEY DEFAULT extensions.gen_random_uuid(),
  teacher_id uuid NOT NULL REFERENCES public.teacher_profiles(user_id) ON DELETE CASCADE,
  organization text NOT NULL,
  role_title text NOT NULL,
  start_date date NOT NULL,
  end_date date NULL CHECK (end_date IS NULL OR end_date >= start_date),
  description text NULL,
  created_at timestamptz NOT NULL DEFAULT pg_catalog.now()
);

CREATE INDEX idx_teacher_experience_teacher ON public.teacher_experience (teacher_id);

CREATE TABLE public.teacher_subjects (
  id uuid PRIMARY KEY DEFAULT extensions.gen_random_uuid(),
  teacher_id uuid NOT NULL REFERENCES public.teacher_profiles(user_id) ON DELETE CASCADE,
  subject_name text NOT NULL,
  grade_level text NOT NULL,
  board text NULL
);

CREATE UNIQUE INDEX uq_teacher_subject
  ON public.teacher_subjects (
    teacher_id,
    pg_catalog.lower(subject_name),
    pg_catalog.lower(grade_level),
    pg_catalog.coalesce(pg_catalog.lower(board), '')
  );
CREATE INDEX idx_teacher_subjects_lookup ON public.teacher_subjects (subject_name, grade_level);

CREATE TABLE public.teacher_availability (
  id uuid PRIMARY KEY DEFAULT extensions.gen_random_uuid(),
  teacher_id uuid NOT NULL REFERENCES public.teacher_profiles(user_id) ON DELETE CASCADE,
  day_of_week smallint NOT NULL CHECK (day_of_week BETWEEN 0 AND 6),
  start_time time NOT NULL,
  end_time time NOT NULL CHECK (end_time > start_time)
);

CREATE INDEX idx_teacher_availability_teacher ON public.teacher_availability (teacher_id);

CREATE TABLE public.teacher_documents (
  id uuid PRIMARY KEY DEFAULT extensions.gen_random_uuid(),
  teacher_id uuid NOT NULL REFERENCES public.teacher_profiles(user_id) ON DELETE CASCADE,
  document_type text NOT NULL,
  storage_bucket text NOT NULL CHECK (
    storage_bucket IN ('teacher-documents', 'qualification-certificates')
  ),
  storage_path text NOT NULL UNIQUE,
  status public.verification_status NOT NULL DEFAULT 'pending',
  reviewed_by uuid NULL REFERENCES public.profiles(id),
  reviewed_at timestamptz NULL,
  review_notes text NULL,
  created_at timestamptz NOT NULL DEFAULT pg_catalog.now()
);

CREATE INDEX idx_teacher_documents_teacher ON public.teacher_documents (teacher_id);
CREATE INDEX idx_teacher_documents_status ON public.teacher_documents (status);

-- ============================================================================
-- 3. Teacher Profile Guard Trigger & Approved Teacher Listing RPC (2 SECURITY DEFINER)
-- ============================================================================
CREATE OR REPLACE FUNCTION public.trg_teacher_profiles_guard()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_exec_role text;
  v_is_verifier boolean;
BEGIN
  IF NEW.user_id IS DISTINCT FROM OLD.user_id THEN
    RAISE EXCEPTION 'teacher_profiles.user_id is immutable' USING ERRCODE = '42501';
  END IF;

  -- Never use current_user inside SECURITY DEFINER (it is always 'postgres').
  v_exec_role := pg_catalog.coalesce(NULLIF(pg_catalog.current_setting('role', true), ''), 'none');
  v_is_verifier :=
    (v_exec_role IN ('none', 'postgres', 'supabase_admin') AND auth.uid() IS NULL)
    OR v_exec_role = 'service_role'
    OR auth.role() = 'service_role'
    OR public.has_admin_permission('teachers.verify');

  IF NOT v_is_verifier THEN
    IF NEW.verification_status IS DISTINCT FROM OLD.verification_status
       OR NEW.verified_at IS DISTINCT FROM OLD.verified_at
       OR NEW.verified_by IS DISTINCT FROM OLD.verified_by
       OR NEW.rejection_reason IS DISTINCT FROM OLD.rejection_reason THEN
      RAISE EXCEPTION 'Only teachers.verify administrators may alter verification fields'
        USING ERRCODE = '42501';
    END IF;
  END IF;

  NEW.updated_at := pg_catalog.now();
  RETURN NEW;
END;
$$;
ALTER FUNCTION public.trg_teacher_profiles_guard() OWNER TO postgres;
REVOKE ALL ON FUNCTION public.trg_teacher_profiles_guard() FROM PUBLIC, anon, authenticated;

CREATE TRIGGER trg_teacher_profiles_guard
  BEFORE UPDATE ON public.teacher_profiles
  FOR EACH ROW
  EXECUTE FUNCTION public.trg_teacher_profiles_guard();

CREATE OR REPLACE FUNCTION public.list_approved_teachers(
  p_subject text DEFAULT NULL,
  p_grade_level text DEFAULT NULL,
  p_city text DEFAULT NULL,
  p_limit integer DEFAULT 20,
  p_offset integer DEFAULT 0
)
RETURNS TABLE (
  teacher_id uuid,
  full_name text,
  avatar_path text,
  headline text,
  bio text,
  base_city text,
  service_radius_km integer,
  hourly_rate_min numeric(10, 2),
  hourly_rate_max numeric(10, 2),
  is_accepting_students boolean,
  subjects jsonb
)
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path = ''
AS $$
BEGIN
  IF auth.uid() IS NULL THEN
    RAISE EXCEPTION 'Authentication required to list approved teachers' USING ERRCODE = '42501';
  END IF;

  IF NOT public.current_user_is_active() THEN
    RAISE EXCEPTION 'Account is not active' USING ERRCODE = '42501';
  END IF;

  IF p_limit IS NULL OR p_limit < 1 OR p_limit > 50 OR p_offset IS NULL OR p_offset < 0 THEN
    RAISE EXCEPTION 'Invalid pagination bounds (p_limit 1..50, p_offset >= 0)' USING ERRCODE = '22023';
  END IF;

  RETURN QUERY
  SELECT
    tp.user_id AS teacher_id,
    p.full_name,
    p.avatar_path,
    tp.headline,
    tp.bio,
    tp.base_city,
    tp.service_radius_km,
    tp.hourly_rate_min,
    tp.hourly_rate_max,
    tp.is_accepting_students,
    COALESCE(
      (
        SELECT pg_catalog.jsonb_agg(
          pg_catalog.jsonb_build_object(
            'subject_name', ts.subject_name,
            'grade_level', ts.grade_level,
            'board', ts.board
          )
          ORDER BY ts.subject_name, ts.grade_level
        )
        FROM public.teacher_subjects ts
        WHERE ts.teacher_id = tp.user_id
      ),
      '[]'::jsonb
    ) AS subjects
  FROM public.teacher_profiles tp
  JOIN public.profiles p ON p.id = tp.user_id
  WHERE p.status = 'active'::public.account_status
    AND tp.verification_status = 'approved'::public.verification_status
    AND tp.is_accepting_students = true
    AND (
      p_city IS NULL
      OR pg_catalog.lower(COALESCE(tp.base_city, '')) = pg_catalog.lower(pg_catalog.btrim(p_city))
    )
    AND (
      (p_subject IS NULL AND p_grade_level IS NULL)
      OR EXISTS (
        SELECT 1
        FROM public.teacher_subjects ts2
        WHERE ts2.teacher_id = tp.user_id
          AND (p_subject IS NULL OR pg_catalog.lower(ts2.subject_name) = pg_catalog.lower(pg_catalog.btrim(p_subject)))
          AND (p_grade_level IS NULL OR pg_catalog.lower(ts2.grade_level) = pg_catalog.lower(pg_catalog.btrim(p_grade_level)))
      )
    )
  ORDER BY tp.updated_at DESC, tp.user_id
  LIMIT p_limit
  OFFSET p_offset;
END;
$$;
ALTER FUNCTION public.list_approved_teachers(text, text, text, integer, integer) OWNER TO postgres;
REVOKE ALL ON FUNCTION public.list_approved_teachers(text, text, text, integer, integer) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.list_approved_teachers(text, text, text, integer, integer) TO authenticated, service_role;

-- ============================================================================
-- 4. Table Grants & Narrowed RLS Policies (#5 - #13)
-- ============================================================================
ALTER TABLE public.parent_profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.parent_addresses ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.parent_preferences ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.teacher_profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.teacher_qualifications ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.teacher_experience ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.teacher_subjects ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.teacher_availability ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.teacher_documents ENABLE ROW LEVEL SECURITY;

-- parent_profiles
GRANT SELECT, INSERT, UPDATE ON public.parent_profiles TO authenticated;
CREATE POLICY parent_profiles_select_policy ON public.parent_profiles
  FOR SELECT TO authenticated
  USING (
    user_id = auth.uid()
    OR public.has_admin_permission('users.manage')
    OR public.has_admin_permission('matching.manage')
    OR public.has_admin_permission('support.manage')
  );
CREATE POLICY parent_profiles_insert_policy ON public.parent_profiles
  FOR INSERT TO authenticated
  WITH CHECK (user_id = auth.uid() AND public.has_role('parent'::public.app_role));
CREATE POLICY parent_profiles_update_policy ON public.parent_profiles
  FOR UPDATE TO authenticated
  USING (user_id = auth.uid() AND public.current_user_is_active())
  WITH CHECK (user_id = auth.uid() AND public.current_user_is_active());

-- parent_addresses
GRANT SELECT, INSERT, UPDATE, DELETE ON public.parent_addresses TO authenticated;
CREATE POLICY parent_addresses_select_policy ON public.parent_addresses
  FOR SELECT TO authenticated
  USING (
    parent_id = auth.uid()
    OR public.has_admin_permission('users.manage')
    OR public.has_admin_permission('matching.manage')
  );
CREATE POLICY parent_addresses_insert_policy ON public.parent_addresses
  FOR INSERT TO authenticated
  WITH CHECK (parent_id = auth.uid() AND public.has_role('parent'::public.app_role));
CREATE POLICY parent_addresses_update_policy ON public.parent_addresses
  FOR UPDATE TO authenticated
  USING (parent_id = auth.uid())
  WITH CHECK (parent_id = auth.uid());
CREATE POLICY parent_addresses_delete_policy ON public.parent_addresses
  FOR DELETE TO authenticated
  USING (parent_id = auth.uid());

-- parent_preferences
GRANT SELECT, INSERT, UPDATE, DELETE ON public.parent_preferences TO authenticated;
CREATE POLICY parent_preferences_select_policy ON public.parent_preferences
  FOR SELECT TO authenticated
  USING (
    parent_id = auth.uid()
    OR public.has_admin_permission('users.manage')
    OR public.has_admin_permission('matching.manage')
  );
CREATE POLICY parent_preferences_insert_policy ON public.parent_preferences
  FOR INSERT TO authenticated
  WITH CHECK (parent_id = auth.uid() AND public.has_role('parent'::public.app_role));
CREATE POLICY parent_preferences_update_policy ON public.parent_preferences
  FOR UPDATE TO authenticated
  USING (parent_id = auth.uid())
  WITH CHECK (parent_id = auth.uid());
CREATE POLICY parent_preferences_delete_policy ON public.parent_preferences
  FOR DELETE TO authenticated
  USING (parent_id = auth.uid());

-- teacher_profiles
GRANT SELECT, INSERT, UPDATE ON public.teacher_profiles TO authenticated;
CREATE POLICY teacher_profiles_select_policy ON public.teacher_profiles
  FOR SELECT TO authenticated
  USING (
    user_id = auth.uid()
    OR public.has_admin_permission('teachers.verify')
    OR public.has_admin_permission('users.manage')
    OR public.has_admin_permission('matching.manage')
    OR (verification_status = 'approved'::public.verification_status AND public.current_user_is_active())
  );
CREATE POLICY teacher_profiles_insert_policy ON public.teacher_profiles
  FOR INSERT TO authenticated
  WITH CHECK (user_id = auth.uid() AND public.has_role('teacher'::public.app_role));
CREATE POLICY teacher_profiles_update_policy ON public.teacher_profiles
  FOR UPDATE TO authenticated
  USING (
    (user_id = auth.uid() AND public.current_user_is_active())
    OR public.has_admin_permission('teachers.verify')
  )
  WITH CHECK (
    (user_id = auth.uid() AND public.current_user_is_active())
    OR public.has_admin_permission('teachers.verify')
  );

-- teacher_qualifications
GRANT SELECT, INSERT, UPDATE, DELETE ON public.teacher_qualifications TO authenticated;
CREATE POLICY teacher_qualifications_select_policy ON public.teacher_qualifications
  FOR SELECT TO authenticated
  USING (
    teacher_id = auth.uid()
    OR public.has_admin_permission('teachers.verify')
    OR (
      public.current_user_is_active()
      AND EXISTS (
        SELECT 1 FROM public.teacher_profiles tp
        WHERE tp.user_id = teacher_qualifications.teacher_id
          AND tp.verification_status = 'approved'::public.verification_status
      )
    )
  );
CREATE POLICY teacher_qualifications_insert_policy ON public.teacher_qualifications
  FOR INSERT TO authenticated
  WITH CHECK (teacher_id = auth.uid() AND public.has_role('teacher'::public.app_role));
CREATE POLICY teacher_qualifications_update_policy ON public.teacher_qualifications
  FOR UPDATE TO authenticated
  USING (teacher_id = auth.uid())
  WITH CHECK (teacher_id = auth.uid());
CREATE POLICY teacher_qualifications_delete_policy ON public.teacher_qualifications
  FOR DELETE TO authenticated
  USING (teacher_id = auth.uid());

-- teacher_experience
GRANT SELECT, INSERT, UPDATE, DELETE ON public.teacher_experience TO authenticated;
CREATE POLICY teacher_experience_select_policy ON public.teacher_experience
  FOR SELECT TO authenticated
  USING (
    teacher_id = auth.uid()
    OR public.has_admin_permission('teachers.verify')
    OR (
      public.current_user_is_active()
      AND EXISTS (
        SELECT 1 FROM public.teacher_profiles tp
        WHERE tp.user_id = teacher_experience.teacher_id
          AND tp.verification_status = 'approved'::public.verification_status
      )
    )
  );
CREATE POLICY teacher_experience_insert_policy ON public.teacher_experience
  FOR INSERT TO authenticated
  WITH CHECK (teacher_id = auth.uid() AND public.has_role('teacher'::public.app_role));
CREATE POLICY teacher_experience_update_policy ON public.teacher_experience
  FOR UPDATE TO authenticated
  USING (teacher_id = auth.uid())
  WITH CHECK (teacher_id = auth.uid());
CREATE POLICY teacher_experience_delete_policy ON public.teacher_experience
  FOR DELETE TO authenticated
  USING (teacher_id = auth.uid());

-- teacher_subjects
GRANT SELECT, INSERT, UPDATE, DELETE ON public.teacher_subjects TO authenticated;
CREATE POLICY teacher_subjects_select_policy ON public.teacher_subjects
  FOR SELECT TO authenticated
  USING (
    teacher_id = auth.uid()
    OR public.has_admin_permission('teachers.verify')
    OR (
      public.current_user_is_active()
      AND EXISTS (
        SELECT 1 FROM public.teacher_profiles tp
        WHERE tp.user_id = teacher_subjects.teacher_id
          AND tp.verification_status = 'approved'::public.verification_status
      )
    )
  );
CREATE POLICY teacher_subjects_insert_policy ON public.teacher_subjects
  FOR INSERT TO authenticated
  WITH CHECK (teacher_id = auth.uid() AND public.has_role('teacher'::public.app_role));
CREATE POLICY teacher_subjects_update_policy ON public.teacher_subjects
  FOR UPDATE TO authenticated
  USING (teacher_id = auth.uid())
  WITH CHECK (teacher_id = auth.uid());
CREATE POLICY teacher_subjects_delete_policy ON public.teacher_subjects
  FOR DELETE TO authenticated
  USING (teacher_id = auth.uid());

-- teacher_availability
GRANT SELECT, INSERT, UPDATE, DELETE ON public.teacher_availability TO authenticated;
CREATE POLICY teacher_availability_select_policy ON public.teacher_availability
  FOR SELECT TO authenticated
  USING (
    teacher_id = auth.uid()
    OR public.has_admin_permission('teachers.verify')
    OR (
      public.current_user_is_active()
      AND EXISTS (
        SELECT 1 FROM public.teacher_profiles tp
        WHERE tp.user_id = teacher_availability.teacher_id
          AND tp.verification_status = 'approved'::public.verification_status
      )
    )
  );
CREATE POLICY teacher_availability_insert_policy ON public.teacher_availability
  FOR INSERT TO authenticated
  WITH CHECK (teacher_id = auth.uid() AND public.has_role('teacher'::public.app_role));
CREATE POLICY teacher_availability_update_policy ON public.teacher_availability
  FOR UPDATE TO authenticated
  USING (teacher_id = auth.uid())
  WITH CHECK (teacher_id = auth.uid());
CREATE POLICY teacher_availability_delete_policy ON public.teacher_availability
  FOR DELETE TO authenticated
  USING (teacher_id = auth.uid());

-- teacher_documents
GRANT SELECT, INSERT, UPDATE, DELETE ON public.teacher_documents TO authenticated;
CREATE POLICY teacher_documents_select_policy ON public.teacher_documents
  FOR SELECT TO authenticated
  USING (teacher_id = auth.uid() OR public.has_admin_permission('teachers.verify'));
CREATE POLICY teacher_documents_insert_policy ON public.teacher_documents
  FOR INSERT TO authenticated
  WITH CHECK (teacher_id = auth.uid() AND public.has_role('teacher'::public.app_role));
CREATE POLICY teacher_documents_update_policy ON public.teacher_documents
  FOR UPDATE TO authenticated
  USING (public.has_admin_permission('teachers.verify'))
  WITH CHECK (public.has_admin_permission('teachers.verify'));
CREATE POLICY teacher_documents_delete_policy ON public.teacher_documents
  FOR DELETE TO authenticated
  USING (
    teacher_id = auth.uid()
    AND status IN (
      'pending'::public.verification_status,
      'rejected'::public.verification_status,
      'resubmission_required'::public.verification_status
    )
  );
