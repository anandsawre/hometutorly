# Home Tutorly — Executable Database Security Test Plan (V1.5.2)

> **Execution Status:** **51 pgTAP Assertions Authored (18 + 15 + 18) / 0 Executed / 0 Passed** — Pending `0001`–`0007` migrations and `supabase db reset` + `supabase test db`.  
> **Scope:** No migrations were run, no remote database was touched, and all approved V1.2–V1.5 business rules remain unchanged.

---

## 1. Assertion Reconciliation (V1.5.1 `42` -> V1.5.2 `51`)

| Test File | V1.5.1 `plan(N)` | V1.5.2 `plan(N)` | Delta & Reason |
|---|---:|---:|---|
| [01_rls_coverage_and_ownership.test.sql](file:///f:/Home%20Tutorly/supabase/tests/database/01_rls_coverage_and_ownership.test.sql) | 15 | **18** | Added `notifications.read_at` positive update (`lives_ok`), cross-user `storage.objects` `DELETE` block (`is_empty`), and approved `teacher_documents` `storage.objects` `DELETE` block (`is_empty`). |
| [02_auth_rpc_and_admin_escalation.test.sql](file:///f:/Home%20Tutorly/supabase/tests/database/02_auth_rpc_and_admin_escalation.test.sql) | 12 | **15** | Added `UPDATE` role-escalation blocks for Teacher A and Limited Admin on `user_roles` (`is_empty`), plus `super_admin` audit log verification in `admin_audit_logs`. |
| [03_payments_webhooks_and_refunds.test.sql](file:///f:/Home%20Tutorly/supabase/tests/database/03_payments_webhooks_and_refunds.test.sql) | 15 | **18** | Added non-captured transaction refund rejection (`23514`), `UPDATE` `OLD.id` exclusion check at exact remaining cap (`lives_ok`), and `UPDATE` over-cap rejection (`23514`). |
| **Total** | **42** | **51** | Every `plan(N)` exactly matches the SQL assertion count in each file. |

---

## 2. Authored `pgTAP` Test Suites (Single-Transaction Isolated Fixtures)

1. [01_rls_coverage_and_ownership.test.sql](file:///f:/Home%20Tutorly/supabase/tests/database/01_rls_coverage_and_ownership.test.sql) — **18 assertions**
   - Verifies **exactly 30** intended `public` tables (`relkind IN ('r', 'p')`, `NOT relispartition`, excluding extension-owned tables) and **0** tables with `relrowsecurity = false`.
   - Parent A/B address & requirement ownership isolation + composite FK checks (`23503`).
   - Self-match guard (`parent_id <> teacher_id`, `23514`) & zero pricing rejection (`23514`).
   - Conversation/message isolation for non-participant Teacher B (`is_empty` / `42501`).
   - Column-level `UPDATE` restrictions on `conversation_participants` (`last_read_at` `lives_ok` vs `user_id` `42501`) and `notifications` (`read_at` `lives_ok` vs `title` `42501`).
   - Storage bucket (`teacher-documents`, `5 MiB`, `public = false`, allowed MIME types) + `storage.objects` ownership: Teacher A upload (`lives_ok`), Teacher B upload denied (`42501`), Teacher B delete denied (`is_empty`), and Teacher A delete of approved `teacher_documents` file denied (`is_empty`).

2. [02_auth_rpc_and_admin_escalation.test.sql](file:///f:/Home%20Tutorly/supabase/tests/database/02_auth_rpc_and_admin_escalation.test.sql) — **15 assertions**
   - Complete `auth.users` columns + `ON CONFLICT (id) DO UPDATE` on `public.profiles` so `handle_new_user` cannot overwrite `status = 'suspended'` or `phone`.
   - `anon` (`42501`), pre-unlock Teacher A (`42501`), and non-matching Teacher B (`42501`) denied `get_unlocked_parent_contact`; Teacher A allowed (`1` row) after valid `teacher_unlocks` insert.
   - Suspended user denied `get_unlocked_parent_contact` (`42501`) and cannot self-activate `profiles.status` (`42501`).
   - Normal user cannot self-assign `admin` via `INSERT` (`42501`) or `UPDATE` (`is_empty`); Teacher cannot self-approve `verification_status` (`42501`).
   - Limited `admin` cannot grant `super_admin` via `INSERT` (`42501`) or `UPDATE` (`is_empty`), cannot self-grant `teachers.verify` (`42501`), and cannot approve `teacher_documents` (`is_empty` + `status` remains `'pending'`).
   - `super_admin` permission grant writes an immutable audit row to `admin_audit_logs`.

3. [03_payments_webhooks_and_refunds.test.sql](file:///f:/Home%20Tutorly/supabase/tests/database/03_payments_webhooks_and_refunds.test.sql) — **18 assertions**
   - `client_idempotency_key` uniqueness (`23505`) and `uq_payment_orders_active_match` duplicate active order prevention (`23505`).
   - Unpaid order cannot create `teacher_unlocks` (`23514`).
   - `anon` and `authenticated` denied `EXECUTE` on `process_razorpay_capture_webhook` (`42501`); webhook & refund checks run under `service_role`.
   - Mismatched amount / non-INR currency rejected (`23514`).
   - Atomic `payment.captured` (`'processed'`), duplicate `event_id` (`'duplicate_ignored'`), out-of-order `order.paid` (`'already_captured'`), and `COUNT = 1` for transactions and unlocks.
   - Interrupted/failed webhook (`status = 'failed'`, `processed_at IS NULL`) on uncaptured `order_rzp_3` replays cleanly (`'processed'`).
   - `teacher_unlocks` immutability against `DELETE` (`42501`).
   - Non-captured transaction refund rejected (`23514`), over-capture refund rejected (`23514`), `UPDATE` excluding `OLD.id` succeeds at exact remaining cap (`lives_ok`) and rejects over-cap (`23514`), and `refunds.transaction_id` immutability against an existing captured transaction (`23514`).

---

## 3. Migration SQLSTATE Contract (Zero-Wildcard `throws_ok`)

- **`42501` (`insufficient_privilege`):** `get_unlocked_parent_contact` authorization denials, `trg_profiles_guard`, `trg_teacher_profiles_guard`, `trg_conversation_participants_guard`, `trg_notifications_guard`, `trg_teacher_unlocks_immutable`, RLS `WITH CHECK` failures, and `REVOKE`/column-level `GRANT` denials.
- **`23514` (`check_violation`):** `trg_system_settings_validate_pricing`, `trg_teacher_unlocks_verify_captured`, `trg_refunds_validate_total` (non-captured tx, over-refund on `INSERT`/`UPDATE`, `transaction_id` immutability), and `process_razorpay_capture_webhook` amount/currency/event validation.
- **`23503` / `23505`:** Composite ownership FKs and unique/partial-unique indexes.

---

## 4. Test-to-Migration Dependency Matrix

| Test Suite / Assertions | `0001` Extensions & Enums | `0002` Identity, Roles & Settings | `0003` Parent & Teacher | `0004` Requirements & Matches | `0005` Payments & Unlocks | `0006` Chat, Audit & Platform | `0007` Storage Buckets & Policies |
|---|---|---|---|---|---|---|---|
| **01.1–01.2** (30-table RLS inventory) | All enums | `profiles`, `user_roles`, `admin_permissions`, `system_settings` | `parent_*` (3), `teacher_*` (6) | `tuition_*` (3), `matches`, `match_status_history` | `payment_*` (3), `refunds`, `teacher_unlocks` | `conversations`, `conversation_participants`, `messages`, `notifications`, `support_tickets`, `reviews`, `admin_audit_logs` | — |
| **01.3–01.5** (Composite FKs & self-match) | `requirement_status`, `match_status` | `profiles` | `parent_profiles`, `parent_addresses`, `teacher_profiles` | `tuition_requirements`, `matches` | — | — | — |
| **01.6** (Zero pricing rejected) | — | `system_settings`, `trg_system_settings_validate_pricing` | — | — | — | — | — |
| **01.7–01.8** (Parent A/B isolation) | — | `profiles`, `user_roles` | `parent_addresses` | `tuition_requirements` | — | — | — |
| **01.9–01.14** (Chat & column `UPDATE` guards) | — | `profiles` | — | `matches` | — | `conversations`, `conversation_participants`, `messages`, `notifications`, column `GRANT`s & guards | — |
| **01.15–01.18** (`storage.objects` & approved doc lock) | `verification_status` | `has_role('teacher')` | `teacher_profiles`, `teacher_documents` | — | — | — | `teacher-documents` bucket & RLS (`INSERT`/`DELETE`) |
| **02.1–02.5** (`get_unlocked_parent_contact` RPC) | `account_status`, `payment_status` | `profiles`, `current_user_is_active()` | `parent_addresses`, `teacher_profiles` | `tuition_requirements`, `matches` | `payment_orders`, `teacher_unlocks`, `get_unlocked_parent_contact` | — | — |
| **02.6–02.14** (Escalation & `admin_permissions`) | `app_role`, `verification_status` | `profiles`, `user_roles`, `admin_permissions`, `trg_profiles_guard`, `has_admin_permission()` | `teacher_profiles`, `teacher_documents`, `trg_teacher_profiles_guard` | — | — | — | — |
| **02.15** (Role/permission audit log) | `app_role` | `user_roles`, `admin_permissions` | — | — | — | `admin_audit_logs`, `trg_audit_sensitive_role_change` | — |
| **03.1–03.2** (Order idempotency & active index) | `payment_status` | `profiles` | `parent_*`, `teacher_*` | `tuition_requirements`, `matches` | `payment_orders` | — | — |
| **03.3–03.13** (Webhooks & `teacher_unlocks`) | `payment_status`, `match_status` | `profiles` | `parent_*`, `teacher_*` | `tuition_requirements`, `matches`, `match_status_history` | `payment_orders`, `payment_transactions`, `payment_webhooks`, `teacher_unlocks`, `process_razorpay_capture_webhook` | — | — |
| **03.14–03.18** (Refund cap, `OLD.id`, `transaction_id` immutability) | `refund_status`, `payment_status` | `profiles` | — | — | `payment_orders`, `payment_transactions`, `refunds`, `trg_refunds_validate_total` | — | — |

---

## 5. Tests Requiring Separate Database Sessions

Single-transaction `pgTAP` (`BEGIN; ... ROLLBACK;`) cannot verify true row-lock contention or cross-session visibility:
1. **Concurrent Refund Race (`trg_refunds_validate_total` `FOR UPDATE`):** Two parallel sessions `INSERT` 60% + 60% of a captured transaction's `amount_minor` -> exactly 1 succeeds and 1 fails (`23514`).
2. **Concurrent `create-payment-order` Active-Match Race (`uq_payment_orders_active_match`):** Two parallel sessions insert active orders for the same `(match_id, purpose)` with distinct `client_idempotency_key`s -> 1 inserts, 1 hits `23505` and returns the winning active order.
3. **Concurrent Webhook Replay (`process_razorpay_capture_webhook`):** Two parallel `service_role` calls with identical `(gateway, event_id)` or concurrent `payment.captured` + `order.paid` -> `payment_webhooks` `FOR UPDATE` serializes them so 1 returns `'processed'` and 1 returns `'duplicate_ignored'` / `'already_captured'`.

---

## 6. Tests Requiring a Running Local Supabase Instance

1. **All `pgTAP` Suites (`01`, `02`, `03`):** Require `0001`–`0007` migrations applied on Supabase PostgreSQL (`pgtap`, `pgcrypto`, `postgis`, `auth`, `storage`).
2. **GoTrue `handle_new_user` Trigger:** Real Email/Password and Phone OTP (nullable `email`) signups verifying `public.profiles` initialization and metadata stripping.
3. **PostgREST JWT Parity:** Verifying real GoTrue JWTs (`auth.uid()`, `auth.role()`) match simulated `SET LOCAL` claims.
4. **Supabase Storage API:** Verifying `createSignedUrl` (`authenticated` vs `service_role` avatar minting), `allowed_mime_types`, and `file_size_limit` (`2 MiB` / `5 MiB`) enforcement at the HTTP layer.
5. **Deno Edge Functions (`create-payment-order`, `razorpay-webhook`, `process-refund`):** Raw-byte `X-Razorpay-Signature` constant-time HMAC-SHA256 `401` rejection before any DB write, active-order retry reuse, expired-order turnover, and fail-closed `422` pricing checks.
