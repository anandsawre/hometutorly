# Home Tutorly — Phase 2A Migration Implementation Report

> **Status:** SQL Migration Files Created (`0001`–`0007`) — **Not Applied to Supabase Cloud or Local Docker**  
> **Target Development Project:** `dibsufmhzoodhzmrkixu` (Verified PG `17.12`; `0` remote pushes or writes performed)  
> **Reusable Production Rule Applied:** `pgtap` is **excluded** from `0001`–`0007` (`CREATE EXTENSION pgtap` count inside migrations = `0`) and isolated in [enable_pgtap.sql](file:///f:/Home%20Tutorly/supabase/dev/enable_pgtap.sql).  
> **Frozen V1.6.3 Docs Preservation:** `0` `*V1.6.3*.md` files were modified.

---

## 1. Files Created & Updated

| Action | File Path | Purpose |
|---|---|---|
| Created | [0001_extensions_and_enums.sql](file:///f:/Home%20Tutorly/supabase/migrations/0001_extensions_and_enums.sql) | Schema `extensions`, `pgcrypto` + `postgis`, and all 8 `public` enums (`pgtap` intentionally excluded). |
| Created | [0002_identity_and_roles.sql](file:///f:/Home%20Tutorly/supabase/migrations/0002_identity_and_roles.sql) | Schema & default ACL lockdown, 4 identity/role/settings tables, `trg_touch_updated_at()`, 4 auth helpers, 3 `SECURITY DEFINER` triggers, and 14 RLS policies. |
| Created | [0003_parent_and_teacher_domains.sql](file:///f:/Home%20Tutorly/supabase/migrations/0003_parent_and_teacher_domains.sql) | 9 parent/teacher domain tables (with PostGIS `geography(Point, 4326)` generated columns + GIST indexes), `trg_teacher_profiles_guard`, `list_approved_teachers(...)`, and 34 RLS policies. |
| Created | [0004_requirements_and_matching.sql](file:///f:/Home%20Tutorly/supabase/migrations/0004_requirements_and_matching.sql) | 5 requirement/matching/history tables, composite `(address_id, parent_id)` & `(requirement_id, parent_id)` FKs, 3 matching triggers, `transition_match_status(...)` (`C-02` fail-closed), and 15 RLS policies. |
| Created | [0005_payments_and_unlocks.sql](file:///f:/Home%20Tutorly/supabase/migrations/0005_payments_and_unlocks.sql) | `payment_orders`, `payment_transactions` (with V1.6.3 `reconciliation_flag` / `reconciliation_reason`), `refunds`, `payment_webhooks`, `teacher_unlocks`, `trg_matches_verify_unlock` (zero forward refs), unlock/refund triggers, `process_razorpay_capture_webhook(...)`, `is_contact_unlocked(uuid)`, `get_unlocked_parent_contact(uuid)`, and 4 RLS policies. |
| Created | [0006_communication_and_platform.sql](file:///f:/Home%20Tutorly/supabase/migrations/0006_communication_and_platform.sql) | 7 communication/support/review/audit tables, column-level `UPDATE` grants, `is_conversation_participant(uuid)`, column/immutability/role-audit/payment-exception triggers, `C-05` `reviews.is_published DEFAULT false`, and 16 RLS policies. |
| Created | [0007_storage_buckets_and_policies.sql](file:///f:/Home%20Tutorly/supabase/migrations/0007_storage_buckets_and_policies.sql) | 4 private Storage buckets (`profile-avatars`, `teacher-documents`, `qualification-certificates`, `support-attachments`) and 16 separated `INSERT`/`SELECT`/`UPDATE`/`DELETE` policies on `storage.objects`. |
| Created | [enable_pgtap.sql](file:///f:/Home%20Tutorly/supabase/dev/enable_pgtap.sql) | Development/local-only `CREATE EXTENSION IF NOT EXISTS pgtap WITH SCHEMA extensions;` isolated outside `0001`–`0007`. |
| Updated | [README.md](file:///f:/Home%20Tutorly/supabase/migrations/README.md) | Documented V1.6.3 migration set vs. dev-only `pgtap` separation. |
| Created | [PHASE_2A_MIGRATION_IMPLEMENTATION_REPORT.md](file:///f:/Home%20Tutorly/docs/audit/PHASE_2A_MIGRATION_IMPLEMENTATION_REPORT.md) | This implementation and static verification report. |

---

## 2. Objects Implemented (Exact Static Inventory)

| Migration | Enums | Tables (`public`) | Indexes | `SECURITY DEFINER` Functions | `SECURITY INVOKER` Helpers | Triggers | RLS Policies |
|---|---:|---:|---:|---:|---:|---:|---:|
| `0001` | 8 | 0 | 0 | 0 | 0 | 0 | 0 |
| `0002` | 0 | 4 | 6 | 7 | 1 | 3 | 14 |
| `0003` | 0 | 9 | 12 | 2 | 0 | 3 | 34 |
| `0004` | 0 | 5 | 6 | 4 | 0 | 4 | 15 |
| `0005` | 0 | 5 | 5 | 7 | 0 | 5 | 4 |
| `0006` | 0 | 7 | 4 | 6 | 0 | 7 | 16 |
| `0007` | 0 | 0 | 0 | 0 | 0 | 0 | 16 (`storage.objects`) |
| **Total** | **8** | **30** | **33** | **26** | **1** | **22** | **99** (`83` `public` + `16` `storage`) |

- **30 Canonical Tables Match `N-27` 1:1:** Verified exact alphabetical match against the canonical 30 `public` table list (`EXACT_30_MATCH = True`).
- **RLS Enabled on All 30 `public` Tables:** Verified `ALTER TABLE public.<table> ENABLE ROW LEVEL SECURITY` on all 30 tables (`EXACT_30_MATCH = True`).
- **Payment Security Branches (`0005` `process_razorpay_capture_webhook` + `0006` `trg_payment_exception_audit`):**
  - `second_charge_manual_review` (Branch `A2`): Second distinct `gateway_payment_id` on an already-captured order preserves transaction evidence with `reconciliation_flag = 'second_charge'`, logs `admin_audit_logs`, creates `0` new `teacher_unlocks`, and performs zero auto-refunds (`C-01` pending).
  - `duplicate_match_charge_manual_review` (Branch `B1`): Second order captured on an already-unlocked match serializes via match `FOR UPDATE`, marks the duplicate active order `'failed'`, preserves transaction evidence (`reconciliation_flag = 'duplicate_match_charge'`), logs audit alert, and avoids `23505` evidence rollback.
  - `late_capture_manual_review` (Branch `B2`): Capture arriving on a `'failed'`/expired order keeps `'failed'`, preserves transaction evidence (`reconciliation_flag = 'late_capture'`), logs audit alert, and creates `0` unlocks.
  - Same-order/same-payment replay checks `amount_minor` & `currency` BEFORE returning `'already_captured'`; cross-order `gateway_payment_id` reuse raises `23514` causing full RPC rollback.

---

## 3. Migration Dependency Order (`0001` -> `0007`)

Verified strictly acyclic with zero forward references:
1. `0001` creates schema `extensions`, installs `pgcrypto` + `postgis`, and defines all 8 enums.
2. `0002` locks down `public` schema + default ACLs (`CURRENT_USER` & `FOR ROLE postgres`), creates identity/role/settings tables + `trg_touch_updated_at()`, helper functions, and `auth.users` signup trigger.
3. `0003` creates parent & teacher tables referencing `0002` (`profiles`), plus `trg_teacher_profiles_guard` and `list_approved_teachers(...)`.
4. `0004` creates `tuition_*` + `matches` + `match_status_history` referencing `0002`–`0003` (`parent_addresses`, `parent_profiles`, `teacher_profiles`), terminal lock + history triggers, and fail-closed `transition_match_status(...)`.
5. `0005` creates `payment_orders` BEFORE `teacher_unlocks` so 3-column and 4-column composite FKs resolve cleanly; attaches `trg_matches_verify_unlock` to `0004.matches` only after `teacher_unlocks` exists; defines `process_razorpay_capture_webhook(...)`, `is_contact_unlocked(uuid)`, and hardened `get_unlocked_parent_contact(uuid)`.
6. `0006` creates communication/platform tables referencing `0002`–`0004`; applies column-level `UPDATE` grants; attaches `trg_audit_sensitive_role_change` to `0002` (`user_roles`, `admin_permissions`) and `trg_payment_exception_audit` to `0005.payment_transactions` after `admin_audit_logs` exists.
7. `0007` creates 4 private Storage buckets (`public = false`) and 16 `storage.objects` policies referencing `0002` (`has_role`, `has_admin_permission`, `current_user_is_active`), `0003` (`teacher_documents`), and `0006` (`support_tickets`).

---

## 4. Security Verification (Static Audit)

- **`SECURITY DEFINER` Configuration (`26 / 26` Verified):** Every `SECURITY DEFINER` function in `0002`–`0006` uses `SET search_path = ''`, explicit `ALTER FUNCTION ... OWNER TO postgres;`, schema-qualified identifiers (`public.*`, `auth.*`, `pg_catalog.*`, `extensions.*`), and explicit `REVOKE ALL ON FUNCTION ... FROM PUBLIC, anon`.
- **Execution Separation:**
  - All `17` trigger functions (`16` `SECURITY DEFINER` trigger functions including `handle_new_user`, plus `1` `SECURITY INVOKER` helper `trg_touch_updated_at`, attached across `22` `CREATE TRIGGER` definitions) revoke `EXECUTE` from `PUBLIC`, `anon`, and `authenticated`.
  - `process_razorpay_capture_webhook(...)` grants `EXECUTE` strictly to `service_role` only.
  - Inside `SECURITY DEFINER` guard triggers (`trg_profiles_guard`, `trg_teacher_profiles_guard`, `trg_conversation_participants_guard`, `trg_notifications_guard`), bypass checks inspect session/PostgREST role GUC (`current_setting('role', true)`) rather than `current_user` (preventing privilege escalation because `current_user` inside `OWNER postgres` `SECURITY DEFINER` functions is always `'postgres'`).
- **Immutability & Business Fail-Closed Boundaries:**
  - `trg_teacher_unlocks_immutable`, `trg_match_status_history_immutable`, and `trg_admin_audit_logs_immutable` unconditionally raise `42501` even for `service_role` and `postgres`.
  - `C-01`–`C-08` remain fail-closed (`transition_match_status` participant block `42501`, `reviews.is_published DEFAULT false`, `get_unlocked_parent_contact` requiring `'approved'` teacher + minimal PII scope, no auto-refunds, no SMS/Razorpay secrets).

---

## 5. Test Results & Cross-Reference (`pgTAP` `01`–`04`)

| Suite / Check | Authored Assertions | Static Status | Executed | Passed | Failed | Blocked | Notes |
|---|---:|---|---:|---:|---:|---:|---|
| [01_rls_coverage_and_ownership.test.sql](file:///f:/Home%20Tutorly/supabase/tests/database/01_rls_coverage_and_ownership.test.sql) | 29 | Intact (`plan(29) = 29`) | **0** | **0** | 0 | 29 | Cross-checked against `0001`–`0007` |
| [02_auth_rpc_and_admin_escalation.test.sql](file:///f:/Home%20Tutorly/supabase/tests/database/02_auth_rpc_and_admin_escalation.test.sql) | 25 | Intact (`plan(25) = 25`) | **0** | **0** | 0 | 25 | `02.3`–`02.9`, audits & immutability aligned |
| [03_payments_webhooks_and_refunds.test.sql](file:///f:/Home%20Tutorly/supabase/tests/database/03_payments_webhooks_and_refunds.test.sql) | 23 | Intact (`plan(23) = 23`) | **0** | **0** | 0 | 23 | Refund cap `OLD.id`, retries, immutability aligned |
| [04_v163_payments_rpcs_and_hardening.test.sql](file:///f:/Home%20Tutorly/supabase/tests/database/04_v163_payments_rpcs_and_hardening.test.sql) | 59 | Intact (`plan(59) = 59`) | **0** | **0** | 0 | 59 | `N-03`–`N-32`, 30-table name array, V1.6.3 branches aligned |
| PowerShell Static SQL / Dependency / ACL Audit | — | **Executed & Passed (`0` real violations)** | Done | Done | 0 | — | Exact 30 tables/RLS, 8 enums, 26 `SECURITY DEFINER`, 17 trigger revokes verified |

*(Runtime execution of the `136` `pgTAP` SQL assertions was NOT executed in this phase — Docker Desktop is unavailable locally and remote `supabase db push` is strictly forbidden without approval.)*

---

## 6. Remaining Blockers

1. **Migrations Not Yet Executed:** Runtime SQL parsing, PostgreSQL execution, trigger execution, and `pgTAP` assertions (`136` tests) require either Docker Desktop locally (`supabase start` -> `enable_pgtap.sql` -> `supabase test db`) OR explicit approval to apply `0001`–`0007` to the Development project (`dibsufmhzoodhzmrkixu`).
2. **Edge Functions Not Yet Authored (`create-payment-order`, `razorpay-webhook`, `verify-payment`, `process-refund`):** Scheduled for Edge Function implementation phase with Deno tests (`INT-03`–`INT-07`).
3. **Pending Business Approvals (`C-01`–`C-08`):** Remain fail-closed by design.

**Waiting for your explicit review and approval before running or pushing any migrations to Development (`dibsufmhzoodhzmrkixu`).**
