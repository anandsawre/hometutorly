# Home Tutorly — Razorpay Payment, Webhook & Refund Flow (V1.5.2)

> **Gateway Status:** Razorpay is proposed, pending merchant credentials and webhook secret approval.  
> **Client Trust Model:** Zero client trust. Client callbacks only trigger UI refresh/polling; only server-verified Razorpay webhooks (`razorpay-webhook`) or server-to-server reconciliation (`verify-payment`) can capture an order and unlock contact details.

---

## 1. Client-Bound Idempotent `create-payment-order`

1. **Authenticate & Authorize:**
   - Validate JWT -> `v_teacher_id = auth.uid()`.
   - Verify `profiles.status = 'active'`, `has_role('teacher')`, `matches.teacher_id = v_teacher_id`, eligible `matches.status` (`'parent_interested'` or `'teacher_accepted'`), and no existing `teacher_unlocks` or `'captured'` `payment_orders` (`uq_payment_orders_captured_match`) for `match_id`.
2. **Server-Side Pricing Read (Fail-Closed):**
   - Read `public.system_settings['contact_unlock_pricing']`.
   - Require `currency = 'INR'` and `amount_minor > 0`; fail closed with HTTP `422` (`PRICING_NOT_CONFIGURED`) otherwise. Never accept client-supplied amounts or fall back to `0`.
3. **Existing Active Order & Retry Deduplication:**
   - Flutter sends `{ match_id, client_idempotency_key }` (UUIDv4 generated per checkout intent).
   - **Step 3a (Exact Idempotency Key Match):** Look up `(user_id = v_teacher_id, match_id, purpose = 'contact_unlock', client_idempotency_key)`:
     - If found and `status IN ('created', 'pending', 'authorized')` and `expires_at > now()`:
       - If `gateway_order_id IS NOT NULL`, return the existing `{ order_id, gateway_order_id, amount_minor, currency, status }` **without calling Razorpay**.
       - If `gateway_order_id IS NULL` (prior crash before saving Razorpay order ID), query/create Razorpay Order using `receipt = order_id`, persist `gateway_order_id`, and return it.
     - If found and `status = 'captured'`: return HTTP `409` (`ALREADY_UNLOCKED`).
     - If found and (`status = 'failed'` OR `expires_at <= now()`): if still active-status but expired (`expires_at <= now()`), update `status = 'failed', updated_at = now()`, then return HTTP `409` (`ORDER_EXPIRED_OR_FAILED`) instructing the client to start a new checkout intent with a fresh UUIDv4 `client_idempotency_key`.
   - **Step 3b (Active-Match Reuse Across Different Keys):** Look up any `payment_orders` row matching `(match_id, purpose = 'contact_unlock')` with `status IN ('created', 'pending', 'authorized')`:
     - If present and `expires_at > now()`: return that existing active order **without creating another Razorpay order** (prevents duplicate Razorpay orders on double-taps, app restarts, or parallel requests).
     - If present and `expires_at <= now()`: mark that expired order `status = 'failed', updated_at = now()`, releasing the partial unique index `uq_payment_orders_active_match` (`WHERE status IN ('created', 'pending', 'authorized')`).
4. **Expired, Failed & Cancelled Order Lifecycle (New Checkout Intent):**
   - `payment_status` uses `'failed'` for expired, payment-failed, and user-cancelled/abandoned orders (releasing `uq_payment_orders_active_match`).
   - Because `uq_payment_orders_idempotency` is `UNIQUE (user_id, match_id, purpose, client_idempotency_key)` and `uq_payment_orders_active_match` excludes `'failed'`, a **new checkout intent** with a fresh UUIDv4 `client_idempotency_key` creates a new `payment_orders` row (snapshotting current `system_settings` price) and a new Razorpay order cleanly without violating either constraint.
   - If two concurrent requests race past Step 3b, `uq_payment_orders_active_match` raises `23505`; the Edge Function catches `23505`, re-reads the winning active order, and returns it idempotently.

---

## 2. Raw-Body Webhook Verification, Concurrency & Recovery (`razorpay-webhook`)

1. **Raw-Byte HMAC-SHA256 Verification (Before Any DB Write):**
   - Read original body as **raw bytes**: `const rawBytes = new Uint8Array(await req.arrayBuffer());` (never re-serialize parsed JSON).
   - Require `X-Razorpay-Signature` header (valid 64-char hex string). Reject missing/malformed headers with HTTP `401`.
   - Compute `HMAC-SHA256(rawBytes, RAZORPAY_WEBHOOK_SECRET)` using Web Crypto API (`crypto.subtle`) and compare against the decoded signature bytes using a **constant-time XOR comparison** (`diff === 0` across all 32 bytes).
   - Any verification failure returns HTTP `401` immediately **before any database write**.
2. **Atomic Processing RPC (`public.process_razorpay_capture_webhook(...)`):**
   - Owned by `postgres`, `SECURITY DEFINER`, `SET search_path = ''`, **`service_role` `EXECUTE` ONLY**.
   - Extracts `event_id = req.headers.get('x-razorpay-event-id')` (or deterministic SHA-256 of raw bytes if absent) and `event_type` (`'payment.captured'` or `'order.paid'`).
   - Inside a single transaction:
     1. `INSERT INTO public.payment_webhooks (gateway, event_id, event_type, payload, status) VALUES (...) ON CONFLICT (gateway, event_id) DO NOTHING;`
     2. `SELECT * INTO v_wh FROM public.payment_webhooks WHERE gateway = p_gateway AND event_id = p_event_id FOR UPDATE;`
        - Concurrent identical deliveries serialize on this row lock; the second worker sees `v_wh.processed_at IS NOT NULL` and returns `'duplicate_ignored'`.
     3. Validate `p_event_type IN ('payment.captured', 'order.paid')` and `p_currency = 'INR'` (`ERRCODE = '23514'` otherwise).
     4. Lock `public.payment_orders` `FOR UPDATE` by `gateway_order_id = p_gateway_order_id`.
     5. Validate `v_order.amount_minor = p_amount_minor` (`ERRCODE = '23514'` on mismatch).
     6. **Out-of-Order Event Guard:** If `v_order.status = 'captured'` (e.g., `order.paid` arriving after `payment.captured`), update `public.payment_webhooks SET status = 'processed', processed_at = pg_catalog.now(), error_message = NULL WHERE id = v_wh.id` and return `'already_captured'` without inserting duplicate `payment_transactions` or `teacher_unlocks`.
     7. Otherwise (`v_order.status IN ('created', 'pending', 'authorized', 'failed')` when not yet captured for that match):
        - `INSERT INTO public.payment_transactions (...) ON CONFLICT (gateway_payment_id) DO NOTHING;`
        - `UPDATE public.payment_orders SET status = 'captured', updated_at = pg_catalog.now() WHERE id = v_order.id;`
        - `INSERT INTO public.teacher_unlocks (match_id, teacher_id, payment_order_id, purpose) ... ON CONFLICT (match_id) DO NOTHING;`
        - `UPDATE public.matches SET status = 'contact_unlocked', updated_at = pg_catalog.now() WHERE id = v_order.match_id;` + `INSERT INTO public.match_status_history ...;`
        - `UPDATE public.payment_webhooks SET status = 'processed', processed_at = pg_catalog.now(), error_message = NULL WHERE id = v_wh.id;`
        - Return `'processed'`.
3. **Recovery & Reconciliation:**
   - Unhandled DB exceptions roll back the transaction atomically so no partial capture/unlock state can persist.
   - When a webhook attempt fails and is recorded/retained with `status = 'failed'`, `processed_at IS NULL`, and `attempts` incremented, Razorpay retries or the scheduled reconciliation worker (`verify-payment`) re-runs `process_razorpay_capture_webhook(...)`, acquires `FOR UPDATE`, completes capture/unlock, and sets `status = 'processed', processed_at = now()`.

---

## 3. Concurrency-Safe Refund Trigger (`public.trg_refunds_validate_total`)

`SECURITY DEFINER`, `SET search_path = ''`, `BEFORE INSERT OR UPDATE` on `public.refunds`:

1. **Immutability of `transaction_id`:**
   - If `TG_OP = 'UPDATE' AND NEW.transaction_id IS DISTINCT FROM OLD.transaction_id`:
     `RAISE EXCEPTION 'refunds.transaction_id is immutable' USING ERRCODE = 'check_violation';` (`23514`).
2. **Exclusive Row Lock & Captured-Only Guard:**
   - `SELECT amount_minor, status INTO v_tx FROM public.payment_transactions WHERE id = NEW.transaction_id FOR UPDATE;`
   - If `NOT FOUND OR v_tx.status <> 'captured'`:
     `RAISE EXCEPTION 'Refunds are only allowed for captured payment transactions' USING ERRCODE = 'check_violation';` (`23514`).
3. **Remaining-Balance Sum (`OLD.id` Excluded on `UPDATE`):**
   - Only when `NEW.status IN ('requested', 'processing', 'succeeded')`:
     ```sql
     SELECT COALESCE(SUM(r.amount_minor), 0)
       INTO v_reserved
     FROM public.refunds r
     WHERE r.transaction_id = NEW.transaction_id
       AND r.status IN ('requested', 'processing', 'succeeded')
       AND (TG_OP = 'INSERT' OR r.id <> OLD.id);

     IF v_reserved + NEW.amount_minor > v_tx.amount_minor THEN
       RAISE EXCEPTION 'Total refund amount exceeds captured transaction amount'
         USING ERRCODE = 'check_violation';
     END IF;
     ```
4. **Concurrency Safety:**
   - Locking `public.payment_transactions` `FOR UPDATE` serializes concurrent `INSERT` and `UPDATE` refund operations on the same transaction across database sessions.
   - `uq_refunds_active_tx UNIQUE (transaction_id) WHERE status IN ('requested', 'processing')` prevents duplicate simultaneous in-flight refund requests.
