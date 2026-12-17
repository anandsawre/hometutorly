# Home Tutorly — Razorpay Payment & Unlock Architecture (V1.3)

> **Gateway Status:** Razorpay is proposed, pending merchant credentials and webhook secret approval.  
> **Client Trust Model:** Zero client trust. Flutter checkout callbacks only trigger UI refresh/polling; only server-verified Razorpay webhooks or server-to-server `verify-payment` can capture an order and unlock contact details.

---

## 1. Idempotent `create-payment-order` Workflow

1. **Authenticate & Authorize:**
   - Validate JWT -> `v_teacher_id = auth.uid()`.
   - Verify `profiles.status = 'active'` and `has_role('teacher')`.
   - Load `matches` for `match_id`: assert `match.teacher_id = v_teacher_id` and `match.status` is eligible (`'parent_interested'` or `'teacher_accepted'`).
   - Assert no row exists in `teacher_unlocks` for `match_id`.
2. **Server-Side Pricing Read (Fail-Closed):**
   - Read `system_settings['contact_unlock_pricing']`.
   - If missing, `currency != 'INR'`, or `amount_minor <= 0`, return HTTP `422` (`PRICING_NOT_CONFIGURED`). Never fall back to `0` or accept a client amount.
3. **Prevent Duplicate Active Orders:**
   - Check for an existing `payment_orders` row with `match_id`, `purpose = 'contact_unlock'`, and `status IN ('created', 'pending', 'authorized')`:
     - If present and not expired (`expires_at > now()`) and `amount_minor == current_price`, return the existing `{ order_id, gateway_order_id, amount_minor, currency }` idempotently.
     - If expired, mark `'failed'` (expired) before creating a new order.
4. **Server Idempotency Key & Razorpay API Call:**
   - Generate `idempotency_key = "unlock:" + match_id + ":" + v_teacher_id + ":" + nonce_or_attempt`.
   - Insert `payment_orders` (`status = 'created'`, `amount_minor` snapshotted) **or** create Razorpay Order with `receipt = order_id` and `timeout = 10s`.
   - **Failure Recovery:** If Razorpay succeeds but DB update fails, log `gateway_order_id` and reconcile via `verify-payment` / scheduled reconciliation querying Razorpay Orders by `receipt = order_id`.

---

## 2. Raw-Body Webhook Verification & Atomic Processing (`razorpay-webhook`)

1. **Raw Body Signature Verification:**
   - Read raw request bytes/text **before** `JSON.parse`: `const rawBody = await req.text();`
   - Compute `HMAC-SHA256(rawBody, RAZORPAY_WEBHOOK_SECRET)` and compare using constant-time equality against `X-Razorpay-Signature`. Reject mismatches with HTTP `401`.
2. **Event Deduplication:**
   - Extract `event_id = req.headers.get('x-razorpay-event-id')` (fallback to deterministic hash if header absent), `event_type = payload.event`.
   - Call atomic RPC `public.process_razorpay_capture_webhook(p_gateway, p_event_id, p_event_type, p_gateway_order_id, p_gateway_payment_id, p_amount_minor, p_currency, p_payload)`:
     - `INSERT INTO payment_webhooks (...) ON CONFLICT (gateway, event_id) DO NOTHING;`
     - `SELECT * INTO v_wh FROM payment_webhooks WHERE gateway = p_gateway AND event_id = p_event_id FOR UPDATE;`
     - If `v_wh.processed_at IS NOT NULL`, return `status = 'duplicate_ignored'` (`200 OK`).
     - Lock `payment_orders` `FOR UPDATE` by `gateway_order_id`.
     - Verify `payment_orders.amount_minor = p_amount_minor` and `p_currency = 'INR'`.
     - If `payment_orders.status = 'captured'` (e.g., out-of-order `order.paid` after `payment.captured`), mark webhook `processed` and return `already_captured` without duplicating `payment_transactions` or `teacher_unlocks`.
     - Otherwise, inside the same transaction:
       1. `INSERT INTO payment_transactions (...) ON CONFLICT (gateway_payment_id) DO NOTHING`
       2. `UPDATE payment_orders SET status = 'captured', updated_at = now()`
       3. `INSERT INTO teacher_unlocks (match_id, teacher_id, payment_order_id, purpose) ... ON CONFLICT (match_id) DO NOTHING`
       4. `UPDATE matches SET status = 'contact_unlocked', updated_at = now()` + `INSERT INTO match_status_history`
       5. `UPDATE payment_webhooks SET status = 'processed', processed_at = now()`
3. **Interrupted Processing Recovery:**
   - Any unhandled exception rolls back the entire transaction; `payment_webhooks.processed_at` remains `NULL`, allowing Razorpay retries or a reconciliation worker to re-run safely.

---

## 3. Concurrency-Safe Refund Flow

- Admin with `has_admin_permission('payments.refund')` invokes `process-refund`.
- DB `trg_refunds_validate_total` locks `payment_transactions` `FOR UPDATE`, sums `requested + processing + succeeded` refunds, and rejects any request where `reserved + new_amount > captured_amount`.
