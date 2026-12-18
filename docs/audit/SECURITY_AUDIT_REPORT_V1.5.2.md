# Home Tutorly — V1.5.2 Final Consistency & Security Audit Report

> **Audit Status:** Specification & Test Suite Audit Complete — **76 `pgTAP` assertions authored (29 + 25 + 22) / 0 executed / 0 passed.**  
> **Constraints Observed:** No migrations executed; no remote Supabase accessed; no approved business rules altered.

---

## 1. Assertion Count Reconciliation

Reconciled `DATABASE_SECURITY_TEST_PLAN_V1.5.2.md` and every `pgTAP` `SELECT plan(N)` statement against actual SQL assertions:

| Suite | V1.5.1 | V1.5.2 Pre-Audit | V1.5.2 Audited | `plan(N)` Match |
|---|---:|---:|---:|:---:|
| [01_rls_coverage_and_ownership.test.sql](file:///f:/Home%20Tutorly/supabase/tests/database/01_rls_coverage_and_ownership.test.sql) | 15 | 18 | **29** | Verified (`plan=29`, `assertions=29`) |
| [02_auth_rpc_and_admin_escalation.test.sql](file:///f:/Home%20Tutorly/supabase/tests/database/02_auth_rpc_and_admin_escalation.test.sql) | 12 | 15 | **25** | Verified (`plan=25`, `assertions=25`) |
| [03_payments_webhooks_and_refunds.test.sql](file:///f:/Home%20Tutorly/supabase/tests/database/03_payments_webhooks_and_refunds.test.sql) | 15 | 18 | **22** | Verified (`plan=22`, `assertions=22`) |
| **Total** | **42** | **51** | **76** | **Exact match (`76 / 76`)** |

All `throws_ok` assertions specify exact SQLSTATEs (`23503`, `23505`, `23514`, `42501`); zero wildcard `NULL` SQLSTATE expectations remain.

---

## 2. Security Findings & Corrections Verified in Specs & Tests

### A. Storage Security (Suite 01, Assertions 15–26 + [RLS_SECURITY_MATRIX_V1.5.2.md](file:///f:/Home%20Tutorly/docs/security/RLS_SECURITY_MATRIX_V1.5.2.md))
- Verified `storage.buckets` configuration (`public = false`, `2 MiB` / `5 MiB`, exact `allowed_mime_types`) for all four buckets.
- Added executable `pgTAP` coverage proving:
  - Teacher cannot overwrite (`UPDATE` metadata) or rename (`UPDATE` `name`) an approved document in `storage.objects`, nor alter `public.teacher_documents.storage_path`.
  - Teacher B cannot read/download Teacher A's private document in `storage.objects` or `public.teacher_documents`.
  - Limited Admin without `'teachers.verify'` cannot read verification documents, while an Authorized Verification Admin with `'teachers.verify'` can read both `storage.objects` and `public.teacher_documents`.

### B. Admin Audit Security (Suite 02, Assertions 15–25 + [RLS_SECURITY_MATRIX_V1.5.2.md](file:///f:/Home%20Tutorly/docs/security/RLS_SECURITY_MATRIX_V1.5.2.md))
- Added `trg_audit_sensitive_role_change` (`0006`) on `user_roles` and `admin_permissions` and `trg_admin_audit_logs_immutable` (`0006`) on `admin_audit_logs`.
- Added executable `pgTAP` coverage for `super_admin` permission grant/revocation audits, role assignment/revocation (`revoked_at`) audits, Limited Admin DML blocks (`INSERT`/`UPDATE`/`DELETE`), Super Admin `UPDATE`/`DELETE` blocks, and `service_role` immutability enforcement (`42501`).

### C. `SECURITY DEFINER` & Schema Anti-Shadowing (Suite 01, Assertions 27–29 + [RLS_SECURITY_MATRIX_V1.5.2.md](file:///f:/Home%20Tutorly/docs/security/RLS_SECURITY_MATRIX_V1.5.2.md))
- Updated all 19 `SECURITY DEFINER` functions (RPCs, RLS helpers, and triggers) to declare `SET search_path = ''`, `postgres` ownership, and full schema qualification (`public.*`, `auth.*`, `pg_catalog.*`, `extensions.*`).
- Revoked `CREATE` on `public` from `PUBLIC`, `anon`, and `authenticated`.
- Added `pg_proc` / `has_schema_privilege` / `has_function_privilege` assertions to Suite 01 (`27`–`29`).

### D. Payment Idempotency, Webhooks & Refunds (Suite 03, Assertions 1–22 + [RAZORPAY_PAYMENT_FLOW_V1.5.2.md](file:///f:/Home%20Tutorly/docs/payments/RAZORPAY_PAYMENT_FLOW_V1.5.2.md))
- Preserved all 18 existing assertions (including `OLD.id` exclusion on refund `UPDATE`, `transaction_id` immutability, non-captured tx rejection, and failed webhook recovery).
- Added assertions `19`–`22` verifying failed/expired order retry behavior (`uq_payment_orders_idempotency` rejects old key reuse; marking expired/failed releases `uq_payment_orders_active_match` for a new checkout intent).
- Documented Edge Function raw-byte HMAC-SHA256 `401` tests and multi-session `FOR UPDATE` / race-condition test procedures in [DATABASE_SECURITY_TEST_PLAN_V1.5.2.md](file:///f:/Home%20Tutorly/docs/testing/DATABASE_SECURITY_TEST_PLAN_V1.5.2.md).

---

## 3. Migration Compatibility Gap & Remaining Unverified Items

### Critical Finding — `0001`–`0007` Migrations & Edge Functions Not Yet Present in Workspace
Inspection of the repository confirmed:
- `supabase/migrations/` currently contains **only** [README.md](file:///f:/Home%20Tutorly/supabase/migrations/README.md) — **no `.sql` migration files `0001`–`0007` exist yet**.
- `supabase/functions/` currently contains **only** [health-check/index.ts](file:///f:/Home%20Tutorly/supabase/functions/health-check/index.ts) — `create-payment-order`, `razorpay-webhook`, and `process-refund` do not exist yet.

Consequently, all compatibility checks were validated against the **V1.5 / V1.5.2 design specifications**, and the following items remain **UNVERIFIED** until migrations and Edge Functions are authored and run locally:

1. **DDL & Migration Execution (`0001`–`0007`):** Actual table columns, defaults, composite FKs, partial unique indexes, trigger SQLSTATEs (`42501`/`23514`), and `SECURITY DEFINER` function signatures (`get_unlocked_parent_contact`, `process_razorpay_capture_webhook`) cannot be verified against live PostgreSQL until `0001`–`0007` are created and `supabase db reset` succeeds.
2. **pgTAP Execution (`76 / 76`):** `supabase test db` has not been executed (`0 Executed / 0 Passed`).
3. **GoTrue `auth.users` Schema & `handle_new_user` Trigger:** Fixture compatibility with the exact Supabase local GoTrue `auth.users` table and `AFTER INSERT` trigger requires `supabase start` + `supabase test db`.
4. **Supabase Storage HTTP Layer:** `file_size_limit` (`2 MiB` / `5 MiB`), `allowed_mime_types`, and `createSignedUrl` token validation cannot be tested via SQL `INSERT INTO storage.objects` and require the Storage API in a running local Supabase stack.
5. **Edge Function Raw-Body HMAC-SHA256 & Pricing Fail-Closed (`422`):** Requires implementing and serving `razorpay-webhook` and `create-payment-order` under Deno.
6. **Multi-Session Row-Lock Contention:** Concurrent `trg_refunds_validate_total` (`FOR UPDATE`), `uq_payment_orders_active_match`, and duplicate webhook races require two parallel DB sessions outside single-transaction `pgTAP`.
