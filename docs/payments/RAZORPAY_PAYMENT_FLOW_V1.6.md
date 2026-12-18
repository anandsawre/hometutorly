# Home Tutorly — Razorpay Payment, Webhook & Refund Flow (V1.6)

> **Status:** V1.6 Consolidated Payment Architecture — **Pending Gateway Credentials & Refund Eligibility Approval**  
> **Approved Rules Preserved:** Teacher pays (`APPROVED_BUSINESS_DECISIONS_V1.2.md` #3); Super Admin configurable pricing in INR paise via `system_settings['contact_unlock_pricing']` (`#4`); Razorpay proposed (`#5`).  
> **Cross-References:** [DATABASE_SCHEMA_V1.6.md](file:///f:/Home%20Tutorly/docs/database/DATABASE_SCHEMA_V1.6.md) | [RLS_SECURITY_MATRIX_V1.6.md](file:///f:/Home%20Tutorly/docs/security/RLS_SECURITY_MATRIX_V1.6.md) | [DATABASE_SECURITY_TEST_PLAN_V1.6.md](file:///f:/Home%20Tutorly/docs/testing/DATABASE_SECURITY_TEST_PLAN_V1.6.md) | [BUSINESS_DECISIONS_PENDING_V1.6.md](file:///f:/Home%20Tutorly/docs/audit/BUSINESS_DECISIONS_PENDING_V1.6.md)

---

## 1. Standardized Edge Function Surface (Resolves `C-04`)

Reconciles `BACKEND_ARCHITECTURE.md` §1 against `RAZORPAY_PAYMENT_FLOW_V1.3`–`V1.5.2`:

| Edge Function | Caller | Purpose | Status |
|---|---|---|---|
| `create-payment-order` | Authenticated Teacher | Validates match/price, enforces order idempotency, creates Razorpay order. | Spec Ready (Code Pending) |
| `razorpay-webhook` | Razorpay Webhook (`POST`) | Verifies raw-byte HMAC-SHA256 signature (`401` on invalid), invokes `process_razorpay_capture_webhook`. *(Replaces legacy name `payment-webhook`)* | Spec Ready (Code Pending) |
| `verify-payment` | Authenticated Teacher / Cron | Server-to-server Razorpay Order status reconciliation for interrupted callbacks/webhooks. | Spec Ready (Code Pending) |
| `process-refund` | Admin (`payments.refund`) | Validates refund eligibility & invokes Razorpay Refund API + `public.refunds` insert. *(Eligibility rules pending approval)* | Spec Ready (Rules Pending) |
| `unlock-contact` *(Deprecated)* | — | **Removed** as a client-callable endpoint; unlocks happen atomically only inside `process_razorpay_capture_webhook`. | Deprecated |

---

## 2. Client-Bound Idempotent `create-payment-order`

1. **Authenticate & Authorize:**
   - Validate JWT -> `v_teacher_id = auth.uid()`.
   - Verify `public.profiles.status = 'active'`, `public.has_role('teacher')`, `public.matches.teacher_id = v_teacher_id`, eligible `matches.status IN ('parent_interested', 'teacher_accepted')`, no existing `public.teacher_unlocks` row for `match_id`, and no `'captured'` order (`uq_payment_orders_captured_match`).
2. **Fail-Closed Server-Side Pricing:**
   - Read `public.system_settings['contact_unlock_pricing']`.
   - Require `currency = 'INR'` and `amount_minor > 0`; return HTTP `422` (`PRICING_NOT_CONFIGURED`) otherwise. Client-submitted amounts/currencies are ignored.
3. **Existing Active Order & Retry Deduplication:**
   - Client sends `{ match_id, client_idempotency_key }` (UUIDv4 generated per checkout intent).
   - **Step 3a (Exact Key Lookup):** Query `(user_id, match_id, purpose = 'contact_unlock', client_idempotency_key)`:
     - Active & unexpired (`status IN ('created','pending','authorized') AND expires_at > now()`): return existing `{ order_id, gateway_order_id, amount_minor, currency, status }` without creating another Razorpay order (if `gateway_order_id IS NULL`, fetch/create with `receipt = order_id` and save it).
     - Captured (`status = 'captured'`): return HTTP `409` (`ALREADY_UNLOCKED`).
     - Failed or expired (`status = 'failed' OR expires_at <= now()`): if still active-status and expired, mark `status = 'failed', updated_at = now()`, then return HTTP `409` (`ORDER_EXPIRED_OR_FAILED`) instructing Flutter to start a new checkout intent with a fresh `client_idempotency_key`.
   - **Step 3b (Active-Match Reuse Across Keys):** Query `(match_id, purpose = 'contact_unlock')` where `status IN ('created','pending','authorized')`:
     - If unexpired (`expires_at > now()`): return that active order without calling Razorpay.
     - If expired (`expires_at <= now()`): mark `status = 'failed', updated_at = now()`, releasing `uq_payment_orders_active_match`.
4. **New Checkout Intent Creation & Race Recovery:**
   - Expired, failed, and user-cancelled orders all use `payment_status = 'failed'` (no extra enum value needed).
   - A new checkout intent with a fresh UUIDv4 `client_idempotency_key` creates a new `payment_orders` row (snapshotting current `system_settings` price) cleanly without violating `uq_payment_orders_idempotency` or `uq_payment_orders_active_match`.
   - Concurrent `23505` races on `uq_payment_orders_active_match` are caught, and the winning active order is re-selected and returned idempotently.

---

## 3. Raw-Body Webhook Verification & Atomic RPC (`razorpay-webhook`)

1. **Raw-Byte HMAC-SHA256 Verification (Zero DB Writes Before Pass):**
   - Read exact request bytes: `const rawBytes = new Uint8Array(await req.arrayBuffer());`.
   - Require 64-char hex `X-Razorpay-Signature`; verify `HMAC-SHA256(rawBytes, RAZORPAY_WEBHOOK_SECRET)` via `crypto.subtle` using constant-time byte XOR comparison. Reject invalid/missing signatures with HTTP `401` before touching the DB.
2. **Atomic RPC: `public.process_razorpay_capture_webhook(...)`:**
   - **Signature:** `(p_gateway text, p_event_id text, p_event_type text, p_gateway_order_id text, p_gateway_payment_id text, p_amount_minor bigint, p_currency text, p_payload jsonb) RETURNS text`
   - **Security:** `SECURITY DEFINER`, `SET search_path = ''`, owner `postgres`, `EXECUTE` granted to **`service_role` ONLY** (`REVOKE ALL FROM PUBLIC, anon, authenticated`).
   - **Execution Sequence:**
     1. `INSERT INTO public.payment_webhooks (...) ON CONFLICT (gateway, event_id) DO NOTHING;`
     2. `SELECT * INTO v_wh FROM public.payment_webhooks WHERE gateway = p_gateway AND event_id = p_event_id FOR UPDATE;` -> if `v_wh.processed_at IS NOT NULL`, return `'duplicate_ignored'`.
     3. Validate `p_event_type IN ('payment.captured', 'order.paid')` and `p_currency = 'INR'` (`23514` otherwise).
     4. Lock `public.payment_orders` `FOR UPDATE` by `gateway_order_id = p_gateway_order_id`; validate `v_order.amount_minor = p_amount_minor` (`23514` otherwise).
     5. If `v_order.status = 'captured'` (out-of-order `order.paid` after `payment.captured`): mark webhook `processed` (`processed_at = pg_catalog.now()`) and return `'already_captured'` without duplicating `payment_transactions` or `teacher_unlocks`.
     6. Otherwise atomically insert `payment_transactions` (`ON CONFLICT DO NOTHING`), update `payment_orders` to `'captured'`, insert `teacher_unlocks` (`ON CONFLICT (match_id) DO NOTHING`), update `matches` to `'contact_unlocked'`, record `match_status_history`, set `payment_webhooks.status = 'processed', processed_at = pg_catalog.now()`, and return `'processed'`.
3. **Failure Recovery & Reconciliation:**
   - Interrupted/failed rows (`processed_at IS NULL`, `status = 'failed'`, `attempts` incremented) replay safely via Razorpay retries or `verify-payment`.

---

## 4. Concurrency-Safe Refunds & Unlock Immutability

- `public.teacher_unlocks`: `trg_teacher_unlocks_verify_captured` (`BEFORE INSERT`, `23514`) enforces `payment_orders.status = 'captured'` and matching `match_id`; `trg_teacher_unlocks_immutable` (`BEFORE UPDATE OR DELETE`, `42501`) prohibits modification or deletion.
- `public.refunds`: `trg_refunds_validate_total` (`BEFORE INSERT OR UPDATE`, `SECURITY DEFINER SET search_path = ''`):
  1. Rejects `NEW.transaction_id IS DISTINCT FROM OLD.transaction_id` on `UPDATE` (`23514`).
  2. Locks parent `public.payment_transactions` row `FOR UPDATE`; rejects if `NOT FOUND OR v_tx.status <> 'captured'` (`23514`).
  3. When `NEW.status IN ('requested', 'processing', 'succeeded')`, sums existing refunds excluding `OLD.id` on `UPDATE` (`AND (TG_OP = 'INSERT' OR r.id <> OLD.id)`) and rejects `v_reserved + NEW.amount_minor > v_tx.amount_minor` (`23514`).
  4. `uq_refunds_active_tx` guarantees at most one `'requested'`/`'processing'` refund per transaction at any time.
