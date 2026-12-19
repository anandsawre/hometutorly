-- Home Tutorly — Migration 0004: Tuition Requirements, Matching & Controlled State Machine
-- Sources: DATABASE_SCHEMA_V1.6.3.md §3D–§3E, §4 & §5 #2, RLS_SECURITY_MATRIX_V1.6.3.md §2–§3
-- NOTE: trg_matches_verify_unlock() is attached in 0005 after teacher_unlocks exists (zero forward refs).

-- ============================================================================
-- 1. Domain D Tables — Tuition Requirements (#14 - #16)
-- ============================================================================
CREATE TABLE public.tuition_requirements (
  id uuid PRIMARY KEY DEFAULT extensions.gen_random_uuid(),
  parent_id uuid NOT NULL REFERENCES public.parent_profiles(user_id) ON DELETE CASCADE,
  address_id uuid NOT NULL,
  student_grade text NOT NULL,
  board text NULL,
  budget_min numeric(10, 2) NULL CHECK (budget_min IS NULL OR budget_min >= 0),
  budget_max numeric(10, 2) NULL CHECK (
    budget_max IS NULL OR budget_min IS NULL OR budget_max >= budget_min
  ),
  sessions_per_week smallint NULL CHECK (sessions_per_week IS NULL OR sessions_per_week BETWEEN 1 AND 14),
  status public.requirement_status NOT NULL DEFAULT 'open',
  notes text NULL,
  created_at timestamptz NOT NULL DEFAULT pg_catalog.now(),
  updated_at timestamptz NOT NULL DEFAULT pg_catalog.now(),
  CONSTRAINT fk_tuition_req_address_parent
    FOREIGN KEY (address_id, parent_id)
    REFERENCES public.parent_addresses(id, parent_id),
  CONSTRAINT uq_tuition_req_id_parent UNIQUE (id, parent_id)
);

CREATE INDEX idx_tuition_req_parent ON public.tuition_requirements (parent_id);
CREATE INDEX idx_tuition_req_status ON public.tuition_requirements (status);

CREATE TRIGGER trg_tuition_requirements_updated_at
  BEFORE UPDATE ON public.tuition_requirements
  FOR EACH ROW
  EXECUTE FUNCTION public.trg_touch_updated_at();

CREATE TABLE public.tuition_subjects (
  id uuid PRIMARY KEY DEFAULT extensions.gen_random_uuid(),
  requirement_id uuid NOT NULL REFERENCES public.tuition_requirements(id) ON DELETE CASCADE,
  subject_name text NOT NULL
);

CREATE UNIQUE INDEX uq_tuition_subject
  ON public.tuition_subjects (requirement_id, pg_catalog.lower(subject_name));

CREATE TABLE public.tuition_preferences (
  requirement_id uuid PRIMARY KEY REFERENCES public.tuition_requirements(id) ON DELETE CASCADE,
  preferred_gender text NULL,
  preferred_days smallint[] NULL,
  preferred_time_slot text NULL,
  mode text NULL CHECK (mode IS NULL OR mode IN ('home', 'online', 'both')),
  preferred_language text NULL
);

-- ============================================================================
-- 2. Domain E Tables — Matching & Immutable History (#17 - #18)
-- ============================================================================
CREATE TABLE public.matches (
  id uuid PRIMARY KEY DEFAULT extensions.gen_random_uuid(),
  requirement_id uuid NOT NULL,
  parent_id uuid NOT NULL REFERENCES public.parent_profiles(user_id),
  teacher_id uuid NOT NULL REFERENCES public.teacher_profiles(user_id),
  status public.match_status NOT NULL DEFAULT 'proposed',
  match_score numeric(5, 2) NULL,
  initiated_by uuid NULL REFERENCES public.profiles(id),
  created_at timestamptz NOT NULL DEFAULT pg_catalog.now(),
  updated_at timestamptz NOT NULL DEFAULT pg_catalog.now(),
  CONSTRAINT fk_matches_requirement_parent
    FOREIGN KEY (requirement_id, parent_id)
    REFERENCES public.tuition_requirements(id, parent_id),
  CONSTRAINT chk_matches_no_self_match CHECK (parent_id <> teacher_id),
  CONSTRAINT uq_matches_req_teacher UNIQUE (requirement_id, teacher_id),
  CONSTRAINT uq_matches_id_teacher UNIQUE (id, teacher_id)
);

CREATE INDEX idx_matches_parent ON public.matches (parent_id);
CREATE INDEX idx_matches_teacher ON public.matches (teacher_id);

CREATE TABLE public.match_status_history (
  id uuid PRIMARY KEY DEFAULT extensions.gen_random_uuid(),
  match_id uuid NOT NULL REFERENCES public.matches(id) ON DELETE CASCADE,
  from_status public.match_status NULL,
  to_status public.match_status NOT NULL,
  changed_by uuid NULL REFERENCES public.profiles(id),
  reason text NULL,
  created_at timestamptz NOT NULL DEFAULT pg_catalog.now()
);

CREATE INDEX idx_match_history_match ON public.match_status_history (match_id);

-- ============================================================================
-- 3. Matching State Machine Triggers & Controlled Transition RPC (4 SECURITY DEFINER)
-- ============================================================================
CREATE OR REPLACE FUNCTION public.trg_matches_validate_transition()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
BEGIN
  IF OLD.status IN (
    'rejected'::public.match_status,
    'cancelled'::public.match_status,
    'completed'::public.match_status
  ) AND NEW.status IS DISTINCT FROM OLD.status THEN
    RAISE EXCEPTION 'Cannot transition match out of terminal status %', OLD.status
      USING ERRCODE = '23514';
  END IF;

  NEW.updated_at := pg_catalog.now();
  RETURN NEW;
END;
$$;
ALTER FUNCTION public.trg_matches_validate_transition() OWNER TO postgres;
REVOKE ALL ON FUNCTION public.trg_matches_validate_transition() FROM PUBLIC, anon, authenticated;

CREATE TRIGGER trg_matches_validate_transition
  BEFORE UPDATE OF status ON public.matches
  FOR EACH ROW
  EXECUTE FUNCTION public.trg_matches_validate_transition();

CREATE OR REPLACE FUNCTION public.trg_matches_log_status_history()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_reason text;
BEGIN
  IF TG_OP = 'INSERT' OR (TG_OP = 'UPDATE' AND NEW.status IS DISTINCT FROM OLD.status) THEN
    v_reason := NULLIF(pg_catalog.btrim(pg_catalog.current_setting('hometutorly.transition_reason', true)), '');
    INSERT INTO public.match_status_history (
      match_id,
      from_status,
      to_status,
      changed_by,
      reason
    )
    VALUES (
      NEW.id,
      CASE WHEN TG_OP = 'INSERT' THEN NULL ELSE OLD.status END,
      NEW.status,
      auth.uid(),
      v_reason
    );
  END IF;
  RETURN NEW;
END;
$$;
ALTER FUNCTION public.trg_matches_log_status_history() OWNER TO postgres;
REVOKE ALL ON FUNCTION public.trg_matches_log_status_history() FROM PUBLIC, anon, authenticated;

CREATE TRIGGER trg_matches_log_status_history
  AFTER INSERT OR UPDATE OF status ON public.matches
  FOR EACH ROW
  EXECUTE FUNCTION public.trg_matches_log_status_history();

CREATE OR REPLACE FUNCTION public.trg_match_status_history_immutable()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
BEGIN
  RAISE EXCEPTION 'match_status_history is append-only and immutable'
    USING ERRCODE = '42501';
END;
$$;
ALTER FUNCTION public.trg_match_status_history_immutable() OWNER TO postgres;
REVOKE ALL ON FUNCTION public.trg_match_status_history_immutable() FROM PUBLIC, anon, authenticated;

CREATE TRIGGER trg_match_status_history_immutable
  BEFORE UPDATE OR DELETE ON public.match_status_history
  FOR EACH ROW
  EXECUTE FUNCTION public.trg_match_status_history_immutable();

CREATE OR REPLACE FUNCTION public.transition_match_status(
  p_match_id uuid,
  p_to_status public.match_status,
  p_reason text DEFAULT NULL
)
RETURNS public.matches
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_exec_role text;
  v_match public.matches;
  v_is_service_or_matching_admin boolean;
BEGIN
  IF p_match_id IS NULL OR p_to_status IS NULL THEN
    RAISE EXCEPTION 'p_match_id and p_to_status are required' USING ERRCODE = '22023';
  END IF;

  v_exec_role := COALESCE(NULLIF(pg_catalog.current_setting('role', true), ''), 'none');

  IF v_exec_role <> 'service_role' AND auth.role() IS DISTINCT FROM 'service_role' THEN
    IF auth.uid() IS NULL OR NOT public.current_user_is_active() THEN
      RAISE EXCEPTION 'Active authenticated user required' USING ERRCODE = '42501';
    END IF;
  END IF;

  IF p_to_status = 'contact_unlocked'::public.match_status THEN
    RAISE EXCEPTION 'contact_unlocked may only be entered via verified payment capture'
      USING ERRCODE = '42501';
  END IF;

  v_is_service_or_matching_admin :=
    v_exec_role = 'service_role'
    OR auth.role() = 'service_role'
    OR public.has_admin_permission('matching.manage');

  IF NOT v_is_service_or_matching_admin THEN
    -- C-02 PENDING APPROVAL: Parent & Teacher match transitions fail closed until approved.
    -- Authorize BEFORE locking/querying public.matches to avoid existence oracles & lock contention.
    RAISE EXCEPTION 'Participant match transitions are disabled pending business workflow approval (C-02)'
      USING ERRCODE = '42501';
  END IF;

  SELECT *
  INTO v_match
  FROM public.matches
  WHERE id = p_match_id
  FOR UPDATE;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Match % not found', p_match_id USING ERRCODE = '23514';
  END IF;

  IF v_match.status = p_to_status THEN
    RAISE EXCEPTION 'Match % is already in status %', p_match_id, p_to_status
      USING ERRCODE = '22023';
  END IF;

  PERFORM pg_catalog.set_config('hometutorly.transition_reason', COALESCE(p_reason, ''), true);

  UPDATE public.matches
  SET status = p_to_status,
      updated_at = pg_catalog.now()
  WHERE id = p_match_id
  RETURNING * INTO v_match;

  PERFORM pg_catalog.set_config('hometutorly.transition_reason', '', true);
  RETURN v_match;
END;
$$;
ALTER FUNCTION public.transition_match_status(uuid, public.match_status, text) OWNER TO postgres;
REVOKE ALL ON FUNCTION public.transition_match_status(uuid, public.match_status, text) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.transition_match_status(uuid, public.match_status, text) TO authenticated, service_role;

-- ============================================================================
-- 4. Table Grants & Narrowed RLS Policies (#14 - #18)
-- ============================================================================
ALTER TABLE public.tuition_requirements ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.tuition_subjects ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.tuition_preferences ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.matches ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.match_status_history ENABLE ROW LEVEL SECURITY;

-- tuition_requirements
GRANT SELECT, INSERT, UPDATE, DELETE ON public.tuition_requirements TO authenticated;
CREATE POLICY tuition_requirements_select_policy ON public.tuition_requirements
  FOR SELECT TO authenticated
  USING (
    parent_id = auth.uid()
    OR public.has_admin_permission('matching.manage')
    OR public.has_admin_permission('support.manage')
    OR (
      status = 'open'::public.requirement_status
      AND public.has_role('teacher'::public.app_role)
      AND public.current_user_is_active()
    )
  );
CREATE POLICY tuition_requirements_insert_policy ON public.tuition_requirements
  FOR INSERT TO authenticated
  WITH CHECK (parent_id = auth.uid() AND public.has_role('parent'::public.app_role));
CREATE POLICY tuition_requirements_update_policy ON public.tuition_requirements
  FOR UPDATE TO authenticated
  USING (parent_id = auth.uid())
  WITH CHECK (parent_id = auth.uid());
CREATE POLICY tuition_requirements_delete_policy ON public.tuition_requirements
  FOR DELETE TO authenticated
  USING (parent_id = auth.uid() AND status = 'draft'::public.requirement_status);

-- tuition_subjects
GRANT SELECT, INSERT, UPDATE, DELETE ON public.tuition_subjects TO authenticated;
CREATE POLICY tuition_subjects_select_policy ON public.tuition_subjects
  FOR SELECT TO authenticated
  USING (
    EXISTS (
      SELECT 1 FROM public.tuition_requirements tr
      WHERE tr.id = tuition_subjects.requirement_id
        AND (
          tr.parent_id = auth.uid()
          OR public.has_admin_permission('matching.manage')
          OR public.has_admin_permission('support.manage')
          OR (
            tr.status = 'open'::public.requirement_status
            AND public.has_role('teacher'::public.app_role)
            AND public.current_user_is_active()
          )
        )
    )
  );
CREATE POLICY tuition_subjects_insert_policy ON public.tuition_subjects
  FOR INSERT TO authenticated
  WITH CHECK (
    EXISTS (
      SELECT 1 FROM public.tuition_requirements tr
      WHERE tr.id = tuition_subjects.requirement_id
        AND tr.parent_id = auth.uid()
    )
  );
CREATE POLICY tuition_subjects_update_policy ON public.tuition_subjects
  FOR UPDATE TO authenticated
  USING (
    EXISTS (
      SELECT 1 FROM public.tuition_requirements tr
      WHERE tr.id = tuition_subjects.requirement_id
        AND tr.parent_id = auth.uid()
    )
  )
  WITH CHECK (
    EXISTS (
      SELECT 1 FROM public.tuition_requirements tr
      WHERE tr.id = tuition_subjects.requirement_id
        AND tr.parent_id = auth.uid()
    )
  );
CREATE POLICY tuition_subjects_delete_policy ON public.tuition_subjects
  FOR DELETE TO authenticated
  USING (
    EXISTS (
      SELECT 1 FROM public.tuition_requirements tr
      WHERE tr.id = tuition_subjects.requirement_id
        AND tr.parent_id = auth.uid()
    )
  );

-- tuition_preferences
GRANT SELECT, INSERT, UPDATE, DELETE ON public.tuition_preferences TO authenticated;
CREATE POLICY tuition_preferences_select_policy ON public.tuition_preferences
  FOR SELECT TO authenticated
  USING (
    EXISTS (
      SELECT 1 FROM public.tuition_requirements tr
      WHERE tr.id = tuition_preferences.requirement_id
        AND (
          tr.parent_id = auth.uid()
          OR public.has_admin_permission('matching.manage')
          OR public.has_admin_permission('support.manage')
          OR (
            tr.status = 'open'::public.requirement_status
            AND public.has_role('teacher'::public.app_role)
            AND public.current_user_is_active()
          )
        )
    )
  );
CREATE POLICY tuition_preferences_insert_policy ON public.tuition_preferences
  FOR INSERT TO authenticated
  WITH CHECK (
    EXISTS (
      SELECT 1 FROM public.tuition_requirements tr
      WHERE tr.id = tuition_preferences.requirement_id
        AND tr.parent_id = auth.uid()
    )
  );
CREATE POLICY tuition_preferences_update_policy ON public.tuition_preferences
  FOR UPDATE TO authenticated
  USING (
    EXISTS (
      SELECT 1 FROM public.tuition_requirements tr
      WHERE tr.id = tuition_preferences.requirement_id
        AND tr.parent_id = auth.uid()
    )
  )
  WITH CHECK (
    EXISTS (
      SELECT 1 FROM public.tuition_requirements tr
      WHERE tr.id = tuition_preferences.requirement_id
        AND tr.parent_id = auth.uid()
    )
  );
CREATE POLICY tuition_preferences_delete_policy ON public.tuition_preferences
  FOR DELETE TO authenticated
  USING (
    EXISTS (
      SELECT 1 FROM public.tuition_requirements tr
      WHERE tr.id = tuition_preferences.requirement_id
        AND tr.parent_id = auth.uid()
    )
  );

-- matches
GRANT SELECT, UPDATE ON public.matches TO authenticated;
CREATE POLICY matches_select_policy ON public.matches
  FOR SELECT TO authenticated
  USING (
    parent_id = auth.uid()
    OR teacher_id = auth.uid()
    OR public.has_admin_permission('matching.manage')
    OR public.has_admin_permission('support.manage')
    OR public.has_admin_permission('payments.read')
  );
CREATE POLICY matches_update_policy ON public.matches
  FOR UPDATE TO authenticated
  USING (public.has_admin_permission('matching.manage'))
  WITH CHECK (public.has_admin_permission('matching.manage'));

-- match_status_history
GRANT SELECT ON public.match_status_history TO authenticated;
CREATE POLICY match_status_history_select_policy ON public.match_status_history
  FOR SELECT TO authenticated
  USING (
    public.has_admin_permission('matching.manage')
    OR public.has_admin_permission('support.manage')
    OR EXISTS (
      SELECT 1 FROM public.matches m
      WHERE m.id = match_status_history.match_id
        AND (m.parent_id = auth.uid() OR m.teacher_id = auth.uid())
    )
  );
