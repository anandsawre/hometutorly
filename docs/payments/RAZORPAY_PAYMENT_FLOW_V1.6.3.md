# Home Tutorly — Razorpay Payment, Webhook & Refund Flow (V1.6.3 Specification Freeze)

> **Status:** V1.6.3 Final Pre-Migration Payment Architecture — **Pending Gateway Credentials (`C-08`) & Refund Policy (`C-01`)**  
> **Approved Rules Preserved:** Parent & Teacher registration FREE (`A-01`, `A-02`); Teacher pays to unlock Parent contact (`A-03`); Super Admin configures INR paise price in `system_settings['contact_unlock_pricing']` (`A-04`); Razorpay proposed gateway (`A-05`).  
> **Cross-References:** [DATABASE_SCHEMA_V1.6.3.md](file:///f:/Home%20Tutorly/docs/database/DATABASE_SCHEMA_V1.6.3.md) | [RLS_SECURITY_MATRIX_V1.6.3.md](file:///f:/Home%20Tutorly/docs/security/RLS_SECURITY_MATRIX_V1.6.3.md) | [DATABASE_SECURITY_TEST_PLAN_V1.6.3.md](file:///f:/Home%20Tutorly/docs/testing/DATABASE_SECURITY_TEST_PLAN_V1.6.3.md) | [BUSINESS_DECISIONS_PENDING_V1.6.3.md](file:///f:/Home%20Tutorly/docs/audit/BUSINESS_DECISIONS_PENDING_V1.6.3.md)

---

## 1. Standardized Edge Function Surface

| Edge Function | Caller | Purpose | Status |
|---|---|---|---|
| `create-payment-order` | Authenticated Approved Teacher | Validates active teacher, match ownership, server-side price, enforces idempotency, creates Razorpay order (`receipt = order_id`). | Spec Freeze Complete (Deno Code Pending) |
| `razorpay-webhook` | Razorpay Webhook (`POST`) | Verifies raw-byte HMAC-SHA256 (`401` before DB write), invokes `process_razorpay_capture_webhook`, logs failed attempts cleanly. | Spec Freeze Complete (Deno Code Pending) |
| `verify-payment` | Authenticated Teacher / Reconciliation Job | Queries Razorpay Orders/Payments API by `gateway_order_id` or `receipt = order_id` to reconcile failed callbacks / webhooks. | Spec Freeze Complete (Deno Code Pending) |
| `process-refund` | Admin (`payments.refund`) | Invokes Razorpay Refund API + inserts `public.refunds` once `C-01` is approved. | Spec Freeze Complete (`C-01` Pending) |

---

## 2. Client-Bound Idempotent `create-payment-order`

1. Validate JWT -> `auth.uid()`, `profiles.status = 'active'`, `has_role('teacher')`, `teacher_profiles.verification_status = 'approved'`, `matches.teacher_id = auth.uid()`, `matches.status IN ('parent_interested','teacher_accepted')`, and **no** existing `teacher_unlocks` or `'captured'` `payment_orders` (`uq_payment_orders_captured_match`).
2. Read `system_settings['contact_unlock_pricing']`: require `currency = 'INR'` and `amount_minor > 0`; fail closed with HTTP `422` otherwise (never accept client-supplied amount).
3. **Deduplication Sequence:**
   - Check `(user_id, match_id, purpose = 'contact_unlock', client_idempotency_key)`:
     - Active & unexpired (`expires_at > now()`): return existing order without creating a second Razorpay order (if `gateway_order_id IS NULL` from a prior crash, look up Razorpay Orders by `receipt = order_id` first before calling Razorpay `POST /orders`).
     - Captured: return HTTP `409` (`ALREADY_UNLOCKED`).
     - Failed or expired (`status = 'failed' OR expires_at <= now()`): transition expired order to `status = 'failed'`, return HTTP `409` (`ORDER_EXPIRED_OR_FAILED`) so client starts a new intent with a fresh UUIDv4 `client_idempotency_key`.
   - Check active match order `(match_id, purpose = 'contact_unlock') WHERE status IN ('created','pending','authorized')`:
     - If unexpired: return existing active order without calling Razorpay.
     - If expired: mark `status = 'failed'`, releasing `uq_payment_orders_active_match`.
4. Concurrent `23505` races on `uq_payment_orders_active_match` catch `23505` and re-fetch/return the winning active order.

---

## 3. Raw-Body Webhook Verification, Identity, Second-Charge & Late-Capture Handling

### 3.1 Pre-Database Raw-Byte Signature Check (`razorpay-webhook`)
1. Read exact request bytes (`const rawBytes = new Uint8Array(await req.arrayBuffer());`) **before** `JSON.parse`.
2. Verify 64-char hex `X-Razorpay-Signature` against `HMAC-SHA256(rawBytes, RAZORPAY_WEBHOOK_SECRET)` via `crypto.subtle` with constant-time XOR comparison. Reject any mismatch with HTTP `401` **before any DB write** (`INT-03`).
3. Verify payload structural consistency (`payload.payment.entity.order_id`, `payload.payment.entity.id`, `payload.payment.entity.amount`, `payload.payment.entity.currency === 'INR'`).

### 3.2 Atomic Webhook RPC (`public.process_razorpay_capture_webhook(...)` — `0005`, `service_role` ONLY)

- **V1.6.3 Critical Security Fix (`A1`, `A2`, `A3`):** Fixes the V1.6.2 gap where a second distinct `gateway_payment_id` captured on an already-captured order silently returned `'already_captured'`, and closes cross-order duplicate-unlock races without rolling back payment audit evidence.
- **Zero Forward References:** Attaches exception auditing (`late_capture`, `second_charge`, `duplicate_match_charge`) via `0006.trg_payment_exception_audit` on `public.payment_transactions`.
- **Exact Deterministic Sequence:**
  1. Require non-empty `p_gateway_order_id` & `p_gateway_payment_id` (`22023`), `p_event_type IN ('payment.captured','order.paid')`, and `p_currency = 'INR'` (`23514`).
  2. Upsert/lock `public.payment_webhooks` `FOR UPDATE` on `(gateway, event_id)`:
     - If `v_wh.processed_at IS NOT NULL`: return **`'duplicate_ignored'`**.
  3. Lock `public.payment_orders` row `FOR UPDATE` by `gateway_order_id = p_gateway_order_id`:
     - If `NOT FOUND` -> raise `23514`.
     - Validate `v_order.amount_minor = p_amount_minor AND v_order.currency = p_currency` -> raise `23514` otherwise (applies to ALL replays/branches, preventing tampered-amount replay `N-31`).
  4. **Payment Identity Binding (`gateway_payment_id` Anti-Reuse):**
     - `INSERT INTO public.payment_transactions (order_id, gateway_payment_id, amount_minor, status, raw_metadata) VALUES (...) ON CONFLICT (gateway_payment_id) DO NOTHING RETURNING id INTO v_tx_id;`
     - Remember **`v_is_new_payment := (v_tx_id IS NOT NULL)`**.
     - If `NOT v_is_new_payment` (i.e. `p_gateway_payment_id` already existed), lock existing `public.payment_transactions` row `FOR UPDATE`:
       - If `v_existing_tx.order_id IS DISTINCT FROM v_order.id`: raise `23514` (`Cross-order gateway_payment_id reuse rejected` -> **full transaction rollback; target order remains uncaptured and zero unlocks created**, verified in `N-13a/b/c`).
       - If `v_existing_tx.amount_minor IS DISTINCT FROM p_amount_minor`: raise `23514`.
  5. **Order & Match State Branching (Exact Priority Order):**
     - **Branch A1 — Already Captured/Refunded + SAME `gateway_payment_id` (`v_order.status IN ('captured','refunded','partially_refunded') AND NOT v_is_new_payment`):**
       - Set `payment_webhooks` (`status = 'processed'`, `processed_at = pg_catalog.now()`).
       - Return **`'already_captured'`** (`03.10`, `N-23`).
     - **Branch A2 — Already Captured/Refunded + SECOND DISTINCT `gateway_payment_id` (`v_order.status IN ('captured','refunded','partially_refunded') AND v_is_new_payment` — V1.6.3 Fix A1):**
       - Update newly inserted `payment_transactions` (`id = v_tx_id`): `reconciliation_flag = 'second_charge'`, `reconciliation_reason = 'Second distinct gateway_payment_id captured on already-captured order'`.
       - `trg_payment_exception_audit` (`0006`) inserts an immutable `admin_audit_logs` alert.
       - Keep `payment_orders.status` unchanged; create **0** additional `teacher_unlocks`; do **NOT** modify `matches`; do **NOT** auto-refund (`C-01` pending).
       - Set `payment_webhooks` (`status = 'processed'`, `processed_at = pg_catalog.now()`, `error_message = 'SECOND_CHARGE_ON_CAPTURED_ORDER_MANUAL_REVIEW'`).
       - Return **`'second_charge_manual_review'`** (`N-24a/b/c/d`).
     - **Branch B1 — Duplicate Match Charge (`EXISTS` another `'captured'` order OR existing `teacher_unlocks` for `(v_order.match_id, v_order.purpose)` with `po2.id <> v_order.id` — V1.6.3 Fix A3):**
       - Transition `v_order` to `'failed'` (if active, releasing `uq_payment_orders_active_match`).
       - Update `payment_transactions` row: `reconciliation_flag = 'duplicate_match_charge'`, `reconciliation_reason = 'Another payment order already unlocked this match'`.
       - `trg_payment_exception_audit` (`0006`) logs immutable `admin_audit_logs` alert.
       - Create **0** additional `teacher_unlocks`; do **NOT** touch `matches`.
       - Set `payment_webhooks` (`status = 'processed'`, `processed_at = pg_catalog.now()`, `error_message = 'DUPLICATE_MATCH_CHARGE_MANUAL_REVIEW'`).
       - Return **`'duplicate_match_charge_manual_review'`** (`N-25a/b/c`).
     - **Branch B2 — Late Capture on `'failed'`/Expired Order (`v_order.status = 'failed'`):**
       - Keep `payment_orders.status = 'failed'` (never silently unlock!).
       - Create **0** `teacher_unlocks`; do **NOT** change `matches.status`.
       - Update `payment_transactions` row: `reconciliation_flag = 'late_capture'`, `reconciliation_reason = 'Valid capture received after order failed/expired'`.
       - `trg_payment_exception_audit` (`0006`) logs immutable `admin_audit_logs` alert.
       - Set `payment_webhooks` (`status = 'processed'`, `processed_at = pg_catalog.now()`, `error_message = 'LATE_CAPTURE_ON_FAILED_ORDER_MANUAL_REVIEW'`).
       - Return **`'late_capture_manual_review'`** (`N-14a..f`).
     - **Branch C — Happy Path Active Order (`v_order.status IN ('created','pending','authorized')`):**
       - Atomically update `payment_orders -> 'captured'`, insert `teacher_unlocks`, update `matches -> 'contact_unlocked'` (logging `match_status_history`), set `payment_webhooks -> ('processed', now())`, and return **`'processed'`** (`03.8`, `N-03a/b/c`).

---

## 4. Failure Rollback, Independent Evidence Persistence & Reconciliation (`A4`)

- Whenever `process_razorpay_capture_webhook` raises an exception (e.g., `23514` cross-order `gateway_payment_id` reuse, tampered amount, unknown order, or transient DB error), PostgreSQL rolls back all writes inside the RPC transaction atomically.
- To prevent transaction rollback from erasing failure evidence:
  - `razorpay-webhook` catches RPC errors in Deno and runs a **separate top-level `service_role` write** to `public.payment_webhooks` (`ON CONFLICT (gateway, event_id) DO UPDATE SET attempts = payment_webhooks.attempts + 1, status = 'failed', processed_at = NULL, error_message = ...`).
  - Transient DB/network errors return HTTP `500` (triggering Razorpay retry); permanent `23514` domain/identity mismatches return HTTP `422` after persisting the failed webhook record cleanly.
- **`verify-payment` Reconciliation Path:** Polls Razorpay Orders/Payments API for stale `'created'`/`'pending'`/`'authorized'` orders or reported captures, calling `process_razorpay_capture_webhook` with deterministic `event_id = 'reconcile:' || pay_id` so interrupted webhooks or late captures converge safely into Branches `A1`–`C` without duplicate unlocks.

---

## 5. Concurrency-Safe Refunds & Unlock Immutability (`A5`, `A6`)

- **`public.teacher_unlocks`:** Bound to `(match_id, teacher_id)` and 4-column `(payment_order_id, teacher_id, match_id, purpose)` FKs, `trg_teacher_unlocks_verify_captured` (`23514`), and `trg_teacher_unlocks_immutable` (`42501` blocks `UPDATE` and `DELETE`).
- **`public.refunds`:** `trg_refunds_validate_total` locks parent `payment_transactions` `FOR UPDATE`, rejects `transaction_id` changes (`23514`), rejects non-captured transactions (`23514`), excludes `OLD.id` on `UPDATE`, and rejects `v_reserved + NEW.amount_minor > v_tx.amount_minor` (`23514`), paired with `uq_refunds_active_tx` and `gateway_refund_id UNIQUE`. Both `'late_capture'` and `'second_charge'` transactions remain `'captured'` so approved Ops (`C-01`) can later refund the exact extra `gateway_payment_id` without unlocking or affecting primary unlock payments.
