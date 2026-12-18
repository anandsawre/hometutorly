# Home Tutorly — Executable Database Security Test Plan (V1.6.1)

> **Historical Baseline Preserved:** **76 `pgTAP` assertions** (`29 + 25 + 22`) currently authored in `supabase/tests/database/*.test.sql` (**0 Executed / 0 Passed**).  
> **V1.6.1 Test Quality Audit:** Identifies weak assertions (including splitting `03.11`), missing negative cases, SQLSTATE verification, the `is_contact_unlocked()` `anon` contradiction fix, and newly required V1.6.1 assertions (**tracked separately** from the historical 76 baseline).  
> **Cross-References:** [DATABASE_SCHEMA_V1.6.1.md](file:///f:/Home%20Tutorly/docs/database/DATABASE_SCHEMA_V1.6.1.md) | [RLS_SECURITY_MATRIX_V1.6.1.md](file:///f:/Home%20Tutorly/docs/security/RLS_SECURITY_MATRIX_V1.6.1.md) | [RAZORPAY_PAYMENT_FLOW_V1.6.1.md](file:///f:/Home%20Tutorly/docs/payments/RAZORPAY_PAYMENT_FLOW_V1.6.1.md)

---

## 1. Historical 76-Assertion Baseline (`01`–`03`, Unmodified & `Unverified`)

All 76 baseline assertions remain mapped identically to `DATABASE_SECURITY_TEST_PLAN_V1.6.md` §1 (`01`: `29`, `02`: `25`, `03`: `22` — **0 Executed / 0 Passed**).

### 1.1 Quality Review of All 76 Baseline Assertions

| ID / Range | Audit Finding (Weak Assertion / Missing Case / SQLSTATE Check) | V1.6.1 Required Test Remediation |
|---|---|---|
| **`03.11`** *(Weak Combined Sum)* | Asserts `count(payment_transactions) + count(teacher_unlocks) = 2`, which would falsely pass with `2 + 0` or `0 + 2`. | **Split into 2 separate assertions** (`N-01` & `N-02` below): `payment_transactions` count = `1` AND `teacher_unlocks` count = `1`. |
| **`03.8`, `03.12`** *(Weak State Checks)* | Only assert RPC return string `'processed'`; do not check resulting `payment_orders.status = 'captured'`, `matches.status = 'contact_unlocked'`, `match_status_history`, or `payment_webhooks.processed_at IS NOT NULL`. | Add post-capture & post-recovery state assertions (`N-03`–`N-04`). |
| **`02.15`–`02.18`** *(Weak Audit Checks)* | Assert `count(*)` by `actor_id` + `target_table`, without verifying `action` (`INSERT`/`UPDATE`/`DELETE`), `target_id`, or `metadata` values. | Add payload/action assertions (`N-05`). |
| **`01.29`** *(Missing Trigger/Default Priv Check)* | Verifies `anon` lacks `EXECUTE` on `SECURITY DEFINER` and `authenticated` lacks webhook RPC, but omits checking `authenticated` lacks `EXECUTE` on trigger functions and misses `auth`/`storage`/`extensions` `CREATE` checks. | Add schema privilege checks for `auth`, `storage`, `extensions` and trigger-function `EXECUTE` denial check (`N-06`–`N-07`). |
| **`01.15`–`01.26`** *(Missing Negative Cases)* | Tests `teacher-documents` only; lacks `parent`-only user upload denial (`has_role('teacher')`), non-approved teacher doc owner update/delete positive path, and tests for `profile-avatars`, `qualification-certificates`, `support-attachments`. | Add multi-bucket & non-teacher negative storage cases (`N-08`–`N-10`). |
| **`02.7`–`02.13`** *(Missing Negative Cases)* | Tests `INSERT`/`UPDATE` on `user_roles` and `INSERT` on `admin_permissions`, but lacks `DELETE` on `user_roles` and `UPDATE`/`DELETE` on `admin_permissions` by non-`super_admin`. | Add `DELETE`/`UPDATE` escalation denial tests (`N-11`–`N-12`). |
| **`03.1`–`03.22`** *(Missing Negative Cases)* | Missing `gateway_payment_id` cross-order reuse test, late capture on `failed` order test, `teacher_unlocks` `UPDATE` immutability test, `uq_refunds_active_tx` (`23505`) test, and client `DELETE`/`UPDATE` denials on `payment_*` / `refunds`. | Add payment identity & late-capture assertions (`N-13`–`N-18`). |
| **`SQLSTATE` Verification (`01`–`03`)** | Verified all `76` baseline assertions: zero wildcard `NULL` SQLSTATEs; `02.19`–`02.23` (`42501`) match revoked table grants on `admin_audit_logs`; `02.24`–`02.25` (`42501`) match `trg_admin_audit_logs_immutable`; `01.12`/`01.14` (`42501`) match column grants; `03.1`–`03.2` (`23505`) match unique indexes; `03.3`, `03.6`–`03.7`, `03.14`–`03.18` (`23514`) match trigger `check_violation`. *(All remain `Unverified` until `supabase test db` executes).* | Preserve SQLSTATE contract across `0001`–`0007`. |

---

## 2. Newly Required V1.6.1 Assertions (Tracked Separately from the 76 Baseline)

These **22 new assertions** (`N-01` through `N-22`) must be added when authoring `0001`–`0007` (either in a new `04_v161_security_and_rpcs.test.sql` or in the migration-phase test update):

### 2.1 Split & Strengthened Assertions for Existing Suites (`N-01`–`N-18`)
- **`N-01` & `N-02` *(Replaces combined `03.11`)*:** Assert `(SELECT count(*)::int FROM public.payment_transactions WHERE order_id = 'dddd1111...') = 1` AND separately assert `(SELECT count(*)::int FROM public.teacher_unlocks WHERE match_id = 'bbbb1111...') = 1`.
- **`N-03`:** After `03.8`, assert `payment_orders.status = 'captured'` and `matches.status = 'contact_unlocked'` and `match_status_history` count = `1`.
- **`N-04`:** After `03.12`, assert `payment_webhooks` for `evt_interrupted_1` has `status = 'processed'` and `processed_at IS NOT NULL`.
- **`N-05`:** After `02.15`–`02.18`, assert `admin_audit_logs.action` (`'INSERT'`, `'DELETE'`, `'UPDATE'`) and `metadata` match the exact permission/role changed.
- **`N-06`:** Assert `NOT has_schema_privilege('anon', s, 'CREATE') AND NOT has_schema_privilege('authenticated', s, 'CREATE')` for `s IN ('public', 'auth', 'storage', 'extensions')`.
- **`N-07`:** Assert `authenticated` holds **zero** `EXECUTE` privilege on any trigger function (`trg_*`, `handle_new_user`) in `public`.
- **`N-08`:** Assert `parent`-only user cannot `INSERT` into `storage.objects` for `teacher-documents` (`42501`, `has_role('teacher')`).
- **`N-09`:** Assert `Teacher A` CAN `DELETE`/`UPDATE` a **non-approved** (`'pending'`) document object in `teacher-documents` (`lives_ok`), proving the lock in `01.18`–`01.20` is strictly conditional on `status = 'approved'`.
- **`N-10`:** Assert cross-user isolation on `profile-avatars`, `qualification-certificates`, and `support-attachments` (`resolved` ticket lock).
- **`N-11` & `N-12`:** Assert Limited Admin cannot `DELETE` from `user_roles` (`is_empty`) and cannot `UPDATE` or `DELETE` `admin_permissions` (`is_empty`).
- **`N-13` *(V1.6.1 Correction #2 — Gateway Payment Identity)*:** Calling `process_razorpay_capture_webhook` with `order_rzp_3` and an **already-used `gateway_payment_id = 'pay_rzp_1'`** raises `23514`, leaves `order_rzp_3` in `'created'`, and creates `0` `teacher_unlocks` for `bbbb4444...`.
- **`N-14` *(V1.6.1 Correction #1 — Late Capture on Failed Order)*:** Calling `process_razorpay_capture_webhook` for an order already marked `status = 'failed'` returns `'late_capture_manual_review'`, leaves `payment_orders.status = 'failed'`, records `payment_transactions` with `raw_metadata->>'late_capture' = 'true'`, creates **`0` `teacher_unlocks`**, and keeps `matches.status` unchanged (no silent unlock!).
- **`N-15`:** `UPDATE` on `public.teacher_unlocks` as `service_role` fails with `42501` (`trg_teacher_unlocks_immutable`).
- **`N-16`:** Second simultaneous `'requested'` refund on the same captured transaction (`uq_refunds_active_tx`) fails with `23505` even when sum `<= amount_minor`.
- **`N-17`:** Unknown `gateway_order_id` or unsupported `event_type` (e.g., `'refund.created'`) in `process_razorpay_capture_webhook` fails with `23514`.
- **`N-18`:** `authenticated` cannot `UPDATE` or `DELETE` `payment_orders`, `payment_transactions`, `refunds`, or `payment_webhooks` (`42501`).

### 2.2 V1.6.1 Corrected RPC & Match State Assertions (`N-19`–`N-22`)
- **`N-19` *(V1.6.1 Correction #4 — `is_contact_unlocked` `anon` Denial)*:**
  - `SET LOCAL ROLE anon;` -> `SELECT public.is_contact_unlocked('bbbb1111...');` **MUST throw `'42501'`** (`REVOKE ALL FROM PUBLIC, anon`), resolving the V1.6 contradiction.
  - `SET LOCAL ROLE authenticated;` -> returns `false` for suspended user, non-participant, or locked match, and `true` for unlocked match participant.
- **`N-20` (`list_approved_teachers`):** `anon` raises `42501`; suspended user raises `42501`; `p_limit = 51` raises `22023`; active caller sees only `'approved'` + active + `is_accepting_students = true` teachers with zero PII columns.
- **`N-21` (`transition_match_status` & `trg_matches_validate_transition`):** Non-`service_role` cannot transition any match to `'contact_unlocked'` (`42501`); participant transitions remain fail-closed (`42501`) until `C-02` business approval; terminal statuses (`'rejected'`, `'cancelled'`, `'completed'`) cannot transition (`23514`).
- **`N-22` (`match_status_history` Triggers & `active_user_role` Guard):** Match `INSERT` and `UPDATE OF status` automatically append to `match_status_history`; `UPDATE`/`DELETE` on `match_status_history` fails with `42501`; setting `profiles.active_user_role = 'admin'` raises `23514` and setting `'teacher'` without holding `'teacher'` role raises `42501`.

---

## 3. Edge Function, Storage HTTP & Multi-Session Concurrency Suites

Preserved from [DATABASE_SECURITY_TEST_PLAN_V1.6.md](file:///f:/Home%20Tutorly/docs/testing/DATABASE_SECURITY_TEST_PLAN_V1.6.md) §2.2–§2.5 (all **Unverified** until local Supabase stack + Edge Functions exist):
- **Deno Edge Function `razorpay-webhook`:** Raw-byte HMAC-SHA256 `200` vs tampered/missing signature `401` with `0` DB writes; payload `order_id`/`payment_id` cross-check.
- **Storage HTTP API:** `2 MiB`/`5 MiB` `file_size_limit`, `allowed_mime_types`, and `createSignedUrl` vs `service_role` avatar minting.
- **Parallel Multi-Session Concurrency:** Two-session `FOR UPDATE` refund race (`1` commits, `1` fails `23514`), parallel `create-payment-order` race (`23505` handled idempotently), and parallel duplicate webhook delivery (`1` `'processed'`, `1` `'duplicate_ignored'`).
