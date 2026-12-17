# Home Tutorly — Razorpay Payment & Idempotency Flow (V1.4)

> **Gateway Status:** Razorpay is proposed, pending merchant credentials and webhook secret approval.

---

## 1. Client-Bound Idempotent `create-payment-order`

1. Flutter generates a stable `client_idempotency_key` (UUIDv4) per checkout tap/session and sends `{ match_id, client_idempotency_key }` with JWT.
2. Edge Function verifies `auth.uid()` == `match.teacher_id`, `profiles.status = 'active'`, `match.status` eligible, and no existing `teacher_unlocks`.
3. Server reads `system_settings['contact_unlock_pricing']` (must be `currency = 'INR'`, `amount_minor > 0`; fails closed with `422` otherwise).
4. **Idempotency Lookup:**
   - Check `(user_id, match_id, purpose, client_idempotency_key)` in `payment_orders`: if found and `expires_at > now()`, return that exact order.
   - Also check `uq_payment_orders_active_match` (`status IN ('created','pending','authorized')` for `match_id`): if an active non-expired order already exists (even from a different retry key), return it instead of creating a second Razorpay order.
   - If the previous active order is expired (`expires_at <= now()`), mark it `'failed'` before creating a new order.
5. Create Razorpay Order (`receipt = order_id`, `amount = amount_minor`, `currency = 'INR'`) and persist `gateway_order_id`.

---

## 2. Webhook Verification, Deduplication & Recovery

1. Verify `X-Razorpay-Signature` via constant-time HMAC-SHA256 over the **raw** request body (`await req.text()`).
2. Call atomic RPC `process_razorpay_capture_webhook(...)`:
   - Deduplicates on `(gateway, event_id)` in `payment_webhooks`.
   - Locks `payment_webhooks` and `payment_orders` `FOR UPDATE`.
   - Validates `amount_minor` and `currency = 'INR'`.
   - Handles out-of-order events (`order.paid` after `payment.captured` -> no-op).
   - Atomically inserts `payment_transactions`, updates `payment_orders -> captured`, inserts `teacher_unlocks`, updates `matches -> contact_unlocked`, and marks `payment_webhooks.processed_at = now()`.
   - Interrupted runs leave `processed_at IS NULL` so Razorpay retries or a reconciliation job can safely replay.

---

## 3. Concurrency-Safe Refunds

- `trg_refunds_validate_total` locks `OLD.transaction_id` and `NEW.transaction_id` in deterministic ascending UUID order (`LEAST`/`GREATEST` `FOR UPDATE`), preventing deadlocks and concurrent over-refunding even when `refunds.transaction_id` is updated.
