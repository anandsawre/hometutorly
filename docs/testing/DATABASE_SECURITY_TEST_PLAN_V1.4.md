# Home Tutorly — Executable Database Security Test Plan (V1.4)

> **Execution Status:** **0 Executed / 0 Passed** — Tests are **Authored Only**; they cannot pass until migrations `0001`–`0007` are authored and run via `supabase db reset` + `supabase test db`.

---

## 1. Authored `pgTAP` Test Files (Not Yet Executed)

1. [01_rls_coverage_and_ownership.test.sql](file:///f:/Home%20Tutorly/supabase/tests/database/01_rls_coverage_and_ownership.test.sql) (6 assertions)
   - Verifies all **30** `public` tables have `relrowsecurity = true`.
   - Parent cannot attach another Parent's `address_id` to `tuition_requirements`.
   - `matches.parent_id` must equal `tuition_requirements.parent_id`.
   - Multi-role user cannot match with themselves (`parent_id <> teacher_id`).
   - Zero `contact_unlock_pricing` is rejected.
   - Teacher cannot unlock another Teacher's match.
2. [02_auth_rpc_and_admin_escalation.test.sql](file:///f:/Home%20Tutorly/supabase/tests/database/02_auth_rpc_and_admin_escalation.test.sql) (5 assertions)
   - `anon` cannot execute `get_unlocked_parent_contact`.
   - Suspended user cannot execute `get_unlocked_parent_contact`.
   - Non-admin cannot escalate `profiles.status`.
   - Teacher cannot self-approve `verification_status`.
   - `admin` without `teachers.verify` cannot approve `teacher_documents`.
3. [03_payments_webhooks_and_refunds.test.sql](file:///f:/Home%20Tutorly/supabase/tests/database/03_payments_webhooks_and_refunds.test.sql) (5 assertions)
   - Unpaid `payment_orders` cannot insert `teacher_unlocks`.
   - Mismatched captured amount in webhook is rejected.
   - Duplicate `(gateway, event_id)` webhook returns `'duplicate_ignored'` without duplicating transactions/unlocks.
   - Refund total exceeding captured `amount_minor` is rejected.
   - Updating `refunds.transaction_id` revalidates total against the new transaction.

---

## 2. Concurrent Refund Stress Test (To Execute Post-Migration)

Run two simultaneous `psql` / Node/Deno workers issuing `INSERT INTO public.refunds` for 60% + 60% of a captured transaction's `amount_minor`; assert **1 succeeds** and **1 fails** with `check_violation` (`23514`), proving `FOR UPDATE` row-locking prevents over-refunding.
