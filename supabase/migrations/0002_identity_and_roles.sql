-- Home Tutorly — Migration 0002: Identity, Roles, Settings, Schema Privileges & Core Helpers
-- Sources: DATABASE_SCHEMA_V1.6.3.md §3A, RLS_SECURITY_MATRIX_V1.6.3.md §1–§3

-- ============================================================================
-- 1. Schema Privileges & Fail-Closed Default ACLs (Layer 1A)
-- ============================================================================
REVOKE ALL ON SCHEMA public FROM PUBLIC, anon;
REVOKE CREATE ON SCHEMA public FROM PUBLIC, anon, authenticated;
GRANT USAGE ON SCHEMA public TO authenticated, service_role;

REVOKE ALL ON ALL TABLES IN SCHEMA public FROM PUBLIC, anon;
REVOKE ALL ON ALL FUNCTIONS IN SCHEMA public FROM PUBLIC, anon;
REVOKE ALL ON ALL SEQUENCES IN SCHEMA public FROM PUBLIC, anon;

GRANT ALL ON ALL TABLES IN SCHEMA public TO service_role;
GRANT ALL ON ALL FUNCTIONS IN SCHEMA public TO service_role;
GRANT ALL ON ALL SEQUENCES IN SCHEMA public TO service_role;

ALTER DEFAULT PRIVILEGES IN SCHEMA public REVOKE ALL ON TABLES FROM PUBLIC, anon, authenticated;
ALTER DEFAULT PRIVILEGES IN SCHEMA public REVOKE ALL ON FUNCTIONS FROM PUBLIC, anon, authenticated;
ALTER DEFAULT PRIVILEGES IN SCHEMA public REVOKE ALL ON SEQUENCES FROM PUBLIC, anon, authenticated;
ALTER DEFAULT PRIVILEGES IN SCHEMA public GRANT ALL ON TABLES TO service_role;
ALTER DEFAULT PRIVILEGES IN SCHEMA public GRANT ALL ON FUNCTIONS TO service_role;
ALTER DEFAULT PRIVILEGES IN SCHEMA public GRANT ALL ON SEQUENCES TO service_role;

ALTER DEFAULT PRIVILEGES FOR ROLE postgres IN SCHEMA public REVOKE ALL ON TABLES FROM PUBLIC, anon, authenticated;
ALTER DEFAULT PRIVILEGES FOR ROLE postgres IN SCHEMA public REVOKE ALL ON FUNCTIONS FROM PUBLIC, anon, authenticated;
ALTER DEFAULT PRIVILEGES FOR ROLE postgres IN SCHEMA public REVOKE ALL ON SEQUENCES FROM PUBLIC, anon, authenticated;
ALTER DEFAULT PRIVILEGES FOR ROLE postgres IN SCHEMA public GRANT ALL ON TABLES TO service_role;
ALTER DEFAULT PRIVILEGES FOR ROLE postgres IN SCHEMA public GRANT ALL ON FUNCTIONS TO service_role;
ALTER DEFAULT PRIVILEGES FOR ROLE postgres IN SCHEMA public GRANT ALL ON SEQUENCES TO service_role;

-- Lightweight SECURITY INVOKER helper for updated_at columns on client-writable tables
CREATE OR REPLACE FUNCTION public.trg_touch_updated_at()
RETURNS trigger
LANGUAGE plpgsql
SECURITY INVOKER
SET search_path = ''
AS $$
BEGIN
  NEW.updated_at := pg_catalog.now();
  RETURN NEW;
END;
$$;
ALTER FUNCTION public.trg_touch_updated_at() OWNER TO postgres;
REVOKE ALL ON FUNCTION public.trg_touch_updated_at() FROM PUBLIC, anon, authenticated;

-- ============================================================================
-- 2. Domain A Tables (#1 - #4)
-- ============================================================================
CREATE TABLE public.profiles (
  id uuid PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
  email text NULL UNIQUE,
  phone text NULL UNIQUE,
  full_name text NOT NULL DEFAULT '',
  avatar_path text NULL,
  status public.account_status NOT NULL DEFAULT 'active',
  active_user_role public.app_role NULL CHECK (
    active_user_role IS NULL OR active_user_role IN ('parent', 'teacher')
  ),
  created_at timestamptz NOT NULL DEFAULT pg_catalog.now(),
  updated_at timestamptz NOT NULL DEFAULT pg_catalog.now(),
  CONSTRAINT chk_profiles_contact_identifier CHECK (email IS NOT NULL OR phone IS NOT NULL)
);

CREATE INDEX idx_profiles_status ON public.profiles (status);
CREATE INDEX idx_profiles_phone ON public.profiles (phone);

CREATE TABLE public.user_roles (
  id uuid PRIMARY KEY DEFAULT extensions.gen_random_uuid(),
  user_id uuid NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  role public.app_role NOT NULL,
  granted_by uuid NULL REFERENCES public.profiles(id),
  granted_at timestamptz NOT NULL DEFAULT pg_catalog.now(),
  revoked_at timestamptz NULL
);

CREATE UNIQUE INDEX uq_user_roles_active
  ON public.user_roles (user_id, role)
  WHERE revoked_at IS NULL;
CREATE INDEX idx_user_roles_user_id ON public.user_roles (user_id);
CREATE INDEX idx_user_roles_role ON public.user_roles (role);

CREATE TABLE public.admin_permissions (
  id uuid PRIMARY KEY DEFAULT extensions.gen_random_uuid(),
  user_id uuid NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  permission_key text NOT NULL CHECK (
    permission_key IN (
      'users.manage',
      'teachers.verify',
      'matching.manage',
      'payments.read',
      'payments.refund',
      'support.manage',
      'reviews.moderate'
    )
  ),
  granted_by uuid NULL REFERENCES public.profiles(id),
  created_at timestamptz NOT NULL DEFAULT pg_catalog.now(),
  CONSTRAINT uq_admin_permissions UNIQUE (user_id, permission_key)
);

CREATE INDEX idx_admin_permissions_user_id ON public.admin_permissions (user_id);

CREATE TABLE public.system_settings (
  key text PRIMARY KEY,
  value jsonb NOT NULL,
  description text NULL,
  updated_by uuid NULL REFERENCES public.profiles(id),
  updated_at timestamptz NOT NULL DEFAULT pg_catalog.now()
);

-- ============================================================================
-- 3. Authorization Helper Functions (4 SECURITY DEFINER, postgres, search_path='')
-- ============================================================================
CREATE OR REPLACE FUNCTION public.current_user_is_active()
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = ''
AS $$
  SELECT EXISTS (
    SELECT 1
    FROM public.profiles p
    WHERE p.id = auth.uid()
      AND p.status = 'active'
  );
$$;
ALTER FUNCTION public.current_user_is_active() OWNER TO postgres;
REVOKE ALL ON FUNCTION public.current_user_is_active() FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.current_user_is_active() TO authenticated, service_role;

CREATE OR REPLACE FUNCTION public.has_role(p_role public.app_role)
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = ''
AS $$
  SELECT
    p_role IS NOT NULL
    AND public.current_user_is_active()
    AND EXISTS (
      SELECT 1
      FROM public.user_roles ur
      WHERE ur.user_id = auth.uid()
        AND ur.role = p_role
        AND ur.revoked_at IS NULL
    );
$$;
ALTER FUNCTION public.has_role(public.app_role) OWNER TO postgres;
REVOKE ALL ON FUNCTION public.has_role(public.app_role) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.has_role(public.app_role) TO authenticated, service_role;

CREATE OR REPLACE FUNCTION public.is_admin()
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = ''
AS $$
  SELECT public.has_role('admin'::public.app_role)
      OR public.has_role('super_admin'::public.app_role);
$$;
ALTER FUNCTION public.is_admin() OWNER TO postgres;
REVOKE ALL ON FUNCTION public.is_admin() FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.is_admin() TO authenticated, service_role;

CREATE OR REPLACE FUNCTION public.has_admin_permission(p_permission_key text)
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = ''
AS $$
  SELECT
    public.has_role('super_admin'::public.app_role)
    OR (
      p_permission_key IS NOT NULL
      AND public.has_role('admin'::public.app_role)
      AND EXISTS (
        SELECT 1
        FROM public.admin_permissions ap
        WHERE ap.user_id = auth.uid()
          AND ap.permission_key = p_permission_key
      )
    );
$$;
ALTER FUNCTION public.has_admin_permission(text) OWNER TO postgres;
REVOKE ALL ON FUNCTION public.has_admin_permission(text) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.has_admin_permission(text) TO authenticated, service_role;

-- ============================================================================
-- 4. Triggers (3 SECURITY DEFINER triggers, trigger-only execution)
-- ============================================================================
CREATE OR REPLACE FUNCTION public.handle_new_user()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
BEGIN
  -- Always seed status='active' and ignore any client-supplied admin/role claims.
  INSERT INTO public.profiles (id, email, phone, full_name, status)
  VALUES (
    NEW.id,
    NULLIF(pg_catalog.btrim(NEW.email), ''),
    NULLIF(pg_catalog.btrim(NEW.phone), ''),
    COALESCE(NULLIF(pg_catalog.btrim(NEW.raw_user_meta_data->>'full_name'), ''), ''),
    'active'::public.account_status
  )
  ON CONFLICT (id) DO NOTHING;

  RETURN NEW;
END;
$$;
ALTER FUNCTION public.handle_new_user() OWNER TO postgres;
REVOKE ALL ON FUNCTION public.handle_new_user() FROM PUBLIC, anon, authenticated;

CREATE TRIGGER on_auth_user_created
  AFTER INSERT ON auth.users
  FOR EACH ROW
  EXECUTE FUNCTION public.handle_new_user();

CREATE OR REPLACE FUNCTION public.trg_profiles_guard()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_exec_role text;
  v_is_superuser_context boolean;
  v_is_service_role boolean;
  v_is_trusted boolean;
BEGIN
  IF NEW.id IS DISTINCT FROM OLD.id THEN
    RAISE EXCEPTION 'profiles.id is immutable' USING ERRCODE = '42501';
  END IF;

  -- Never use current_user inside SECURITY DEFINER (it is always 'postgres');
  -- inspect active session/PostgREST role GUC instead.
  v_exec_role := COALESCE(NULLIF(pg_catalog.current_setting('role', true), ''), 'none');
  v_is_superuser_context := (v_exec_role IN ('none', 'postgres', 'supabase_admin') AND auth.uid() IS NULL);
  v_is_service_role := (v_exec_role = 'service_role' OR auth.role() = 'service_role');

  v_is_trusted :=
    v_is_superuser_context
    OR v_is_service_role
    OR public.has_admin_permission('users.manage');

  IF NOT v_is_trusted THEN
    IF NEW.status IS DISTINCT FROM OLD.status THEN
      RAISE EXCEPTION 'Only users.manage administrators may modify profiles.status'
        USING ERRCODE = '42501';
    END IF;
    IF NEW.created_at IS DISTINCT FROM OLD.created_at THEN
      RAISE EXCEPTION 'profiles.created_at is immutable'
        USING ERRCODE = '42501';
    END IF;
  END IF;

  IF NEW.active_user_role IS NOT NULL
     AND NEW.active_user_role NOT IN ('parent'::public.app_role, 'teacher'::public.app_role) THEN
    RAISE EXCEPTION 'profiles.active_user_role must be parent or teacher (got %)', NEW.active_user_role
      USING ERRCODE = '23514';
  END IF;

  IF NEW.active_user_role IS NOT NULL
     AND NEW.active_user_role IS DISTINCT FROM OLD.active_user_role
     AND NOT v_is_superuser_context
     AND NOT v_is_service_role
     AND NOT public.has_role(NEW.active_user_role) THEN
    RAISE EXCEPTION 'Cannot select active_user_role % without holding an active role assignment', NEW.active_user_role
      USING ERRCODE = '42501';
  END IF;

  NEW.updated_at := pg_catalog.now();
  RETURN NEW;
END;
$$;
ALTER FUNCTION public.trg_profiles_guard() OWNER TO postgres;
REVOKE ALL ON FUNCTION public.trg_profiles_guard() FROM PUBLIC, anon, authenticated;

CREATE TRIGGER trg_profiles_guard
  BEFORE UPDATE ON public.profiles
  FOR EACH ROW
  EXECUTE FUNCTION public.trg_profiles_guard();

CREATE OR REPLACE FUNCTION public.trg_system_settings_validate_pricing()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_amount_raw text;
  v_amount bigint;
BEGIN
  IF NEW.key = 'contact_unlock_pricing' THEN
    IF NEW.value IS NULL
       OR pg_catalog.jsonb_typeof(NEW.value) <> 'object'
       OR COALESCE(NEW.value->>'currency', '') <> 'INR' THEN
      RAISE EXCEPTION 'contact_unlock_pricing must specify JSON object with currency INR'
        USING ERRCODE = '23514';
    END IF;

    v_amount_raw := NEW.value->>'amount_minor';
    IF v_amount_raw IS NULL OR v_amount_raw !~ '^[0-9]+$' THEN
      RAISE EXCEPTION 'contact_unlock_pricing must specify positive integer amount_minor'
        USING ERRCODE = '23514';
    END IF;

    v_amount := v_amount_raw::bigint;
    IF v_amount <= 0 THEN
      RAISE EXCEPTION 'contact_unlock_pricing.amount_minor must be > 0 (got %)', v_amount
        USING ERRCODE = '23514';
    END IF;
  END IF;

  NEW.updated_at := pg_catalog.now();
  RETURN NEW;
END;
$$;
ALTER FUNCTION public.trg_system_settings_validate_pricing() OWNER TO postgres;
REVOKE ALL ON FUNCTION public.trg_system_settings_validate_pricing() FROM PUBLIC, anon, authenticated;

CREATE TRIGGER trg_system_settings_validate_pricing
  BEFORE INSERT OR UPDATE ON public.system_settings
  FOR EACH ROW
  EXECUTE FUNCTION public.trg_system_settings_validate_pricing();

-- ============================================================================
-- 5. Table Grants & RLS Policies (#1 - #4)
-- ============================================================================
ALTER TABLE public.profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.user_roles ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.admin_permissions ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.system_settings ENABLE ROW LEVEL SECURITY;

-- profiles
GRANT SELECT, UPDATE ON public.profiles TO authenticated;
CREATE POLICY profiles_select_policy ON public.profiles
  FOR SELECT TO authenticated
  USING (
    id = auth.uid()
    OR public.has_admin_permission('users.manage')
    OR public.has_admin_permission('teachers.verify')
    OR public.has_admin_permission('matching.manage')
    OR public.has_admin_permission('support.manage')
  );
CREATE POLICY profiles_update_policy ON public.profiles
  FOR UPDATE TO authenticated
  USING (id = auth.uid() OR public.has_admin_permission('users.manage'))
  WITH CHECK (id = auth.uid() OR public.has_admin_permission('users.manage'));

-- user_roles
GRANT SELECT, INSERT, UPDATE, DELETE ON public.user_roles TO authenticated;
CREATE POLICY user_roles_select_policy ON public.user_roles
  FOR SELECT TO authenticated
  USING (user_id = auth.uid() OR public.has_admin_permission('users.manage'));
CREATE POLICY user_roles_insert_policy ON public.user_roles
  FOR INSERT TO authenticated
  WITH CHECK (public.has_role('super_admin'::public.app_role));
CREATE POLICY user_roles_update_policy ON public.user_roles
  FOR UPDATE TO authenticated
  USING (public.has_role('super_admin'::public.app_role))
  WITH CHECK (public.has_role('super_admin'::public.app_role));
CREATE POLICY user_roles_delete_policy ON public.user_roles
  FOR DELETE TO authenticated
  USING (public.has_role('super_admin'::public.app_role));

-- admin_permissions
GRANT SELECT, INSERT, UPDATE, DELETE ON public.admin_permissions TO authenticated;
CREATE POLICY admin_permissions_select_policy ON public.admin_permissions
  FOR SELECT TO authenticated
  USING (user_id = auth.uid() OR public.has_role('super_admin'::public.app_role));
CREATE POLICY admin_permissions_insert_policy ON public.admin_permissions
  FOR INSERT TO authenticated
  WITH CHECK (public.has_role('super_admin'::public.app_role));
CREATE POLICY admin_permissions_update_policy ON public.admin_permissions
  FOR UPDATE TO authenticated
  USING (public.has_role('super_admin'::public.app_role))
  WITH CHECK (public.has_role('super_admin'::public.app_role));
CREATE POLICY admin_permissions_delete_policy ON public.admin_permissions
  FOR DELETE TO authenticated
  USING (public.has_role('super_admin'::public.app_role));

-- system_settings
GRANT SELECT, INSERT, UPDATE, DELETE ON public.system_settings TO authenticated;
CREATE POLICY system_settings_select_policy ON public.system_settings
  FOR SELECT TO authenticated
  USING (
    public.has_role('super_admin'::public.app_role)
    OR public.has_admin_permission('payments.read')
  );
CREATE POLICY system_settings_insert_policy ON public.system_settings
  FOR INSERT TO authenticated
  WITH CHECK (public.has_role('super_admin'::public.app_role));
CREATE POLICY system_settings_update_policy ON public.system_settings
  FOR UPDATE TO authenticated
  USING (public.has_role('super_admin'::public.app_role))
  WITH CHECK (public.has_role('super_admin'::public.app_role));
CREATE POLICY system_settings_delete_policy ON public.system_settings
  FOR DELETE TO authenticated
  USING (public.has_role('super_admin'::public.app_role));
