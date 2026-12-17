# Home Tutorly — Razorpay Payment, Webhook & Refund Flow (V1.5)

> **Gateway Status:** Razorpay is proposed, pending merchant credentials and webhook secret approval.

---

## 1. Client-Bound Idempotent `create-payment-order`

- Flutter generates `client_idempotency_key` (UUIDv4) per checkout intent and sends `{ match_id, client_idempotency_key }`.
- Server checks `auth.uid() == match.teacher_id`, `profiles.status = 'active'`, eligible `match.status`, and no existing `teacher_unlocks`.
- Server reads `system_settings['contact_unlock_pricing']` (`currency = 'INR'`, `amount_minor > 0`; fails closed with `422` otherwise).
- Unique constraints `uq_payment_orders_idempotency (user_id, match_id, purpose, client_idempotency_key)` and `uq_payment_orders_active_match (match_id, purpose) WHERE status IN ('created','pending','authorized')` guarantee repeated retries return the same active order without creating duplicate Razorpay orders.

---

## 2. Raw-Body Webhook Verification, Recovery & Reconciliation

1. `razorpay-webhook` Edge Function reads raw bytes (`await req.text()`) and verifies `X-Razorpay-Signature` with constant-time HMAC-SHA256 using `RAZORPAY_WEBHOOK_SECRET`. Invalid signatures return HTTP `401` before any DB write.
2. Calls `process_razorpay_capture_webhook(...)` (`service_role` only):
   - Deduplicates `(gateway, event_id)` in `payment_webhooks`.
   - Locks `payment_webhooks` and `payment_orders` `FOR UPDATE`.
   - Validates `amount_minor` and `currency = 'INR'`.
   - Handles out-of-order events (`order.paid` after `payment.captured` -> `'already_captured'`).
   - Atomically inserts `payment_transactions`, marks `payment_orders` `'captured'`, inserts `teacher_unlocks`, updates `matches` to `'contact_unlocked'`, and sets `payment_webhooks.status = 'processed'`, `processed_at = now()`.
   - Interrupted/failed runs leave `processed_at IS NULL` and `status = 'failed'` (with `attempts` incremented) so Razorpay retries or reconciliation can replay safely.

---

## 3. Concurrency-Safe Refunds (`transaction_id` Immutable)

- `refunds.transaction_id` is **immutable** after `INSERT` (`trg_refunds_validate_total` rejects `NEW.transaction_id IS DISTINCT FROM OLD.transaction_id`).
- `BEFORE INSERT OR UPDATE` locks `payment_transactions` `FOR UPDATE`, verifies `status = 'captured'`, and enforces `SUM(requested + processing + succeeded) + NEW.amount_minor <= captured_amount_minor`.
- `uq_refunds_active_tx` prevents duplicate simultaneous `'requested'`/`'processing'` refund rows for the same transaction.
