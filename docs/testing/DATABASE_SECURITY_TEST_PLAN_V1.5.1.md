# Home Tutorly — Executable Database Security Test Plan (V1.5.1)

> **Execution Status:** **42 pgTAP Assertions Authored / 0 Executed / 0 Passed** — Pending `0001`–`0007` migrations and `supabase db reset` + `supabase test db`.  
> **Scope:** No migrations were run, no remote database was touched, and all approved V1.2–V1.5 business rules remain unchanged.

---

## 1. Authored `pgTAP` Test Suites (Single-Transaction Isolated Fixtures)

1. [01_rls_coverage_and_ownership.test.sql](file:///f:/Home%20Tutorly/supabase/tests/database/01_rls_coverage_and_ownership.test.sql) — **15 assertions**
   - Verifies **exactly 30** intended `public` tables (`relkind IN ('r', 'p')`, `NOT relispartition`, excluding extension-owned tables) and **0** tables with `relrowsecurity = false`.
   - Parent A/B address & requirement ownership isolation + composite FK checks (`23503`).
   - Self-match guard (`parent_id <> teacher_id`, `23514`) & zero pricing rejection (`23514`).
   - Conversation/message isolation for non-participant Teacher B (`is_empty` / `42501`).
   - Column-level `UPDATE` restrictions on `conversation_participants.last_read_at` (`lives_ok`) vs protected `user_id` (`42501`), and `notifications.title` (`42501`).
   - Seeds `teacher-documents` bucket idempotently and verifies both Teacher A valid upload (`lives_ok`) and Teacher B cross-folder upload denial (`42501`).

2. [02_auth_rpc_and_admin_escalation.test.sql](file:///f:/Home%20Tutorly/supabase/tests/database/02_auth_rpc_and_admin_escalation.test.sql) — **12 assertions**
   - Uses complete `auth.users` columns and `ON CONFLICT (id) DO UPDATE` on `public.profiles` so `handle_new_user` triggers cannot mask `status = 'suspended'` or `phone`.
   - `anon` (`42501`), pre-unlock Teacher A (`42501`), and non-matching Teacher B (`42501`) denied `get_unlocked_parent_contact`; Teacher A allowed (`1` row) after valid `teacher_unlocks` insert.
   - Suspended user denied `get_unlocked_parent_contact` (`42501`) and cannot self-activate `profiles.status` (`42501`).
   - Normal user cannot self-assign `admin` (`42501`); Teacher cannot self-approve `verification_status` (`42501`).
   - Limited `admin` cannot grant `super_admin` (`42501`), cannot self-grant `teachers.verify` (`42501`), and cannot approve `teacher_documents` (`is_empty` + `status` remains `'pending'`).

3. [03_payments_webhooks_and_refunds.test.sql](file:///f:/Home%20Tutorly/supabase/tests/database/03_payments_webhooks_and_refunds.test.sql) — **15 assertions**
   - `client_idempotency_key` uniqueness (`23505`) and `uq_payment_orders_active_match` duplicate active order prevention (`23505`).
   - Unpaid order cannot create `teacher_unlocks` (`23514`).
   - `anon` and `authenticated` denied `EXECUTE` on `process_razorpay_capture_webhook` (`42501`); webhook & refund tests run under `service_role`.
   - Mismatched amount / non-INR currency rejected (`23514`).
   - Atomic `payment.captured` (`'processed'`), duplicate `event_id` (`'duplicate_ignored'`), out-of-order `order.paid` (`'already_captured'`), and `COUNT = 1` for transactions and unlocks.
   - Interrupted/failed webhook (`status = 'failed'`, `processed_at IS NULL`) on uncaptured `order_rzp_3` replays cleanly (`'processed'`).
   - `teacher_unlocks` immutability against `DELETE` (`42501`).
   - Refund over-capture rejection (`23514`) and `refunds.transaction_id` immutability against an **existing** captured `payment_transactions` row (`23514`).

---

## 2. Migration SQLSTATE Contract (Required for Zero-Wildcard `throws_ok`)

When authoring `0001`–`0007`:
- **`42501` (`insufficient_privilege`):** `get_unlocked_parent_contact` authorization failures (unauthenticated, suspended, non-owner, locked), `trg_profiles_guard`, `trg_teacher_profiles_guard`, `trg_teacher_unlocks_immutable`, RLS policy violations, and `REVOKE`/column-level `GRANT` denials.
- **`23514` (`check_violation`):** `trg_system_settings_validate_pricing`, `trg_teacher_unlocks_verify_captured`, `trg_refunds_validate_total` (over-refund & `transaction_id` immutability), and `process_razorpay_capture_webhook` amount/currency validation.
- **`23503` (`foreign_key_violation`) / `23505` (`unique_violation`):** Composite FKs and idempotency/partial unique indexes.

---

## 3. Test-to-Migration Dependency Matrix

| Test Suite / Assertions | `0001` Extensions & Enums | `0002` Identity, Roles & Settings | `0003` Parent & Teacher | `0004` Requirements & Matches | `0005` Payments & Unlocks | `0006` Chat, Notifs & Platform | `0007` Storage Buckets & Policies |
|---|---|---|---|---|---|---|---|
| **01.1–01.2** (30-table RLS inventory) | All enums | `profiles`, `user_roles`, `admin_permissions`, `system_settings` | `parent_*` (3), `teacher_*` (6) | `tuition_*` (3), `matches`, `match_status_history` | `payment_*` (3), `refunds`, `teacher_unlocks` | `conversations`, `conversation_participants`, `messages`, `notifications`, `support_tickets`, `reviews`, `admin_audit_logs` | — |
| **01.3–01.5** (Composite FKs & self-match) | `requirement_status`, `match_status` | `profiles` | `parent_profiles`, `parent_addresses`, `teacher_profiles` | `tuition_requirements`, `matches` | — | — | — |
| **01.6** (Zero pricing rejected) | — | `system_settings`, `trg_system_settings_validate_pricing` | — | — | — | — | — |
| **01.7–01.8** (Parent A/B isolation) | — | `profiles`, `user_roles` | `parent_addresses` | `tuition_requirements` | — | — | — |
| **01.9–01.13** (Chat & column `UPDATE` guards) | — | `profiles` | — | `matches` | — | `conversations`, `conversation_participants`, `messages`, `notifications`, column `GRANT`s & guards | — |
| **01.14–01.15** (`storage.objects` ownership) | — | `has_role('teacher')` | `teacher_profiles` | — | — | — | `teacher-documents` bucket & RLS policies |
| **02.1–02.5** (`get_unlocked_parent_contact` RPC) | `account_status`, `payment_status` | `profiles`, `current_user_is_active()` | `parent_addresses`, `teacher_profiles` | `tuition_requirements`, `matches` | `payment_orders`, `teacher_unlocks`, `get_unlocked_parent_contact` | — | — |
| **02.6–02.12** (Escalation & `admin_permissions`) | `app_role`, `verification_status` | `profiles`, `user_roles`, `admin_permissions`, `trg_profiles_guard`, `has_admin_permission()` | `teacher_profiles`, `teacher_documents`, `trg_teacher_profiles_guard` | — | — | — | — |
| **03.1–03.2** (Order idempotency & active index) | `payment_status` | `profiles` | `parent_*`, `teacher_*` | `tuition_requirements`, `matches` | `payment_orders` | — | — |
| **03.3–03.13** (Webhooks & `teacher_unlocks`) | `payment_status`, `match_status` | `profiles` | `parent_*`, `teacher_*` | `tuition_requirements`, `matches`, `match_status_history` | `payment_orders`, `payment_transactions`, `payment_webhooks`, `teacher_unlocks`, `process_razorpay_capture_webhook` | — | — |
| **03.14–03.15** (Refund cap & `transaction_id` immutability) | `refund_status` | `profiles` | — | — | `payment_orders`, `payment_transactions`, `refunds`, `trg_refunds_validate_total` | — | — |

---

## 4. Tests Requiring Separate Database Sessions

Single-transaction `pgTAP` (`BEGIN; ... ROLLBACK;`) cannot test true lock contention or cross-session visibility:
1. **Multi-Session Concurrent Refund Race (`trg_refunds_validate_total` `FOR UPDATE`):**
   - Two parallel `psql` / Deno worker sessions simultaneously `INSERT INTO public.refunds` for 60% + 60% of the same captured `payment_transactions` row.
   - Verify **exactly 1 succeeds** and **1 fails** with SQLSTATE `23514`.
2. **Multi-Session Concurrent `create-payment-order` Active Order Race (`uq_payment_orders_active_match`):**
   - Two parallel sessions attempt to insert active `payment_orders` for the same `(match_id, purpose)` with different `client_idempotency_key`s.
   - Verify **exactly 1 succeeds** and **1 fails** with `23505` (or waits and returns the existing order in the Edge Function).
3. **Multi-Session Concurrent Webhook Replay (`process_razorpay_capture_webhook`):**
   - Two parallel `service_role` calls with identical `(gateway, event_id)` or concurrent `payment.captured` + `order.paid`.
   - Verify `payment_webhooks` `FOR UPDATE` serializes them so **1 returns `'processed'`** and **1 returns `'duplicate_ignored'` / `'already_captured'`**, with `COUNT(payment_transactions) = 1` and `COUNT(teacher_unlocks) = 1`.

---

## 5. Tests Requiring a Running Local Supabase Instance

These cannot be verified by static SQL review or standalone PostgreSQL without the full Supabase stack (`supabase start`):
1. **All `pgTAP` Suites (`01`, `02`, `03`):** Require `0001`–`0007` migrations applied on Supabase PostgreSQL with `pgtap`, `pgcrypto`, `postgis` (`extensions` schema), `auth.users`, and `storage.buckets` / `storage.objects`.
2. **GoTrue `auth.users` -> `public.profiles` Trigger (`handle_new_user`):** End-to-end signup via Email/Password and Phone OTP (nullable `email`) verifying `profiles` creation and `admin`/`super_admin` metadata stripping.
3. **PostgREST JWT Claims & `SET LOCAL ROLE` Parity:** Verifying Flutter/HTTP requests with real GoTrue JWTs (`auth.uid()`, `auth.role()`) match `SET LOCAL request.jwt.claim.sub` behavior.
4. **Supabase Storage API & Signed URLs:** Verifying `createSignedUrl`, MIME type enforcement, and `5 MiB` / `2 MiB` bucket size limits through the Storage HTTP service (`0007` bucket config).
5. **Deno Edge Functions (`razorpay-webhook`, `create-payment-order`, `process-refund`):**
   - Raw-body `X-Razorpay-Signature` constant-time HMAC-SHA256 verification (HTTP `401` on tampered body before any DB write).
   - Fail-closed `422` when `system_settings['contact_unlock_pricing']` is missing or invalid.
