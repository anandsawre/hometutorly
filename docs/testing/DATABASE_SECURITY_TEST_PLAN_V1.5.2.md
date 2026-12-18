# Home Tutorly — Executable Database Security Test Plan (V1.5.2)

> **Execution Status:** **76 pgTAP Assertions Authored (29 + 25 + 22) / 0 Executed / 0 Passed** — Pending `0001`–`0007` SQL migrations, Edge Function authoring (`razorpay-webhook`, `create-payment-order`), and local `supabase db reset` + `supabase test db`.  
> **Scope:** No migrations were run, no remote database was touched, and all approved V1.2–V1.5 business rules remain unchanged.

---

## 1. Assertion Count Reconciliation (V1.5.1 -> V1.5.2 Final Audit)

| Test File | V1.5.1 `plan(N)` | V1.5.2 Pre-Audit | V1.5.2 Final `plan(N)` | Actual SQL Assertions | Final Audit Additions |
|---|---:|---:|---:|---:|---|
| [01_rls_coverage_and_ownership.test.sql](file:///f:/Home%20Tutorly/supabase/tests/database/01_rls_coverage_and_ownership.test.sql) | 15 | 18 | **29** | **29** | Added approved doc overwrite/path-change blocks (`storage.objects` & `teacher_documents`), Teacher B private read blocks, Limited Admin vs Verification Admin (`teachers.verify`) read checks, `public` schema `CREATE` denial, and `SECURITY DEFINER` `search_path=''` / owner / `EXECUTE` catalog checks (`19`–`29`). |
| [02_auth_rpc_and_admin_escalation.test.sql](file:///f:/Home%20Tutorly/supabase/tests/database/02_auth_rpc_and_admin_escalation.test.sql) | 12 | 15 | **25** | **25** | Added permission revocation audit, role assignment & revocation audits, Limited Admin & Super Admin `admin_audit_logs` DML blocks, and `service_role` immutability trigger assertions (`16`–`25`). |
| [03_payments_webhooks_and_refunds.test.sql](file:///f:/Home%20Tutorly/supabase/tests/database/03_payments_webhooks_and_refunds.test.sql) | 15 | 18 | **22** | **22** | Preserved all `18` assertions (`OLD.id` exclusion on refund `UPDATE`, `transaction_id` immutability, failed webhook recovery) and added expired/failed order retry & idempotency-key boundary assertions (`19`–`22`). |
| **Total** | **42** | **51** | **76** | **76** | **100% match between `plan(N)` and actual SQL assertions.** |

---

## 2. Authored `pgTAP` Test Suites (Single-Transaction Isolated Fixtures)

1. [01_rls_coverage_and_ownership.test.sql](file:///f:/Home%20Tutorly/supabase/tests/database/01_rls_coverage_and_ownership.test.sql) — **29 assertions**
   - `1`–`2`: Exactly `30` intended `public` tables (`relkind IN ('r', 'p')`, `NOT relispartition`, non-extension-owned) and `0` with `relrowsecurity = false`.
   - `3`–`6`: Composite FKs (`23503`), self-match guard (`23514`), zero `contact_unlock_pricing` block (`23514`).
   - `7`–`14`: Parent A/B isolation, Teacher B chat isolation, column-level `UPDATE` guards on `conversation_participants.last_read_at` and `notifications.read_at`.
   - `15`–`26`: Storage bucket (`teacher-documents`, `5 MiB`, `public = false`, allowed MIME types) & `storage.objects` / `public.teacher_documents` policies — Teacher A upload (`lives_ok`), Teacher B upload/delete/read blocks, approved document delete/overwrite/path-rename blocks, Limited Admin vs Verification Admin (`teachers.verify`) read authorization.
   - `27`–`29`: Catalog security checks — `anon`/`authenticated` lack `CREATE` on `public`, all non-extension `SECURITY DEFINER` functions in `public` are owned by `postgres` with `search_path=''`, and restricted `EXECUTE` privileges are enforced.

2. [02_auth_rpc_and_admin_escalation.test.sql](file:///f:/Home%20Tutorly/supabase/tests/database/02_auth_rpc_and_admin_escalation.test.sql) — **25 assertions**
   - `1`–`5`: `get_unlocked_parent_contact` (`anon` denied `42501`, pre-unlock Teacher A denied `42501`, post-unlock Teacher A allowed, Teacher B denied `42501`, suspended user denied `42501`).
   - `6`–`14`: Escalation blocks (`profiles.status`, `user_roles` `INSERT` & `UPDATE` for normal user & limited admin, `teacher_profiles.verification_status`, `admin_permissions` self-grant, `teacher_documents` approval without `teachers.verify`).
   - `15`–`18`: Audit trail in `admin_audit_logs` for `super_admin` permission grant, permission revocation, role assignment, and role revocation (`revoked_at`).
   - `19`–`25`: `admin_audit_logs` immutability — Limited Admin (`INSERT`/`UPDATE`/`DELETE` denied `42501`), Super Admin (`UPDATE`/`DELETE` denied `42501`), and `service_role` (`UPDATE`/`DELETE` denied `42501` by `trg_admin_audit_logs_immutable`).

3. [03_payments_webhooks_and_refunds.test.sql](file:///f:/Home%20Tutorly/supabase/tests/database/03_payments_webhooks_and_refunds.test.sql) — **22 assertions**
   - `1`–`3`: `client_idempotency_key` uniqueness (`23505`), `uq_payment_orders_active_match` (`23505`), unpaid order unlock block (`23514`).
   - `4`–`12`: `anon`/`authenticated` denied `process_razorpay_capture_webhook` (`42501`), `service_role` mismatch rejections (`23514`), atomic `payment.captured` (`'processed'`), duplicate `event_id` (`'duplicate_ignored'`), out-of-order `order.paid` (`'already_captured'`), single transaction/unlock count (`2`), failed/interrupted webhook recovery (`processed_at IS NULL` -> `'processed'`).
   - `13`–`18`: `teacher_unlocks` `DELETE` immutability (`42501`), non-captured tx refund block (`23514`), over-refund block (`23514`), refund `UPDATE` excluding `OLD.id` at exact cap (`lives_ok`) & over cap (`23514`), and `refunds.transaction_id` immutability (`23514`).
   - `19`–`22`: Failed order blocks reuse of old `client_idempotency_key` (`23505`) while allowing a fresh key (`lives_ok`); expired `created` order blocks duplicate active order (`23505`) until marked `'failed'`, after which a new checkout intent succeeds (`lives_ok`).

---

## 3. Edge Function Level Tests (Webhook Signature Rejection)

*Status: Specification & Test Vectors Authored — Cannot execute until `supabase/functions/razorpay-webhook/index.ts` is implemented.*

Run against local `supabase functions serve` (`Deno.test`):

1. **Valid Raw-Body HMAC-SHA256 Signature (`200 OK`):**
   - Compute `HMAC-SHA256(rawBytes, RAZORPAY_WEBHOOK_SECRET)` as lowercase hex; send `POST /razorpay-webhook` with `X-Razorpay-Signature` and `x-razorpay-event-id`. Assert HTTP `200` and 1 `payment_webhooks` row created.
2. **Tampered Request Body (`401 Unauthorized` before DB writes):**
   - Sign `rawBodyA`, send `rawBodyB` (e.g. changing `"amount":19900` to `"amount":100` or altering JSON whitespace) with `rawBodyA`'s signature. Assert HTTP `401` and **0** new rows in `public.payment_webhooks`.
3. **Missing / Non-Hex / Truncated `X-Razorpay-Signature` (`401 Unauthorized` before DB writes):**
   - Send requests with omitted header, `"invalid"`, and 63-char hex. Assert HTTP `401` and **0** new rows in `public.payment_webhooks`.

---

## 4. Multi-Session Concurrency Test Instructions

Single-transaction `pgTAP` (`BEGIN; ... ROLLBACK;`) cannot test lock contention across concurrent sessions. Execute against local `supabase start` using two parallel `psql` connections (or parallel Deno clients):

1. **Concurrent Refund `FOR UPDATE` Race Test:**
   - Pre-seed a captured `payment_transactions` row (`amount_minor = 19900`, `0` existing refunds).
   - **Session 1:** `BEGIN; INSERT INTO public.refunds (transaction_id, requested_by, amount_minor, reason, status) VALUES ('<tx_id>', '<admin_id>', 12000, 'Race 1', 'requested');` (hold open with `pg_sleep(2)` before `COMMIT;`).
   - **Session 2 (started concurrently after 200ms):** `BEGIN; INSERT INTO public.refunds (transaction_id, requested_by, amount_minor, reason, status) VALUES ('<tx_id>', '<admin_id>', 12000, 'Race 2', 'requested'); COMMIT;`
   - **Expected Result:** Session 2 blocks on `SELECT ... FROM public.payment_transactions WHERE id = NEW.transaction_id FOR UPDATE` until Session 1 commits, then fails with SQLSTATE **`23514`** (`check_violation`); total committed refunds = `12000 <= 19900`.
2. **Concurrent `create-payment-order` Active Order Race:**
   - Send two parallel `POST /create-payment-order` requests for the same `match_id` with two distinct `client_idempotency_key`s.
   - **Expected Result:** `uq_payment_orders_active_match` allows only 1 `INSERT` and raises `23505` on the loser; both HTTP responses return the **same** `{ order_id, gateway_order_id }` with only **1** Razorpay order created.
3. **Concurrent Duplicate Webhook Delivery:**
   - Send two parallel `POST /razorpay-webhook` requests with identical `x-razorpay-event-id` and valid HMAC signature.
   - **Expected Result:** `payment_webhooks` `FOR UPDATE` serializes them; 1 returns `'processed'`, 1 returns `'duplicate_ignored'`, and `COUNT(payment_transactions) = 1`, `COUNT(teacher_unlocks) = 1`.

---

## 5. Test-to-Migration Dependency Matrix

| Test Suite / Assertions | `0001` Extensions & Enums | `0002` Identity, Roles & Settings | `0003` Parent & Teacher | `0004` Requirements & Matches | `0005` Payments & Unlocks | `0006` Chat, Audit & Platform | `0007` Storage Buckets & Policies |
|---|---|---|---|---|---|---|---|
| **01.1–01.2** (30-table RLS inventory) | All enums | `profiles`, `user_roles`, `admin_permissions`, `system_settings` | `parent_*` (3), `teacher_*` (6) | `tuition_*` (3), `matches`, `match_status_history` | `payment_*` (3), `refunds`, `teacher_unlocks` | `conversations`, `conversation_participants`, `messages`, `notifications`, `support_tickets`, `reviews`, `admin_audit_logs` | — |
| **01.3–01.6** (FKs, self-match, pricing) | `requirement_status`, `match_status` | `system_settings`, `trg_system_settings_validate_pricing` | `parent_profiles`, `parent_addresses`, `teacher_profiles` | `tuition_requirements`, `matches` | — | — | — |
| **01.7–01.14** (Isolation & column `UPDATE` guards) | — | `profiles`, `user_roles` | `parent_addresses` | `tuition_requirements`, `matches` | — | `conversations`, `conversation_participants`, `messages`, `notifications`, column `GRANT`s & guards | — |
| **01.15–01.26** (`storage.objects` & `teacher_documents`) | `verification_status` | `has_role()`, `has_admin_permission()` | `teacher_profiles`, `teacher_documents` | — | — | — | `teacher-documents` bucket & `INSERT`/`SELECT`/`UPDATE`/`DELETE` policies |
| **01.27–01.29** (Catalog `SECURITY DEFINER` checks) | `extensions` / `public` | Schema revokes & helpers | Guard triggers | — | `get_unlocked_parent_contact`, `process_razorpay_capture_webhook` | Guard & audit triggers | — |
| **02.1–02.14** (RPC, escalation & permissions) | `account_status`, `app_role`, `verification_status`, `payment_status` | `profiles`, `user_roles`, `admin_permissions`, `current_user_is_active()`, `trg_profiles_guard` | `parent_addresses`, `teacher_profiles`, `teacher_documents`, `trg_teacher_profiles_guard` | `tuition_requirements`, `matches` | `payment_orders`, `teacher_unlocks`, `get_unlocked_parent_contact` | — | — |
| **02.15–02.25** (Role/perm audit & immutability) | `app_role` | `user_roles`, `admin_permissions` | — | — | — | `admin_audit_logs`, `trg_audit_sensitive_role_change`, `trg_admin_audit_logs_immutable` | — |
| **03.1–03.22** (Idempotency, webhooks, refunds, retries) | `payment_status`, `match_status`, `refund_status` | `profiles` | `parent_*`, `teacher_*` | `tuition_requirements`, `matches`, `match_status_history` | `payment_orders`, `payment_transactions`, `refunds`, `payment_webhooks`, `teacher_unlocks`, `process_razorpay_capture_webhook`, `trg_refunds_validate_total` | — | — |
