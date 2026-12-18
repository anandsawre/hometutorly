# Home Tutorly — Razorpay Payment, Webhook & Refund Flow (V1.6.2)

> **Status:** V1.6.2 Final Pre-Migration Payment Architecture — **Pending Gateway Credentials (`C-08`) & Refund Eligibility (`C-01`)**  
> **Approved Rules Preserved:** Parent & Teacher registration FREE; Teacher pays to unlock Parent contact; Super Admin configures INR paise price in `system_settings['contact_unlock_pricing']`; Razorpay proposed gateway.  
> **Cross-References:** [DATABASE_SCHEMA_V1.6.2.md](file:///f:/Home%20Tutorly/docs/database/DATABASE_SCHEMA_V1.6.2.md) | [RLS_SECURITY_MATRIX_V1.6.2.md](file:///f:/Home%20Tutorly/docs/security/RLS_SECURITY_MATRIX_V1.6.2.md) | [DATABASE_SECURITY_TEST_PLAN_V1.6.2.md](file:///f:/Home%20Tutorly/docs/testing/DATABASE_SECURITY_TEST_PLAN_V1.6.2.md) | [BUSINESS_DECISIONS_PENDING_V1.6.2.md](file:///f:/Home%20Tutorly/docs/audit/BUSINESS_DECISIONS_PENDING_V1.6.2.md)

---

## 1. Standardized Edge Function Surface

| Edge Function | Caller | Purpose | Status |
|---|---|---|---|
| `create-payment-order` | Authenticated Teacher | Validates match/price, enforces order idempotency, creates Razorpay order (`receipt = order_id`). | Spec Ready (Code Pending) |
| `razorpay-webhook` | Razorpay Webhook (`POST`) | Verifies raw-byte HMAC-SHA256 (`401` before DB write), invokes `process_razorpay_capture_webhook`. | Spec Ready (Code Pending) |
| `verify-payment` | Authenticated Teacher / Reconciliation Cron | Queries Razorpay Orders/Payments API to reconcile local DB when callbacks or webhook DB writes fail. | Spec Ready (Code Pending) |
| `process-refund` | Admin (`payments.refund`) | Invokes Razorpay Refund API + inserts `public.refunds`. | Spec Ready (`C-01` Pending) |
| `unlock-contact` / `payment-webhook` | — | **Deprecated / Removed**. | Deprecated |

---

## 2. Client-Bound Idempotent `create-payment-order`

1. Validate JWT -> `auth.uid()`, `profiles.status = 'active'`, `has_role('teacher')`, `matches.teacher_id = auth.uid()`, `matches.status IN ('parent_interested','teacher_accepted')`, and no existing `teacher_unlocks` / `'captured'` order (`uq_payment_orders_captured_match`).
2. Read `system_settings['contact_unlock_pricing']`: require `currency = 'INR'` and `amount_minor > 0`; fail closed with HTTP `422` otherwise.
3. **Deduplication Order:**
   - Check `(user_id, match_id, purpose = 'contact_unlock', client_idempotency_key)`:
     - Active & unexpired (`expires_at > now()`): return existing order without creating a second Razorpay order (if `gateway_order_id IS NULL` from a prior crash, look up Razorpay Orders by `receipt = order_id` first before creating).
     - Captured: return HTTP `409` (`ALREADY_UNLOCKED`).
     - Failed or expired (`status = 'failed' OR expires_at <= now()`): mark expired order `status = 'failed'`, return HTTP `409` (`ORDER_EXPIRED_OR_FAILED`) so client starts a new intent with a new UUIDv4 key.
   - Check active match order `(match_id, purpose = 'contact_unlock') WHERE status IN ('created','pending','authorized')`:
     - If unexpired: return existing active order without calling Razorpay.
     - If expired: mark `status = 'failed'`, releasing `uq_payment_orders_active_match`.
4. New checkout intents with fresh UUIDv4 `client_idempotency_key` succeed cleanly; concurrent `23505` races on `uq_payment_orders_active_match` catch `23505` and return the winning active order.

---

## 3. Raw-Body Webhook Verification, Payment Identity & Late Capture (`razorpay-webhook`)

### 3.1 Pre-Database Raw-Byte Signature Check
1. Read exact request bytes (`const rawBytes = new Uint8Array(await req.arrayBuffer());`) before `JSON.parse`.
2. Verify 64-char hex `X-Razorpay-Signature` against `HMAC-SHA256(rawBytes, RAZORPAY_WEBHOOK_SECRET)` via `crypto.subtle` using constant-time XOR comparison. Return HTTP `401` immediately on any mismatch **before any DB write**.
3. Verify payload consistency: `payload.payment.entity.order_id === p_gateway_order_id`, `payload.payment.entity.id === p_gateway_payment_id`, and `payload.payment.entity.currency === 'INR'`.

### 3.2 Atomic Webhook RPC (`public.process_razorpay_capture_webhook(...)` — `0005`, `service_role` ONLY)
- **Zero Forward References (`DISC-05`):** Does **not** insert directly into `0006.admin_audit_logs`; late-capture auditing is handled in `0006` via `trg_payment_late_capture_audit` attached to `public.payment_transactions`!
- **Sequence:**
  1. Require non-empty `p_gateway_order_id` and `p_gateway_payment_id` (`22023`); require `p_event_type IN ('payment.captured','order.paid')` and `p_currency = 'INR'` (`23514`).
  2. `INSERT INTO public.payment_webhooks (...) ON CONFLICT (gateway, event_id) DO NOTHING;` then `SELECT ... FOR UPDATE` on `(gateway, event_id)`.
     - If `v_wh.processed_at IS NOT NULL`: return `'duplicate_ignored'`.
  3. Lock `public.payment_orders` `FOR UPDATE` by `gateway_order_id = p_gateway_order_id`. Reject `NOT FOUND` or `v_order.amount_minor <> p_amount_minor` (`23514`).
  4. **Payment Identity Binding (`gateway_payment_id` Anti-Reuse):**
     - `INSERT INTO public.payment_transactions (order_id, gateway_payment_id, amount_minor, status, raw_metadata) ... ON CONFLICT (gateway_payment_id) DO NOTHING RETURNING id INTO v_tx_id;`
     - If `v_tx_id IS NULL`: lock existing `public.payment_transactions` by `gateway_payment_id` `FOR UPDATE`:
       - If `v_existing_tx.order_id IS DISTINCT FROM v_order.id`: raise `23514` (`gateway_payment_id` belongs to a different order) -> **full transaction rollback; target order is NOT captured and NO unlock is created**.
       - If `v_existing_tx.order_id = v_order.id` and `v_existing_tx.amount_minor <> p_amount_minor`: raise `23514`.
  5. **Order State Branching:**
     - **Captured / Refunded (`status IN ('captured','refunded','partially_refunded')`):** Update `payment_webhooks` (`status = 'processed', processed_at = pg_catalog.now()`) and return `'already_captured'` (safe out-of-order handling).
     - **Failed / Expired (`status = 'failed'` — Late Capture Protection):**
       - Keep `payment_orders.status = 'failed'` (do **NOT** set `'captured'`).
       - Insert **0** `teacher_unlocks`; do **NOT** change `matches.status`.
       - The `payment_transactions` row inserted in Step 4 records `raw_metadata` with `'late_capture': true, 'order_status_at_webhook': 'failed'` (triggering `trg_payment_late_capture_audit` in `0006`).
       - Set `payment_webhooks` `status = 'processed', processed_at = pg_catalog.now(), error_message = 'LATE_CAPTURE_ON_FAILED_ORDER_MANUAL_REVIEW'`.
       - Return **`'late_capture_manual_review'`**.
     - **Active (`status IN ('created','pending','authorized')`):**
       - Verify no other `'captured'` order exists for `(v_order.match_id, v_order.purpose)` (`uq_payment_orders_captured_match` enforces uniqueness; if another order already captured the match, raise `23514` / fail safely rather than double-unlocking).
       - Atomically update `payment_orders -> 'captured'`, insert `teacher_unlocks`, update `matches -> 'contact_unlocked'`, insert `match_status_history` (via `trg_matches_log_status_history` or explicit row), update `payment_webhooks -> 'processed'` (`processed_at = pg_catalog.now()`), and return `'processed'`.

---

## 4. Failure, Rollback & Reconciliation Path (Phase 2D)

### 4.1 Transaction Failure inside `razorpay-webhook`
- If `process_razorpay_capture_webhook` raises an exception (validation `23514` or transient DB error), PostgreSQL rolls back the entire transaction atomically (leaving zero partial `payment_transactions` or `teacher_unlocks`).
- `razorpay-webhook` catches unexpected DB errors and executes a separate best-effort `service_role` upsert into `public.payment_webhooks` incrementing `attempts = attempts + 1`, setting `status = 'failed', processed_at = NULL, error_message = ...`, and returning HTTP `500` so Razorpay's retry schedule redelivers the event.

### 4.2 Safe Reconciliation When Razorpay Captures But Local DB Transaction Fails
1. **Detection:** Scheduled reconciliation worker (`verify-payment`) or Teacher-triggered `verify-payment` check finds `payment_orders` in `('created','pending','authorized')` (or recently expired `'failed'` orders where client reports payment succeeded) or `payment_webhooks` with `processed_at IS NULL`.
2. **Gateway Poll:** Server (`service_role`) queries Razorpay Orders API by `gateway_order_id` (or by `receipt = order_id` if `gateway_order_id` was never persisted after `create-payment-order`).
3. **Deterministic Replay:** If Razorpay reports a `captured` payment (`pay_id`, `amount_minor`, `currency = 'INR'`), `verify-payment` invokes `process_razorpay_capture_webhook(...)` with deterministic `event_id = 'reconcile:' || pay_id`:
   - If the order is still active (`created`/`pending`/`authorized`) and match is unlocked: completes capture + unlock (`'processed'`).
   - If the order was already marked `'failed'`/expired: enters Branch B (`'late_capture_manual_review'`), recording the captured gateway payment evidence for manual review or refund under pending `C-01` business rules — **never silently unlocking**.
   - If a webhook concurrently already processed it: `gateway_payment_id` + `v_order.status = 'captured'` resolves idempotently (`'already_captured'`).

---

## 5. Concurrency-Safe Refunds & Unlock Immutability

- `public.teacher_unlocks`: `trg_teacher_unlocks_verify_captured` (`23514`), `trg_teacher_unlocks_immutable` (`42501`), and composite `FK (payment_order_id, teacher_id, match_id, purpose)` (`0005`).
- `public.refunds`: `trg_refunds_validate_total` locks parent `payment_transactions` `FOR UPDATE`, rejects `transaction_id` changes (`23514`), rejects non-captured transactions (`23514`), excludes `OLD.id` on `UPDATE`, and rejects `v_reserved + NEW.amount_minor > v_tx.amount_minor` (`23514`), paired with `uq_refunds_active_tx`.
