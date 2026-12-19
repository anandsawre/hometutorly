-- Home Tutorly — Migration 0005: Payments, Webhooks, Refunds, Teacher Unlocks & Contact Protection RPCs
-- Sources: DATABASE_SCHEMA_V1.6.3.md §3E–§3F & §5 #3–#5, RAZORPAY_PAYMENT_FLOW_V1.6.3.md §1–§5
-- NOTE: trg_payment_exception_audit() attaches to payment_transactions in 0006 after admin_audit_logs exists.

-- ============================================================================
-- 1. Domain F Tables — Payments, Webhooks & Refunds (#20 - #23, then #19)
-- ============================================================================
CREATE TABLE public.payment_orders (
  id uuid PRIMARY KEY DEFAULT extensions.gen_random_uuid(),
  user_id uuid NOT NULL REFERENCES public.profiles(id),
  match_id uuid NOT NULL REFERENCES public.matches(id),
  purpose text NOT NULL CHECK (purpose = 'contact_unlock'),
  client_idempotency_key text NOT NULL,
  amount_minor bigint NOT NULL CHECK (amount_minor > 0),
  currency text NOT NULL DEFAULT 'INR' CHECK (currency = 'INR'),
  gateway text NOT NULL DEFAULT 'razorpay' CHECK (gateway = 'razorpay'),
  gateway_order_id text NULL UNIQUE,
  status public.payment_status NOT NULL DEFAULT 'created',
  expires_at timestamptz NOT NULL DEFAULT (pg_catalog.now() + interval '30 minutes'),
  created_at timestamptz NOT NULL DEFAULT pg_catalog.now(),
  updated_at timestamptz NOT NULL DEFAULT pg_catalog.now(),
  CONSTRAINT uq_payment_orders_idempotency
    UNIQUE (user_id, match_id, purpose, client_idempotency_key),
  CONSTRAINT uq_payment_orders_id_user_purpose
    UNIQUE (id, user_id, purpose),
  CONSTRAINT uq_payment_orders_id_user_match_purpose
    UNIQUE (id, user_id, match_id, purpose)
);

CREATE UNIQUE INDEX uq_payment_orders_active_match
  ON public.payment_orders (match_id, purpose)
  WHERE status IN ('created', 'pending', 'authorized');

CREATE UNIQUE INDEX uq_payment_orders_captured_match
  ON public.payment_orders (match_id, purpose)
  WHERE status = 'captured';

CREATE INDEX idx_payment_orders_user
  ON public.payment_orders (user_id, created_at DESC);

CREATE TRIGGER trg_payment_orders_updated_at
  BEFORE UPDATE ON public.payment_orders
  FOR EACH ROW
  EXECUTE FUNCTION public.trg_touch_updated_at();

CREATE TABLE public.payment_transactions (
  id uuid PRIMARY KEY DEFAULT extensions.gen_random_uuid(),
  order_id uuid NOT NULL REFERENCES public.payment_orders(id),
  gateway_payment_id text NOT NULL UNIQUE,
  amount_minor bigint NOT NULL CHECK (amount_minor > 0),
  status public.payment_status NOT NULL,
  reconciliation_flag text NULL CHECK (
    reconciliation_flag IS NULL
    OR reconciliation_flag IN ('late_capture', 'second_charge', 'duplicate_match_charge')
  ),
  reconciliation_reason text NULL,
  raw_metadata jsonb NOT NULL DEFAULT '{}'::jsonb,
  created_at timestamptz NOT NULL DEFAULT pg_catalog.now()
);

CREATE INDEX idx_payment_tx_order ON public.payment_transactions (order_id);

CREATE TABLE public.refunds (
  id uuid PRIMARY KEY DEFAULT extensions.gen_random_uuid(),
  transaction_id uuid NOT NULL REFERENCES public.payment_transactions(id),
  requested_by uuid NOT NULL REFERENCES public.profiles(id),
  approved_by uuid NULL REFERENCES public.profiles(id),
  amount_minor bigint NOT NULL CHECK (amount_minor > 0),
  reason text NOT NULL,
  gateway_refund_id text NULL UNIQUE,
  status public.refund_status NOT NULL DEFAULT 'requested',
  created_at timestamptz NOT NULL DEFAULT pg_catalog.now(),
  updated_at timestamptz NOT NULL DEFAULT pg_catalog.now()
);

CREATE UNIQUE INDEX uq_refunds_active_tx
  ON public.refunds (transaction_id)
  WHERE status IN ('requested', 'processing');

CREATE TABLE public.payment_webhooks (
  id uuid PRIMARY KEY DEFAULT extensions.gen_random_uuid(),
  gateway text NOT NULL DEFAULT 'razorpay',
  event_id text NOT NULL,
  event_type text NOT NULL,
  payload jsonb NOT NULL,
  status text NOT NULL DEFAULT 'received' CHECK (status IN ('received', 'processed', 'failed')),
  error_message text NULL,
  attempts integer NOT NULL DEFAULT 1 CHECK (attempts >= 1),
  processed_at timestamptz NULL,
  created_at timestamptz NOT NULL DEFAULT pg_catalog.now(),
  CONSTRAINT uq_payment_webhook UNIQUE (gateway, event_id)
);

-- Table #19 (created after payment_orders so 3-col and 4-col composite FKs resolve cleanly)
CREATE TABLE public.teacher_unlocks (
  id uuid PRIMARY KEY DEFAULT extensions.gen_random_uuid(),
  match_id uuid NOT NULL UNIQUE,
  teacher_id uuid NOT NULL,
  payment_order_id uuid NOT NULL UNIQUE,
  purpose text NOT NULL DEFAULT 'contact_unlock' CHECK (purpose = 'contact_unlock'),
  unlocked_at timestamptz NOT NULL DEFAULT pg_catalog.now(),
  CONSTRAINT fk_teacher_unlocks_match_teacher
    FOREIGN KEY (match_id, teacher_id)
    REFERENCES public.matches(id, teacher_id),
  CONSTRAINT fk_teacher_unlocks_order_user_purpose
    FOREIGN KEY (payment_order_id, teacher_id, purpose)
    REFERENCES public.payment_orders(id, user_id, purpose),
  CONSTRAINT fk_teacher_unlocks_order_user_match_purpose
    FOREIGN KEY (payment_order_id, teacher_id, match_id, purpose)
    REFERENCES public.payment_orders(id, user_id, match_id, purpose)
);

-- ============================================================================
-- 2. Integrity Triggers (4 SECURITY DEFINER triggers, postgres, search_path='')
-- ============================================================================
CREATE OR REPLACE FUNCTION public.trg_matches_verify_unlock()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
BEGIN
  IF NEW.status = 'contact_unlocked'::public.match_status
     AND NOT EXISTS (
       SELECT 1
       FROM public.teacher_unlocks tu
       WHERE tu.match_id = NEW.id
     ) THEN
    RAISE EXCEPTION 'Cannot mark match % as contact_unlocked without a verified teacher_unlocks row', NEW.id
      USING ERRCODE = '23514';
  END IF;
  RETURN NEW;
END;
$$;
ALTER FUNCTION public.trg_matches_verify_unlock() OWNER TO postgres;
REVOKE ALL ON FUNCTION public.trg_matches_verify_unlock() FROM PUBLIC, anon, authenticated;

CREATE TRIGGER trg_matches_verify_unlock
  BEFORE UPDATE OF status ON public.matches
  FOR EACH ROW
  EXECUTE FUNCTION public.trg_matches_verify_unlock();

CREATE OR REPLACE FUNCTION public.trg_teacher_unlocks_verify_captured()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_order public.payment_orders;
BEGIN
  SELECT *
  INTO v_order
  FROM public.payment_orders po
  WHERE po.id = NEW.payment_order_id
  FOR SHARE;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Referenced payment_order % does not exist', NEW.payment_order_id
      USING ERRCODE = '23514';
  END IF;

  IF v_order.status <> 'captured'::public.payment_status THEN
    RAISE EXCEPTION 'Payment order % must be captured before creating teacher_unlocks (status=%)',
      NEW.payment_order_id, v_order.status
      USING ERRCODE = '23514';
  END IF;

  IF v_order.match_id IS DISTINCT FROM NEW.match_id
     OR v_order.user_id IS DISTINCT FROM NEW.teacher_id
     OR v_order.purpose IS DISTINCT FROM NEW.purpose THEN
    RAISE EXCEPTION 'teacher_unlocks identity mismatch against payment_order %', NEW.payment_order_id
      USING ERRCODE = '23514';
  END IF;

  RETURN NEW;
END;
$$;
ALTER FUNCTION public.trg_teacher_unlocks_verify_captured() OWNER TO postgres;
REVOKE ALL ON FUNCTION public.trg_teacher_unlocks_verify_captured() FROM PUBLIC, anon, authenticated;

CREATE TRIGGER trg_teacher_unlocks_verify_captured
  BEFORE INSERT ON public.teacher_unlocks
  FOR EACH ROW
  EXECUTE FUNCTION public.trg_teacher_unlocks_verify_captured();

CREATE OR REPLACE FUNCTION public.trg_teacher_unlocks_immutable()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
BEGIN
  RAISE EXCEPTION 'teacher_unlocks records are immutable once granted'
    USING ERRCODE = '42501';
END;
$$;
ALTER FUNCTION public.trg_teacher_unlocks_immutable() OWNER TO postgres;
REVOKE ALL ON FUNCTION public.trg_teacher_unlocks_immutable() FROM PUBLIC, anon, authenticated;

CREATE TRIGGER trg_teacher_unlocks_immutable
  BEFORE UPDATE OR DELETE ON public.teacher_unlocks
  FOR EACH ROW
  EXECUTE FUNCTION public.trg_teacher_unlocks_immutable();

CREATE OR REPLACE FUNCTION public.trg_refunds_validate_total()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_tx public.payment_transactions;
  v_reserved bigint;
BEGIN
  IF TG_OP = 'UPDATE' AND NEW.transaction_id IS DISTINCT FROM OLD.transaction_id THEN
    RAISE EXCEPTION 'refunds.transaction_id is immutable'
      USING ERRCODE = '23514';
  END IF;

  SELECT *
  INTO v_tx
  FROM public.payment_transactions pt
  WHERE pt.id = NEW.transaction_id
  FOR UPDATE;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Referenced payment_transaction % not found', NEW.transaction_id
      USING ERRCODE = '23514';
  END IF;

  IF v_tx.status <> 'captured'::public.payment_status THEN
    RAISE EXCEPTION 'Refunds require a captured payment_transaction (status=%)', v_tx.status
      USING ERRCODE = '23514';
  END IF;

  IF NEW.status IN (
    'requested'::public.refund_status,
    'processing'::public.refund_status,
    'succeeded'::public.refund_status
  ) THEN
    SELECT COALESCE(SUM(r.amount_minor), 0)::bigint
    INTO v_reserved
    FROM public.refunds r
    WHERE r.transaction_id = NEW.transaction_id
      AND r.status IN (
        'requested'::public.refund_status,
        'processing'::public.refund_status,
        'succeeded'::public.refund_status
      )
      AND (TG_OP = 'INSERT' OR r.id <> OLD.id);

    IF (v_reserved + NEW.amount_minor) > v_tx.amount_minor THEN
      RAISE EXCEPTION 'Refund total % exceeds captured transaction amount %',
        (v_reserved + NEW.amount_minor), v_tx.amount_minor
        USING ERRCODE = '23514';
    END IF;
  END IF;

  NEW.updated_at := pg_catalog.now();
  RETURN NEW;
END;
$$;
ALTER FUNCTION public.trg_refunds_validate_total() OWNER TO postgres;
REVOKE ALL ON FUNCTION public.trg_refunds_validate_total() FROM PUBLIC, anon, authenticated;

CREATE TRIGGER trg_refunds_validate_total
  BEFORE INSERT OR UPDATE ON public.refunds
  FOR EACH ROW
  EXECUTE FUNCTION public.trg_refunds_validate_total();

-- ============================================================================
-- 3. Webhook & Contact Protection RPCs (3 SECURITY DEFINER functions)
-- ============================================================================
CREATE OR REPLACE FUNCTION public.process_razorpay_capture_webhook(
  p_gateway text,
  p_event_id text,
  p_event_type text,
  p_gateway_order_id text,
  p_gateway_payment_id text,
  p_amount_minor bigint,
  p_currency text,
  p_payload jsonb
)
RETURNS text
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_wh public.payment_webhooks;
  v_order public.payment_orders;
  v_existing_tx public.payment_transactions;
  v_tx_id uuid;
  v_is_new_payment boolean := false;
  v_match_already_unlocked boolean := false;
BEGIN
  IF NULLIF(pg_catalog.btrim(COALESCE(p_gateway, '')), '') IS NULL
     OR NULLIF(pg_catalog.btrim(COALESCE(p_event_id, '')), '') IS NULL
     OR NULLIF(pg_catalog.btrim(COALESCE(p_gateway_order_id, '')), '') IS NULL
     OR NULLIF(pg_catalog.btrim(COALESCE(p_gateway_payment_id, '')), '') IS NULL THEN
    RAISE EXCEPTION 'Gateway, event_id, gateway_order_id, and gateway_payment_id are required'
      USING ERRCODE = '22023';
  END IF;

  IF p_gateway <> 'razorpay'
     OR p_event_type NOT IN ('payment.captured', 'order.paid')
     OR p_currency <> 'INR'
     OR p_amount_minor IS NULL
     OR p_amount_minor <= 0 THEN
    RAISE EXCEPTION 'Unsupported gateway/event_type or invalid INR positive amount'
      USING ERRCODE = '23514';
  END IF;

  -- Lock or seed webhook event row
  INSERT INTO public.payment_webhooks (gateway, event_id, event_type, payload, status, attempts)
  VALUES (
    p_gateway,
    p_event_id,
    p_event_type,
    COALESCE(p_payload, '{}'::jsonb),
    'received',
    1
  )
  ON CONFLICT (gateway, event_id) DO NOTHING;

  SELECT *
  INTO v_wh
  FROM public.payment_webhooks pw
  WHERE pw.gateway = p_gateway
    AND pw.event_id = p_event_id
  FOR UPDATE;

  IF v_wh.processed_at IS NOT NULL THEN
    RETURN 'duplicate_ignored';
  END IF;

  -- Lock target order and enforce amount/currency equality BEFORE status branching
  SELECT *
  INTO v_order
  FROM public.payment_orders po
  WHERE po.gateway_order_id = p_gateway_order_id
    AND po.gateway = p_gateway
  FOR UPDATE;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Unknown gateway_order_id %', p_gateway_order_id USING ERRCODE = '23514';
  END IF;

  IF v_order.amount_minor IS DISTINCT FROM p_amount_minor
     OR v_order.currency IS DISTINCT FROM p_currency THEN
    RAISE EXCEPTION 'Payment amount/currency mismatch for order %', v_order.id
      USING ERRCODE = '23514';
  END IF;

  -- Payment identity binding (gateway_payment_id anti-reuse)
  INSERT INTO public.payment_transactions (
    order_id,
    gateway_payment_id,
    amount_minor,
    status,
    raw_metadata
  )
  VALUES (
    v_order.id,
    p_gateway_payment_id,
    p_amount_minor,
    'captured'::public.payment_status,
    COALESCE(p_payload, '{}'::jsonb)
  )
  ON CONFLICT (gateway_payment_id) DO NOTHING
  RETURNING id INTO v_tx_id;

  v_is_new_payment := (v_tx_id IS NOT NULL);

  IF NOT v_is_new_payment THEN
    SELECT *
    INTO v_existing_tx
    FROM public.payment_transactions pt
    WHERE pt.gateway_payment_id = p_gateway_payment_id
    FOR UPDATE;

    IF v_existing_tx.order_id IS DISTINCT FROM v_order.id THEN
      RAISE EXCEPTION 'Cross-order reuse of gateway_payment_id % rejected', p_gateway_payment_id
        USING ERRCODE = '23514';
    END IF;

    IF v_existing_tx.amount_minor IS DISTINCT FROM p_amount_minor THEN
      RAISE EXCEPTION 'Existing gateway_payment_id % amount mismatch', p_gateway_payment_id
        USING ERRCODE = '23514';
    END IF;

    v_tx_id := v_existing_tx.id;
  END IF;

  -- Branch A1 / A2: Order already captured, refunded, or partially_refunded
  IF v_order.status IN (
    'captured'::public.payment_status,
    'refunded'::public.payment_status,
    'partially_refunded'::public.payment_status
  ) THEN
    IF NOT v_is_new_payment THEN
      UPDATE public.payment_webhooks
      SET status = 'processed',
          processed_at = pg_catalog.now(),
          error_message = NULL
      WHERE id = v_wh.id;

      RETURN 'already_captured';
    END IF;

    -- V1.6.3 A1 Critical Fix: Second DISTINCT gateway_payment_id on already-captured order
    UPDATE public.payment_transactions
    SET reconciliation_flag = 'second_charge',
        reconciliation_reason = 'Second distinct gateway_payment_id captured on already-captured order'
    WHERE id = v_tx_id;

    UPDATE public.payment_webhooks
    SET status = 'processed',
        processed_at = pg_catalog.now(),
        error_message = 'SECOND_CHARGE_ON_CAPTURED_ORDER_MANUAL_REVIEW'
    WHERE id = v_wh.id;

    RETURN 'second_charge_manual_review';
  END IF;

  -- Serialize concurrent orders targeting the same match
  PERFORM 1
  FROM public.matches m
  WHERE m.id = v_order.match_id
  FOR UPDATE;

  -- Branch B1: Another order already captured or unlocked this match
  v_match_already_unlocked := EXISTS (
    SELECT 1
    FROM public.payment_orders po2
    WHERE po2.match_id = v_order.match_id
      AND po2.purpose = v_order.purpose
      AND po2.status = 'captured'::public.payment_status
      AND po2.id <> v_order.id
  ) OR EXISTS (
    SELECT 1
    FROM public.teacher_unlocks tu
    WHERE tu.match_id = v_order.match_id
  );

  IF v_match_already_unlocked THEN
    IF v_order.status IN (
      'created'::public.payment_status,
      'pending'::public.payment_status,
      'authorized'::public.payment_status
    ) THEN
      UPDATE public.payment_orders
      SET status = 'failed'::public.payment_status,
          updated_at = pg_catalog.now()
      WHERE id = v_order.id;
    END IF;

    UPDATE public.payment_transactions
    SET reconciliation_flag = 'duplicate_match_charge',
        reconciliation_reason = 'Another payment order already unlocked this match'
    WHERE id = v_tx_id;

    UPDATE public.payment_webhooks
    SET status = 'processed',
        processed_at = pg_catalog.now(),
        error_message = 'DUPLICATE_MATCH_CHARGE_MANUAL_REVIEW'
    WHERE id = v_wh.id;

    RETURN 'duplicate_match_charge_manual_review';
  END IF;

  -- Branch B2: Late capture arriving on failed / expired order (never silently unlock)
  IF v_order.status = 'failed'::public.payment_status THEN
    UPDATE public.payment_transactions
    SET reconciliation_flag = 'late_capture',
        reconciliation_reason = 'Valid capture received after order failed/expired'
    WHERE id = v_tx_id;

    UPDATE public.payment_webhooks
    SET status = 'processed',
        processed_at = pg_catalog.now(),
        error_message = 'LATE_CAPTURE_ON_FAILED_ORDER_MANUAL_REVIEW'
    WHERE id = v_wh.id;

    RETURN 'late_capture_manual_review';
  END IF;

  -- Branch C: Happy-path capture -> atomic order capture + unlock + match transition
  IF v_order.status IN (
    'created'::public.payment_status,
    'pending'::public.payment_status,
    'authorized'::public.payment_status
  ) THEN
    UPDATE public.payment_orders
    SET status = 'captured'::public.payment_status,
        updated_at = pg_catalog.now()
    WHERE id = v_order.id;

    INSERT INTO public.teacher_unlocks (match_id, teacher_id, payment_order_id, purpose)
    VALUES (v_order.match_id, v_order.user_id, v_order.id, v_order.purpose);

    PERFORM pg_catalog.set_config(
      'hometutorly.transition_reason',
      pg_catalog.format('Verified payment %s (%s)', p_gateway_payment_id, p_event_id),
      true
    );

    UPDATE public.matches
    SET status = 'contact_unlocked'::public.match_status,
        updated_at = pg_catalog.now()
    WHERE id = v_order.match_id;

    PERFORM pg_catalog.set_config('hometutorly.transition_reason', '', true);

    UPDATE public.payment_webhooks
    SET status = 'processed',
        processed_at = pg_catalog.now(),
        error_message = NULL
    WHERE id = v_wh.id;

    RETURN 'processed';
  END IF;

  RAISE EXCEPTION 'Unhandled payment_order status % for order %', v_order.status, v_order.id
    USING ERRCODE = '23514';
END;
$$;
ALTER FUNCTION public.process_razorpay_capture_webhook(text, text, text, text, text, bigint, text, jsonb) OWNER TO postgres;
REVOKE ALL ON FUNCTION public.process_razorpay_capture_webhook(text, text, text, text, text, bigint, text, jsonb) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.process_razorpay_capture_webhook(text, text, text, text, text, bigint, text, jsonb) TO service_role;

CREATE OR REPLACE FUNCTION public.is_contact_unlocked(p_match_id uuid)
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = ''
AS $$
  SELECT
    p_match_id IS NOT NULL
    AND auth.uid() IS NOT NULL
    AND public.current_user_is_active()
    AND EXISTS (
      SELECT 1
      FROM public.teacher_unlocks tu
      JOIN public.matches m ON m.id = tu.match_id
      WHERE tu.match_id = p_match_id
        AND (m.teacher_id = auth.uid() OR m.parent_id = auth.uid())
    );
$$;
ALTER FUNCTION public.is_contact_unlocked(uuid) OWNER TO postgres;
REVOKE ALL ON FUNCTION public.is_contact_unlocked(uuid) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.is_contact_unlocked(uuid) TO authenticated, service_role;

CREATE OR REPLACE FUNCTION public.get_unlocked_parent_contact(p_match_id uuid)
RETURNS TABLE (
  match_id uuid,
  parent_id uuid,
  parent_full_name text,
  parent_phone text,
  city text,
  state text
)
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path = ''
AS $$
BEGIN
  IF p_match_id IS NULL THEN
    RAISE EXCEPTION 'p_match_id is required' USING ERRCODE = '22023';
  END IF;

  IF auth.uid() IS NULL THEN
    RAISE EXCEPTION 'Authentication required' USING ERRCODE = '42501';
  END IF;

  IF NOT public.current_user_is_active() THEN
    RAISE EXCEPTION 'Account is suspended or inactive' USING ERRCODE = '42501';
  END IF;

  IF NOT public.has_role('teacher'::public.app_role) THEN
    RAISE EXCEPTION 'Teacher role required to retrieve parent contact' USING ERRCODE = '42501';
  END IF;

  IF NOT EXISTS (
    SELECT 1
    FROM public.teacher_profiles tp
    WHERE tp.user_id = auth.uid()
      AND tp.verification_status = 'approved'::public.verification_status
  ) THEN
    RAISE EXCEPTION 'Approved teacher verification required to retrieve parent contact'
      USING ERRCODE = '42501';
  END IF;

  IF NOT EXISTS (
    SELECT 1
    FROM public.matches m
    JOIN public.teacher_unlocks tu
      ON tu.match_id = m.id
     AND tu.teacher_id = auth.uid()
    WHERE m.id = p_match_id
      AND m.teacher_id = auth.uid()
  ) THEN
    RAISE EXCEPTION 'Parent contact for match % is not unlocked for current teacher', p_match_id
      USING ERRCODE = '42501';
  END IF;

  -- Fail-closed PII scope (V1.6.3): withhold parent_email, full street address, and GPS
  -- coordinates pending explicit C-04 product privacy approval.
  RETURN QUERY
  SELECT
    m.id AS match_id,
    m.parent_id,
    p.full_name AS parent_full_name,
    p.phone AS parent_phone,
    pa.city,
    pa.state
  FROM public.matches m
  JOIN public.profiles p ON p.id = m.parent_id
  JOIN public.tuition_requirements tr ON tr.id = m.requirement_id
  JOIN public.parent_addresses pa ON pa.id = tr.address_id
  WHERE m.id = p_match_id
    AND m.teacher_id = auth.uid();
END;
$$;
ALTER FUNCTION public.get_unlocked_parent_contact(uuid) OWNER TO postgres;
REVOKE ALL ON FUNCTION public.get_unlocked_parent_contact(uuid) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.get_unlocked_parent_contact(uuid) TO authenticated, service_role;

-- ============================================================================
-- 4. Table Grants & Narrowed RLS Policies (#19 - #23)
-- ============================================================================
ALTER TABLE public.teacher_unlocks ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.payment_orders ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.payment_transactions ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.refunds ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.payment_webhooks ENABLE ROW LEVEL SECURITY;

-- teacher_unlocks
GRANT SELECT ON public.teacher_unlocks TO authenticated;
CREATE POLICY teacher_unlocks_select_policy ON public.teacher_unlocks
  FOR SELECT TO authenticated
  USING (
    teacher_id = auth.uid()
    OR public.has_admin_permission('payments.read')
    OR public.has_admin_permission('matching.manage')
    OR EXISTS (
      SELECT 1 FROM public.matches m
      WHERE m.id = teacher_unlocks.match_id
        AND m.parent_id = auth.uid()
    )
  );

-- payment_orders
GRANT SELECT ON public.payment_orders TO authenticated;
CREATE POLICY payment_orders_select_policy ON public.payment_orders
  FOR SELECT TO authenticated
  USING (
    user_id = auth.uid()
    OR public.has_admin_permission('payments.read')
  );

-- payment_transactions
GRANT SELECT ON public.payment_transactions TO authenticated;
CREATE POLICY payment_transactions_select_policy ON public.payment_transactions
  FOR SELECT TO authenticated
  USING (
    public.has_admin_permission('payments.read')
    OR EXISTS (
      SELECT 1 FROM public.payment_orders po
      WHERE po.id = payment_transactions.order_id
        AND po.user_id = auth.uid()
    )
  );

-- refunds
GRANT SELECT ON public.refunds TO authenticated;
CREATE POLICY refunds_select_policy ON public.refunds
  FOR SELECT TO authenticated
  USING (
    public.has_admin_permission('payments.refund')
    OR public.has_admin_permission('payments.read')
    OR EXISTS (
      SELECT 1
      FROM public.payment_transactions pt
      JOIN public.payment_orders po ON po.id = pt.order_id
      WHERE pt.id = refunds.transaction_id
        AND po.user_id = auth.uid()
    )
  );

-- payment_webhooks: zero client access (default deny; service_role only)
REVOKE ALL ON public.payment_webhooks FROM PUBLIC, anon, authenticated;
