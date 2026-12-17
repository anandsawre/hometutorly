# Home Tutorly — Razorpay Contact Unlock & Payment Flow (V1.2)

> **Gateway Status:** Razorpay is the proposed gateway, pending final merchant credentials and webhook secret approval.  
> **Zero Client Trust:** Flutter clients never authorize unlocks or mark payments `captured`.

---

## 1. End-to-End Sequence

```mermaid
sequenceDiagram
    actor Teacher
    participant App as User App (Flutter)
    participant CreateOrder as Edge: create-payment-order
    participant DB as Supabase Postgres
    participant RZP as Razorpay API / Checkout
    participant Webhook as Edge: razorpay-webhook

    Teacher->>App: Tap "Unlock Parent Contact" on Match
    App->>CreateOrder: POST { match_id } (JWT)
    CreateOrder->>DB: Verify auth.uid() == match.teacher_id & not already unlocked
    CreateOrder->>DB: Read system_settings['contact_unlock_pricing'].amount_minor
    CreateOrder->>RZP: Create Razorpay Order (amount_minor, currency: INR)
    RZP-->>CreateOrder: razorpay_order_id
    CreateOrder->>DB: INSERT payment_orders (status: 'created', amount_minor snapshot)
    CreateOrder-->>App: { order_id, razorpay_order_id, amount_minor, currency }

    App->>RZP: Open Razorpay Checkout (publishable key_id only)
    RZP-->>App: Client callback (UI polling trigger ONLY)

    RZP->>Webhook: POST payment.captured (X-Razorpay-Signature)
    Webhook->>Webhook: Verify HMAC-SHA256 signature with RAZORPAY_WEBHOOK_SECRET
    Webhook->>DB: INSERT payment_webhooks (ON CONFLICT (gateway, event_id) DO NOTHING)
    Webhook->>DB: Verify amount_minor == payment_orders.amount_minor & currency == 'INR'
    Webhook->>DB: Transactional RPC:
    Note right of DB: 1. INSERT payment_transactions (captured)<br/>2. UPDATE payment_orders -> captured<br/>3. INSERT teacher_unlocks<br/>4. UPDATE matches -> contact_unlocked + history
```

---

## 2. Security & Idempotency Guarantees

1. **Configurable Price Snapshot:**
   - `create-payment-order` reads `system_settings['contact_unlock_pricing']` and snapshots `amount_minor` into `payment_orders`.
   - If Super Admin updates the price later, existing `payment_orders` retain their snapshotted `amount_minor`.
2. **Webhook Signature & Amount Verification:**
   - `razorpay-webhook` validates `X-Razorpay-Signature` using `crypto.subtle` HMAC-SHA256 against `RAZORPAY_WEBHOOK_SECRET`.
   - Rejects any capture where `captured_amount_minor != payment_orders.amount_minor` or `currency != 'INR'`.
3. **Idempotency:**
   - `payment_webhooks` enforces `UNIQUE (gateway, event_id)` so duplicate webhook retries are safely ignored.
   - `teacher_unlocks` enforces `UNIQUE (match_id)` and `UNIQUE (payment_order_id)` so one payment can never unlock multiple matches.
4. **Optional Client Verification Fallback:**
   - If the client finishes Checkout before the webhook arrives, `verify-payment` Edge Function may query Razorpay's Orders/Payments API **server-side** using `RAZORPAY_KEY_SECRET` and run the same idempotent capture + unlock transaction.
5. **Refund Integrity:**
   - `process-refund` Edge Function requires `has_admin_permission('payments.refund')`, calls Razorpay Refund API, writes `refunds` (checked by `trg_refunds_validate_total`), and logs to `admin_audit_logs`.
