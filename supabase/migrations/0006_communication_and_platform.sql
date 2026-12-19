-- Home Tutorly — Migration 0006: Communication, Support, Reviews, Audit Logs & Cross-Domain Triggers
-- Sources: DATABASE_SCHEMA_V1.6.3.md §3G–§3H, RLS_SECURITY_MATRIX_V1.6.3.md §2–§3
-- NOTE: trg_audit_sensitive_role_change attaches to 0002 tables and trg_payment_exception_audit
--       attaches to 0005.payment_transactions here after admin_audit_logs exists (zero forward refs).

-- ============================================================================
-- 1. Domain G Tables — Communication (#24 - #27)
-- ============================================================================
CREATE TABLE public.conversations (
  id uuid PRIMARY KEY DEFAULT extensions.gen_random_uuid(),
  match_id uuid NULL UNIQUE REFERENCES public.matches(id),
  created_at timestamptz NOT NULL DEFAULT pg_catalog.now(),
  last_message_at timestamptz NULL
);

CREATE TABLE public.conversation_participants (
  conversation_id uuid NOT NULL REFERENCES public.conversations(id) ON DELETE CASCADE,
  user_id uuid NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  last_read_at timestamptz NULL,
  joined_at timestamptz NOT NULL DEFAULT pg_catalog.now(),
  PRIMARY KEY (conversation_id, user_id)
);

CREATE TABLE public.messages (
  id uuid PRIMARY KEY DEFAULT extensions.gen_random_uuid(),
  conversation_id uuid NOT NULL REFERENCES public.conversations(id) ON DELETE CASCADE,
  sender_id uuid NOT NULL REFERENCES public.profiles(id),
  body text NOT NULL CHECK (pg_catalog.length(pg_catalog.btrim(body)) > 0),
  created_at timestamptz NOT NULL DEFAULT pg_catalog.now()
);

CREATE INDEX idx_messages_conv_time ON public.messages (conversation_id, created_at);

CREATE TABLE public.notifications (
  id uuid PRIMARY KEY DEFAULT extensions.gen_random_uuid(),
  user_id uuid NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  type text NOT NULL,
  title text NOT NULL,
  body text NOT NULL,
  data jsonb NOT NULL DEFAULT '{}'::jsonb,
  read_at timestamptz NULL,
  created_at timestamptz NOT NULL DEFAULT pg_catalog.now()
);

CREATE INDEX idx_notifications_user_unread
  ON public.notifications (user_id, created_at DESC)
  WHERE read_at IS NULL;

-- ============================================================================
-- 2. Domain H Tables — Platform Management (#28 - #30)
-- ============================================================================
CREATE TABLE public.support_tickets (
  id uuid PRIMARY KEY DEFAULT extensions.gen_random_uuid(),
  user_id uuid NOT NULL REFERENCES public.profiles(id),
  assigned_admin_id uuid NULL REFERENCES public.profiles(id),
  subject text NOT NULL,
  description text NOT NULL,
  status public.ticket_status NOT NULL DEFAULT 'open',
  priority text NOT NULL DEFAULT 'normal',
  created_at timestamptz NOT NULL DEFAULT pg_catalog.now(),
  updated_at timestamptz NOT NULL DEFAULT pg_catalog.now()
);

CREATE TRIGGER trg_support_tickets_updated_at
  BEFORE UPDATE ON public.support_tickets
  FOR EACH ROW
  EXECUTE FUNCTION public.trg_touch_updated_at();

CREATE TABLE public.reviews (
  id uuid PRIMARY KEY DEFAULT extensions.gen_random_uuid(),
  match_id uuid NOT NULL UNIQUE REFERENCES public.matches(id),
  reviewer_id uuid NOT NULL REFERENCES public.profiles(id),
  reviewee_id uuid NOT NULL REFERENCES public.profiles(id),
  rating smallint NOT NULL CHECK (rating BETWEEN 1 AND 5),
  comment text NULL,
  -- C-05 PENDING APPROVAL: fail-closed pre-moderated default (false) until policy approved.
  is_published boolean NOT NULL DEFAULT false,
  created_at timestamptz NOT NULL DEFAULT pg_catalog.now(),
  CONSTRAINT chk_reviews_no_self_review CHECK (reviewer_id <> reviewee_id)
);

CREATE TABLE public.admin_audit_logs (
  id uuid PRIMARY KEY DEFAULT extensions.gen_random_uuid(),
  actor_id uuid NOT NULL REFERENCES public.profiles(id),
  action text NOT NULL,
  target_table text NOT NULL,
  target_id text NOT NULL,
  metadata jsonb NOT NULL DEFAULT '{}'::jsonb,
  created_at timestamptz NOT NULL DEFAULT pg_catalog.now()
);

CREATE INDEX idx_audit_logs_actor ON public.admin_audit_logs (actor_id);
CREATE INDEX idx_audit_logs_target ON public.admin_audit_logs (target_table, target_id);

-- ============================================================================
-- 3. Security Functions & Triggers (6 SECURITY DEFINER functions, postgres, search_path='')
-- ============================================================================
CREATE OR REPLACE FUNCTION public.is_conversation_participant(p_conversation_id uuid)
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = ''
AS $$
  SELECT
    p_conversation_id IS NOT NULL
    AND auth.uid() IS NOT NULL
    AND EXISTS (
      SELECT 1
      FROM public.conversation_participants cp
      WHERE cp.conversation_id = p_conversation_id
        AND cp.user_id = auth.uid()
    );
$$;
ALTER FUNCTION public.is_conversation_participant(uuid) OWNER TO postgres;
REVOKE ALL ON FUNCTION public.is_conversation_participant(uuid) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.is_conversation_participant(uuid) TO authenticated, service_role;

CREATE OR REPLACE FUNCTION public.trg_conversation_participants_guard()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_exec_role text;
  v_is_service boolean;
BEGIN
  v_exec_role := COALESCE(NULLIF(pg_catalog.current_setting('role', true), ''), 'none');
  v_is_service :=
    (v_exec_role IN ('none', 'postgres', 'supabase_admin') AND auth.uid() IS NULL)
    OR v_exec_role = 'service_role'
    OR auth.role() = 'service_role';

  IF NOT v_is_service THEN
    IF NEW.conversation_id IS DISTINCT FROM OLD.conversation_id
       OR NEW.user_id IS DISTINCT FROM OLD.user_id
       OR NEW.joined_at IS DISTINCT FROM OLD.joined_at THEN
      RAISE EXCEPTION 'Only last_read_at may be modified on conversation_participants'
        USING ERRCODE = '42501';
    END IF;
  END IF;

  RETURN NEW;
END;
$$;
ALTER FUNCTION public.trg_conversation_participants_guard() OWNER TO postgres;
REVOKE ALL ON FUNCTION public.trg_conversation_participants_guard() FROM PUBLIC, anon, authenticated;

CREATE TRIGGER trg_conversation_participants_guard
  BEFORE UPDATE ON public.conversation_participants
  FOR EACH ROW
  EXECUTE FUNCTION public.trg_conversation_participants_guard();

CREATE OR REPLACE FUNCTION public.trg_notifications_guard()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_exec_role text;
  v_is_service boolean;
BEGIN
  v_exec_role := COALESCE(NULLIF(pg_catalog.current_setting('role', true), ''), 'none');
  v_is_service :=
    (v_exec_role IN ('none', 'postgres', 'supabase_admin') AND auth.uid() IS NULL)
    OR v_exec_role = 'service_role'
    OR auth.role() = 'service_role';

  IF NOT v_is_service THEN
    IF NEW.id IS DISTINCT FROM OLD.id
       OR NEW.user_id IS DISTINCT FROM OLD.user_id
       OR NEW.type IS DISTINCT FROM OLD.type
       OR NEW.title IS DISTINCT FROM OLD.title
       OR NEW.body IS DISTINCT FROM OLD.body
       OR NEW.data IS DISTINCT FROM OLD.data
       OR NEW.created_at IS DISTINCT FROM OLD.created_at THEN
      RAISE EXCEPTION 'Only read_at may be modified on notifications'
        USING ERRCODE = '42501';
    END IF;
  END IF;

  RETURN NEW;
END;
$$;
ALTER FUNCTION public.trg_notifications_guard() OWNER TO postgres;
REVOKE ALL ON FUNCTION public.trg_notifications_guard() FROM PUBLIC, anon, authenticated;

CREATE TRIGGER trg_notifications_guard
  BEFORE UPDATE ON public.notifications
  FOR EACH ROW
  EXECUTE FUNCTION public.trg_notifications_guard();

CREATE OR REPLACE FUNCTION public.trg_audit_sensitive_role_change()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_actor_id uuid;
  v_action text;
  v_target_id text;
  v_metadata jsonb;
BEGIN
  IF TG_TABLE_NAME = 'admin_permissions' THEN
    IF TG_OP = 'INSERT' THEN
      v_actor_id := COALESCE(auth.uid(), NEW.granted_by, NEW.user_id);
      v_action := 'grant_permission';
      v_target_id := NEW.id::text;
      v_metadata := pg_catalog.jsonb_build_object(
        'user_id', NEW.user_id,
        'permission_key', NEW.permission_key,
        'operation', TG_OP
      );
    ELSIF TG_OP = 'DELETE' THEN
      v_actor_id := COALESCE(auth.uid(), OLD.granted_by, OLD.user_id);
      v_action := 'revoke_permission';
      v_target_id := OLD.id::text;
      v_metadata := pg_catalog.jsonb_build_object(
        'user_id', OLD.user_id,
        'permission_key', OLD.permission_key,
        'operation', TG_OP
      );
    ELSE
      v_actor_id := COALESCE(auth.uid(), NEW.granted_by, NEW.user_id);
      v_action := 'update_permission';
      v_target_id := NEW.id::text;
      v_metadata := pg_catalog.jsonb_build_object(
        'user_id', NEW.user_id,
        'permission_key', NEW.permission_key,
        'old_permission_key', OLD.permission_key,
        'operation', TG_OP
      );
    END IF;
  ELSIF TG_TABLE_NAME = 'user_roles' THEN
    IF TG_OP = 'INSERT' THEN
      v_actor_id := COALESCE(auth.uid(), NEW.granted_by, NEW.user_id);
      v_action := 'grant_role';
      v_target_id := NEW.id::text;
      v_metadata := pg_catalog.jsonb_build_object(
        'user_id', NEW.user_id,
        'role', NEW.role::text,
        'operation', TG_OP
      );
    ELSIF TG_OP = 'UPDATE' THEN
      v_actor_id := COALESCE(auth.uid(), NEW.granted_by, NEW.user_id);
      v_action := CASE
        WHEN OLD.revoked_at IS NULL AND NEW.revoked_at IS NOT NULL THEN 'revoke_role'
        ELSE 'update_role'
      END;
      v_target_id := NEW.id::text;
      v_metadata := pg_catalog.jsonb_build_object(
        'user_id', NEW.user_id,
        'role', NEW.role::text,
        'revoked_at', NEW.revoked_at,
        'operation', TG_OP
      );
    ELSE
      v_actor_id := COALESCE(auth.uid(), OLD.granted_by, OLD.user_id);
      v_action := 'delete_role';
      v_target_id := OLD.id::text;
      v_metadata := pg_catalog.jsonb_build_object(
        'user_id', OLD.user_id,
        'role', OLD.role::text,
        'operation', TG_OP
      );
    END IF;
  ELSE
    RETURN COALESCE(NEW, OLD);
  END IF;

  INSERT INTO public.admin_audit_logs (actor_id, action, target_table, target_id, metadata)
  VALUES (v_actor_id, v_action, TG_TABLE_NAME, v_target_id, v_metadata);

  RETURN COALESCE(NEW, OLD);
END;
$$;
ALTER FUNCTION public.trg_audit_sensitive_role_change() OWNER TO postgres;
REVOKE ALL ON FUNCTION public.trg_audit_sensitive_role_change() FROM PUBLIC, anon, authenticated;

CREATE TRIGGER trg_audit_user_roles_change
  AFTER INSERT OR UPDATE OR DELETE ON public.user_roles
  FOR EACH ROW
  EXECUTE FUNCTION public.trg_audit_sensitive_role_change();

CREATE TRIGGER trg_audit_admin_permissions_change
  AFTER INSERT OR UPDATE OR DELETE ON public.admin_permissions
  FOR EACH ROW
  EXECUTE FUNCTION public.trg_audit_sensitive_role_change();

CREATE OR REPLACE FUNCTION public.trg_payment_exception_audit()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_should_audit boolean := false;
  v_order_user_id uuid;
  v_actor_id uuid;
BEGIN
  IF NEW.reconciliation_flag IS NULL THEN
    RETURN NEW;
  END IF;

  IF TG_OP = 'INSERT' THEN
    v_should_audit := true;
  ELSIF TG_OP = 'UPDATE' AND NEW.reconciliation_flag IS DISTINCT FROM OLD.reconciliation_flag THEN
    v_should_audit := true;
  END IF;

  IF NOT v_should_audit THEN
    RETURN NEW;
  END IF;

  SELECT po.user_id
  INTO v_order_user_id
  FROM public.payment_orders po
  WHERE po.id = NEW.order_id;

  v_actor_id := COALESCE(auth.uid(), v_order_user_id);

  INSERT INTO public.admin_audit_logs (actor_id, action, target_table, target_id, metadata)
  VALUES (
    v_actor_id,
    'payment_exception_' || NEW.reconciliation_flag,
    'payment_transactions',
    NEW.id::text,
    pg_catalog.jsonb_build_object(
      'reconciliation_flag', NEW.reconciliation_flag,
      'reconciliation_reason', NEW.reconciliation_reason,
      'order_id', NEW.order_id,
      'gateway_payment_id', NEW.gateway_payment_id,
      'amount_minor', NEW.amount_minor
    )
  );

  RETURN NEW;
END;
$$;
ALTER FUNCTION public.trg_payment_exception_audit() OWNER TO postgres;
REVOKE ALL ON FUNCTION public.trg_payment_exception_audit() FROM PUBLIC, anon, authenticated;

CREATE TRIGGER trg_payment_exception_audit
  AFTER INSERT OR UPDATE OF reconciliation_flag ON public.payment_transactions
  FOR EACH ROW
  EXECUTE FUNCTION public.trg_payment_exception_audit();

CREATE OR REPLACE FUNCTION public.trg_admin_audit_logs_immutable()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
BEGIN
  RAISE EXCEPTION 'admin_audit_logs is strictly append-only and immutable'
    USING ERRCODE = '42501';
END;
$$;
ALTER FUNCTION public.trg_admin_audit_logs_immutable() OWNER TO postgres;
REVOKE ALL ON FUNCTION public.trg_admin_audit_logs_immutable() FROM PUBLIC, anon, authenticated;

CREATE TRIGGER trg_admin_audit_logs_immutable
  BEFORE UPDATE OR DELETE ON public.admin_audit_logs
  FOR EACH ROW
  EXECUTE FUNCTION public.trg_admin_audit_logs_immutable();

-- ============================================================================
-- 4. Table & Column Grants + Narrowed RLS Policies (#24 - #30)
-- ============================================================================
ALTER TABLE public.conversations ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.conversation_participants ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.messages ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.notifications ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.support_tickets ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.reviews ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.admin_audit_logs ENABLE ROW LEVEL SECURITY;

-- conversations
GRANT SELECT ON public.conversations TO authenticated;
CREATE POLICY conversations_select_policy ON public.conversations
  FOR SELECT TO authenticated
  USING (
    public.is_conversation_participant(id)
    OR public.has_admin_permission('support.manage')
    OR public.has_admin_permission('matching.manage')
  );

-- conversation_participants (column-level UPDATE on last_read_at only)
GRANT SELECT ON public.conversation_participants TO authenticated;
REVOKE UPDATE ON public.conversation_participants FROM authenticated;
GRANT UPDATE (last_read_at) ON public.conversation_participants TO authenticated;
CREATE POLICY conversation_participants_select_policy ON public.conversation_participants
  FOR SELECT TO authenticated
  USING (
    public.is_conversation_participant(conversation_id)
    OR public.has_admin_permission('support.manage')
    OR public.has_admin_permission('matching.manage')
  );
CREATE POLICY conversation_participants_update_policy ON public.conversation_participants
  FOR UPDATE TO authenticated
  USING (user_id = auth.uid())
  WITH CHECK (user_id = auth.uid());

-- messages
GRANT SELECT, INSERT ON public.messages TO authenticated;
CREATE POLICY messages_select_policy ON public.messages
  FOR SELECT TO authenticated
  USING (
    public.is_conversation_participant(conversation_id)
    OR public.has_admin_permission('support.manage')
    OR public.has_admin_permission('matching.manage')
  );
CREATE POLICY messages_insert_policy ON public.messages
  FOR INSERT TO authenticated
  WITH CHECK (
    sender_id = auth.uid()
    AND public.is_conversation_participant(conversation_id)
    AND public.current_user_is_active()
  );

-- notifications (column-level UPDATE on read_at only)
GRANT SELECT, DELETE ON public.notifications TO authenticated;
REVOKE UPDATE ON public.notifications FROM authenticated;
GRANT UPDATE (read_at) ON public.notifications TO authenticated;
CREATE POLICY notifications_select_policy ON public.notifications
  FOR SELECT TO authenticated
  USING (user_id = auth.uid());
CREATE POLICY notifications_update_policy ON public.notifications
  FOR UPDATE TO authenticated
  USING (user_id = auth.uid())
  WITH CHECK (user_id = auth.uid());
CREATE POLICY notifications_delete_policy ON public.notifications
  FOR DELETE TO authenticated
  USING (user_id = auth.uid());

-- support_tickets
GRANT SELECT, INSERT, UPDATE ON public.support_tickets TO authenticated;
CREATE POLICY support_tickets_select_policy ON public.support_tickets
  FOR SELECT TO authenticated
  USING (
    user_id = auth.uid()
    OR public.has_admin_permission('support.manage')
  );
CREATE POLICY support_tickets_insert_policy ON public.support_tickets
  FOR INSERT TO authenticated
  WITH CHECK (user_id = auth.uid() AND public.current_user_is_active());
CREATE POLICY support_tickets_update_policy ON public.support_tickets
  FOR UPDATE TO authenticated
  USING (public.has_admin_permission('support.manage'))
  WITH CHECK (public.has_admin_permission('support.manage'));

-- reviews (C-05 fail-closed pre-moderated default)
GRANT SELECT, INSERT, UPDATE, DELETE ON public.reviews TO authenticated;
CREATE POLICY reviews_select_policy ON public.reviews
  FOR SELECT TO authenticated
  USING (
    is_published = true
    OR reviewer_id = auth.uid()
    OR public.has_admin_permission('reviews.moderate')
  );
CREATE POLICY reviews_insert_policy ON public.reviews
  FOR INSERT TO authenticated
  WITH CHECK (
    reviewer_id = auth.uid()
    AND public.current_user_is_active()
    AND reviewer_id <> reviewee_id
    AND is_published = false
    AND EXISTS (
      SELECT 1
      FROM public.matches m
      WHERE m.id = reviews.match_id
        AND (
          (m.parent_id = auth.uid() AND m.teacher_id = reviews.reviewee_id)
          OR (m.teacher_id = auth.uid() AND m.parent_id = reviews.reviewee_id)
        )
    )
  );
CREATE POLICY reviews_update_policy ON public.reviews
  FOR UPDATE TO authenticated
  USING (public.has_admin_permission('reviews.moderate'))
  WITH CHECK (public.has_admin_permission('reviews.moderate'));
CREATE POLICY reviews_delete_policy ON public.reviews
  FOR DELETE TO authenticated
  USING (public.has_role('super_admin'::public.app_role));

-- admin_audit_logs (super_admin read-only; write/update/delete denied)
GRANT SELECT ON public.admin_audit_logs TO authenticated;
CREATE POLICY admin_audit_logs_select_policy ON public.admin_audit_logs
  FOR SELECT TO authenticated
  USING (public.has_role('super_admin'::public.app_role));
