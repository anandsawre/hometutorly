# Home Tutorly — Executable Database Security Test Plan (V1.5)

> **Execution Status:** **34 pgTAP assertions Authored / 0 Executed / 0 Passed** — Pending `0001`–`0007` migrations and `supabase db reset` + `supabase test db`.

---

## 1. Authored `pgTAP` Test Suites (Single-Transaction Isolated Fixtures)

1. [01_rls_coverage_and_ownership.test.sql](file:///f:/Home%20Tutorly/supabase/tests/database/01_rls_coverage_and_ownership.test.sql) — **13 assertions**
   - Verifies RLS enabled on all **30** `public` tables.
   - Parent A/B address & requirement ownership isolation + composite FK checks.
   - Self-match guard (`parent_id <> teacher_id`) & zero pricing rejection.
   - Conversation/message isolation for non-participant Teacher B.
   - Column-level `UPDATE` restrictions on `conversation_participants.last_read_at` and `notifications.read_at`.
   - Storage bucket folder ownership (`storage.objects`).

2. [02_auth_rpc_and_admin_escalation.test.sql](file:///f:/Home%20Tutorly/supabase/tests/database/02_auth_rpc_and_admin_escalation.test.sql) — **10 assertions**
   - `anon` and non-matching Teacher B denied `get_unlocked_parent_contact`.
   - Teacher A denied before unlock, allowed after valid `teacher_unlocks` insert.
   - Suspended user denied `get_unlocked_parent_contact` and cannot self-activate `profiles.status`.
   - Normal user cannot self-assign `admin`; Teacher cannot self-approve `verification_status`.
   - Limited `admin` cannot grant `super_admin` and cannot approve `teacher_documents` without `teachers.verify`.

3. [03_payments_webhooks_and_refunds.test.sql](file:///f:/Home%20Tutorly/supabase/tests/database/03_payments_webhooks_and_refunds.test.sql) — **11 assertions**
   - `client_idempotency_key` uniqueness and `uq_payment_orders_active_match` duplicate active order prevention.
   - Unpaid order cannot create `teacher_unlocks`.
   - Mismatched amount / non-INR currency rejected by `process_razorpay_capture_webhook`.
   - Atomic capture + unlock, duplicate webhook `'duplicate_ignored'`, and interrupted/failed webhook recovery (`processed_at IS NULL`).
   - `teacher_unlocks` immutability against `DELETE`.
   - Refund over-capture rejection and `refunds.transaction_id` immutability on `UPDATE`.

---

## 2. Tests Requiring Separate Sessions / Edge Runtime (Outside Single-Transaction `pgTAP`)

1. **Multi-Session Refund Concurrency Test (Two Parallel `psql` / Deno Sessions):**
   - Session 1 & Session 2 simultaneously `INSERT INTO public.refunds` for 60% + 60% of a captured transaction's `amount_minor`.
   - Assert **exactly 1 succeeds** and **1 fails** (`23514`), verifying `SELECT ... FOR UPDATE` row locking prevents over-refunding.
2. **Razorpay Raw-Body HMAC Signature Rejection (Deno Edge Function Test):**
   - Send `POST /razorpay-webhook` with tampered body or invalid `X-Razorpay-Signature`; assert HTTP `401` before any `payment_webhooks` row is written.
