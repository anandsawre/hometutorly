# Home Tutorly — Razorpay Payment, Webhook & Refund Flow (V1.6.1)

> **Status:** V1.6.1 Corrected Payment & Webhook Specification — **Pending Gateway Credentials & Refund Eligibility Approval**  
> **Approved Rules Preserved:** Teacher pays (`A-03`); Super Admin configurable INR paise pricing (`A-04`); Razorpay proposed gateway (`A-05`).  
> **Cross-References:** [DATABASE_SCHEMA_V1.6.1.md](file:///f:/Home%20Tutorly/docs/database/DATABASE_SCHEMA_V1.6.1.md) | [RLS_SECURITY_MATRIX_V1.6.1.md](file:///f:/Home%20Tutorly/docs/security/RLS_SECURITY_MATRIX_V1.6.1.md) | [DATABASE_SECURITY_TEST_PLAN_V1.6.1.md](file:///f:/Home%20Tutorly/docs/testing/DATABASE_SECURITY_TEST_PLAN_V1.6.1.md) | [BUSINESS_DECISIONS_PENDING_V1.6.1.md](file:///f:/Home%20Tutorly/docs/audit/BUSINESS_DECISIONS_PENDING_V1.6.1.md)

---

## 1. Standardized Edge Function Surface

| Edge Function | Caller | Purpose | Status |
|---|---|---|---|
| `create-payment-order` | Authenticated Teacher | Validates match/price, enforces order idempotency, creates Razorpay order. | Spec Ready (Code Pending) |
| `razorpay-webhook` | Razorpay Webhook (`POST`) | Verifies raw-byte HMAC-SHA256 signature (`401` before DB write), invokes `process_razorpay_capture_webhook`. | Spec Ready (Code Pending) |
| `verify-payment` | Authenticated Teacher / Cron | Server-to-server Razorpay order reconciliation. | Spec Ready (Code Pending) |
| `process-refund` | Admin (`payments.refund`) | Validates refund eligibility & invokes Razorpay Refund API + `public.refunds` insert. | Spec Ready (`C-01` Rules Pending) |
| `unlock-contact` / `payment-webhook` | — | **Deprecated / Removed**. | Deprecated |

---

## 2. Client-Bound Idempotent `create-payment-order`

1. Validate JWT -> `auth.uid()`, `profiles.status = 'active'`, `has_role('teacher')`, `matches.teacher_id = auth.uid()`, `matches.status IN ('parent_interested','teacher_accepted')`, and zero existing `teacher_unlocks` / `'captured'` order (`uq_payment_orders_captured_match`).
2. Read `system_settings['contact_unlock_pricing']`: require `currency = 'INR'` and `amount_minor > 0`; fail closed with HTTP `422` otherwise.
3. Deduplicate via `(user_id, match_id, purpose, client_idempotency_key)` first, then via active unexpired order (`uq_payment_orders_active_match` where `expires_at > now()`), returning the existing order without creating a second Razorpay order.
4. Expired (`expires_at <= now()`), payment-failed, and cancelled checkout intents transition to `payment_status = 'failed'`, releasing `uq_payment_orders_active_match` so a new checkout intent with a fresh UUIDv4 `client_idempotency_key` creates a new order cleanly. Concurrent `23505` races re-select and return the winning active order.

---

## 3. Raw-Body Webhook Verification & Payment Identity Security (V1.6.1 Corrections #1 & #2)

### 3.1 Raw-Byte Signature & Payload Validation (`razorpay-webhook`)
1. Read exact request bytes (`const rawBytes = new Uint8Array(await req.arrayBuffer());`) before JSON parsing.
2. Verify 64-char lowercase hex `X-Razorpay-Signature` against `HMAC-SHA256(rawBytes, RAZORPAY_WEBHOOK_SECRET)` using constant-time byte XOR comparison. Reject mismatches/missing headers with HTTP `401` **before any database write**.
3. Cross-check extracted Razorpay payload fields (`payload.payment.entity.order_id === p_gateway_order_id`, `payload.payment.entity.id === p_gateway_payment_id`) before calling `process_razorpay_capture_webhook(...)`.

### 3.2 Atomic Webhook RPC (`public.process_razorpay_capture_webhook(...)` — `service_role` ONLY)
**Signature:** `(p_gateway text, p_event_id text, p_event_type text, p_gateway_order_id text, p_gateway_payment_id text, p_amount_minor bigint, p_currency text, p_payload jsonb) RETURNS text` (`SECURITY DEFINER`, `SET search_path = ''`, owner `postgres`).

**Exact Execution & Security Sequence:**

1. **Input & Event Validation:**
   - Require non-empty `p_gateway_order_id` and `p_gateway_payment_id` (`ERRCODE = '22023'`).
   - Require `p_event_type IN ('payment.captured', 'order.paid')` and `p_currency = 'INR'` (`ERRCODE = '23514'`).
2. **Webhook Row Lock & Deduplication (`payment_webhooks`):**
   - `INSERT INTO public.payment_webhooks (gateway, event_id, event_type, payload, status) VALUES (...) ON CONFLICT (gateway, event_id) DO NOTHING;`
   - `SELECT * INTO v_wh FROM public.payment_webhooks WHERE gateway = p_gateway AND event_id = p_event_id FOR UPDATE;`
   - If `v_wh.processed_at IS NOT NULL`: return `'duplicate_ignored'` immediately.
3. **Order Row Lock & Pricing Validation (`payment_orders`):**
   - `SELECT * INTO v_order FROM public.payment_orders WHERE gateway_order_id = p_gateway_order_id FOR UPDATE;`
   - If `NOT FOUND`: raise exception (`ERRCODE = '23514'`, unknown gateway order).
   - If `v_order.amount_minor <> p_amount_minor`: raise exception (`ERRCODE = '23514'`, amount mismatch).
4. **Payment Identity Verification (`gateway_payment_id` Anti-Reuse — Correction #2):**
   - Attempt insert into `public.payment_transactions`:
     ```sql
     INSERT INTO public.payment_transactions (order_id, gateway_payment_id, amount_minor, status, raw_metadata)
     VALUES (
       v_order.id,
       p_gateway_payment_id,
       p_amount_minor,
       'captured',
       pg_catalog.jsonb_build_object(
         'webhook_payload', p_payload,
         'late_capture', (v_order.status = 'failed'),
         'order_status_at_webhook', v_order.status::text
       )
     )
     ON CONFLICT (gateway_payment_id) DO NOTHING
     RETURNING id INTO v_tx_id;
     ```
   - **When Transaction Insert Conflicts (`v_tx_id IS NULL`):**
     - Lock existing row: `SELECT id, order_id, amount_minor, status INTO v_existing_tx FROM public.payment_transactions WHERE gateway_payment_id = p_gateway_payment_id FOR UPDATE;`
     - **Different Order (`v_existing_tx.order_id IS DISTINCT FROM v_order.id`):** **REJECT AND ROLL BACK** with `RAISE EXCEPTION 'Payment identity mismatch: gateway_payment_id already belongs to another order' USING ERRCODE = 'check_violation';` (`23514`). The order is **NOT captured** and **NO unlock** is created.
     - **Same Order (`v_existing_tx.order_id = v_order.id`):** Verify `v_existing_tx.amount_minor = p_amount_minor` (`23514` if mismatched); safe to proceed with order state check below.
5. **Order State Branching & Late Payment Protection (Correction #1):**
   - **Branch A (`v_order.status = 'captured'` or `'refunded'` or `'partially_refunded'`):**
     - Out-of-order `order.paid` (or late duplicate) on an already-captured order: update `payment_webhooks` (`status = 'processed', processed_at = pg_catalog.now()`) and return `'already_captured'` without creating duplicate unlocks.
   - **Branch B (`v_order.status = 'failed'` — Late Capture on Expired/Failed Order):**
     - **DO NOT** update `payment_orders.status` to `'captured'`.
     - **DO NOT** insert into `public.teacher_unlocks`.
     - **DO NOT** update `public.matches.status` to `'contact_unlocked'`.
     - The `payment_transactions` row recorded in Step 4 preserves the gateway capture proof (`raw_metadata->>'late_capture' = 'true'`) so finance/admins have full reconciliation visibility (for manual review or refund under pending `C-01` eligibility rules; never auto-unlocks and never invents refund rules).
     - Record an audit alert in `public.admin_audit_logs` (or `payment_webhooks.error_message = 'LATE_CAPTURE_ON_FAILED_ORDER_MANUAL_REVIEW'`, `status = 'processed'`, `processed_at = pg_catalog.now()`).
     - Return **`'late_capture_manual_review'`**.
   - **Branch C (`v_order.status IN ('created', 'pending', 'authorized')`):**
     - Check whether another order for `(v_order.match_id, v_order.purpose)` was already captured (`uq_payment_orders_captured_match`) — if so, raise `23514` / handle as conflict rather than double-unlocking.
     - Atomically:
       1. `UPDATE public.payment_orders SET status = 'captured', updated_at = pg_catalog.now() WHERE id = v_order.id;`
       2. `INSERT INTO public.teacher_unlocks (match_id, teacher_id, payment_order_id, purpose) ... ON CONFLICT (match_id) DO NOTHING;`
       3. `UPDATE public.matches SET status = 'contact_unlocked', updated_at = pg_catalog.now() WHERE id = v_order.match_id;`
       4. `INSERT INTO public.match_status_history ...;`
       5. `UPDATE public.payment_webhooks SET status = 'processed', processed_at = pg_catalog.now(), error_message = NULL WHERE id = v_wh.id;`
       6. Return `'processed'`.

### 3.3 Event Ordering & Retry Behavior
- **`payment.captured` then `order.paid`** (or reverse): first returns `'processed'`; second finds `v_order.status = 'captured'` and `v_existing_tx.order_id = v_order.id`, returning `'already_captured'`.
- **Duplicate `event_id`:** returns `'duplicate_ignored'`.
- **Failed/Interrupted Retry (`processed_at IS NULL`):** Retries re-acquire `FOR UPDATE` on `payment_webhooks` (`attempts` incremented on failure logging) and complete atomically; identity or amount failures roll back completely with zero partial state.

---

## 4. Concurrency-Safe Refunds & Unlock Immutability

- `public.teacher_unlocks`: `trg_teacher_unlocks_verify_captured` (`BEFORE INSERT`, `23514`); `trg_teacher_unlocks_immutable` (`BEFORE UPDATE OR DELETE`, `42501`).
- `public.refunds`: `trg_refunds_validate_total` (`BEFORE INSERT OR UPDATE`, `SECURITY DEFINER SET search_path = ''`):
  1. `transaction_id` immutable (`23514`).
  2. `SELECT amount_minor, status INTO v_tx FROM public.payment_transactions WHERE id = NEW.transaction_id FOR UPDATE;` -> rejects `NOT FOUND OR v_tx.status <> 'captured'` (`23514`).
  3. Sums `status IN ('requested','processing','succeeded')` with `AND (TG_OP = 'INSERT' OR r.id <> OLD.id)` (`23514` if `v_reserved + NEW.amount_minor > v_tx.amount_minor`).
  4. `uq_refunds_active_tx` allows at most one open `'requested'`/`'processing'` refund per transaction.
