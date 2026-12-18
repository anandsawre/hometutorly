# Home Tutorly — Executable Database Security Test Plan & Traceability Matrix (V1.6.3 Specification Freeze)

> **Honest Execution Accounting (V1.6.3):**  
> - **`pgTAP` SQL Assertions (`supabase/tests/database/*.sql`):** **136 assertions authored in SQL** (`01`: `29`, `02`: `25`, `03`: `23`, `04`: `59`) — `Authored = 136`, `Static-reviewed = 136`, **`Executed = 0`**, **`Passed = 0`**, `Failed = 0`, `Blocked = 136` (blocked on `0001`–`0007` migration authoring & missing local Docker/PG 17 runtime).  
> - **Integration & Concurrency Specs (`INT-01`–`INT-09`):** **9 specifications** — `Authored (Spec Only) = 9`, `Static-reviewed = 9`, **`Executed = 0`**, **`Passed = 0`**, `Failed = 0`, `Blocked = 9` (blocked on local Supabase stack, Docker, Deno, and `0001`–`0007`).  
> - **Dart / Flutter Automated Tests (`melos run test`):** Executed locally in V1.6.3 — see exact post-final-edit results in [V1.6.3_FINAL_REVIEW_REPORT.md](file:///f:/Home%20Tutorly/docs/audit/V1.6.3_FINAL_REVIEW_REPORT.md) §D!  
> **Cross-References:** [DATABASE_SCHEMA_V1.6.3.md](file:///f:/Home%20Tutorly/docs/database/DATABASE_SCHEMA_V1.6.3.md) | [RLS_SECURITY_MATRIX_V1.6.3.md](file:///f:/Home%20Tutorly/docs/security/RLS_SECURITY_MATRIX_V1.6.3.md) | [RAZORPAY_PAYMENT_FLOW_V1.6.3.md](file:///f:/Home%20Tutorly/docs/payments/RAZORPAY_PAYMENT_FLOW_V1.6.3.md) | [FLUTTER_DATABASE_ALIGNMENT_V1.6.3.md](file:///f:/Home%20Tutorly/docs/audit/FLUTTER_DATABASE_ALIGNMENT_V1.6.3.md)

---

## 1. Test Category Execution Ledger

| Suite / Category | Planned | Authored | Static-Reviewed | Executed | Passed | Failed | Blocked | Exact Blocker |
|---|---:|---:|---:|---:|---:|---:|---:|---|
| SQL Suite 01 (`01_rls_coverage_and_ownership.test.sql`) | 29 | 29 (SQL) | 29 | **0** | **0** | 0 | 29 | `0001`–`0007` + Docker / PG 17 `supabase start` |
| SQL Suite 02 (`02_auth_rpc_and_admin_escalation.test.sql`) | 25 | 25 (SQL) | 25 | **0** | **0** | 0 | 25 | `0001`–`0006` + `supabase start` |
| SQL Suite 03 (`03_payments_webhooks_and_refunds.test.sql`) | 23 | 23 (SQL) | 23 | **0** | **0** | 0 | 23 | `0001`–`0005` + `supabase start` |
| SQL Suite 04 (`04_v163_payments_rpcs_and_hardening.test.sql`) | 59 | 59 (SQL) | 59 | **0** | **0** | 0 | 59 | `0001`–`0007` + `supabase start` |
| Integration & Concurrency (`INT-01`–`INT-09`) | 9 | 9 (Spec) | 9 | **0** | **0** | 0 | 9 | Docker + Deno + `0001`–`0007` |
| **Total Database / Edge Function / Storage Scope** | **145** | **145** | **145** | **0** | **0** | **0** | **145** | **Zero DB/Edge runtime execution locally** |

*(Note: `03` moved from `plan(22)` -> `plan(23)` because weak combined assertion `03.11` was permanently split into `03.11a (N-01)` and `03.11b (N-02)`. Suite `02` updated `02.3`–`02.4` to use an `'approved'` Teacher C (`9999...`) so `02.3` obeys V1.6.3's strict `verification_status = 'approved'` RPC requirement while keeping Teacher A (`3333...`) `'pending'` for `02.9` self-approval denial.)*

---

## 2. Historical & Updated `pgTAP` Suites (`01`–`03`: 77 SQL Assertions)

- **Suite 01 (`01.1`–`01.29`, 29 SQL assertions):** Preserves all 29 V1.5.2 assertions covering 30 `public` table RLS checks, composite FKs on `tuition_requirements` & `matches`, self-match block, pricing trigger validation, Parent/Teacher/Messaging isolation, column-level `UPDATE` guards, approved document lock on `storage.objects` & `teacher_documents`, limited-admin storage denial, schema `CREATE` denial (`public`), `postgres`/`search_path=''` catalog checks, and `anon`/client `EXECUTE` denials.
- **Suite 02 (`02.1`–`02.25`, 25 SQL assertions):** Preserves all 25 V1.5.2 assertions (`anon` & un-unlocked RPC `42501`, **approved Teacher C `02.3` unlocked read**, outsider Teacher B `42501`, suspended denial, `profiles.status` guard, `user_roles`/`teacher_profiles` escalation blocks, limited admin -> `super_admin` / permission / doc blocks, Super Admin grant/revoke audit checks, and 7 `admin_audit_logs` immutability checks).
- **Suite 03 (`03.1`–`03.22` with `03.11` split into `11a (N-01)` + `11b (N-02)`, 23 SQL assertions):** Covers client idempotency uniqueness, active-match deduplication, unpaid unlock rejection, webhook RPC `anon`/`authenticated` `42501`, amount & currency rejections, atomic capture `'processed'`, duplicate `event_id` `'duplicate_ignored'`, out-of-order `order.paid` `'already_captured'`, **independent transaction count `1` (`11a / N-01`) + independent unlock count `1` (`11b / N-02`)**, failed webhook replay `'processed'`, unlock `DELETE` `42501`, non-captured refund `23514`, refund cap `INSERT`/`UPDATE` `OLD.id` exclusion, `transaction_id` immutability, failed-order & expired-order retry flows.

---

## 3. Suite 04 (`04_v163_payments_rpcs_and_hardening.test.sql`: 59 SQL Assertions)

All `N-03`–`N-22` V1.6.2 specs plus new **V1.6.3 hardening tests (`N-23`–`N-32`)** are now authored directly in `04_v163_payments_rpcs_and_hardening.test.sql` (`SELECT plan(59)` verified via script):

| Assertion Range | SQL IDs | Targets Verified | Expected Result / SQLSTATE |
|---|---|---|---|
| `1`–`3` | `N-03a`, `N-03b`, `N-03c` | Post-capture state of `payment_orders` (`'captured'`), `matches` (`'contact_unlocked'`), `match_status_history` (`1` row) | `is(..., 'captured')`, `is(..., 'contact_unlocked')`, `is(..., 1)` |
| `4` | `N-04` | Replayed failed webhook updates `status = 'processed'` & `processed_at IS NOT NULL` | `is(..., true)` |
| `5` | `N-05` | Super admin permission grant populates exact `actor_id`, `target_table`, `metadata->>'permission_key'` | `is(..., 1)` |
| `6`–`7` | `N-06a`, `N-06b` | `anon` & `authenticated` lack `CREATE` across `public`, `auth`, `storage`, `extensions` | `is(..., true)` |
| `8` | `N-07` | `authenticated` holds zero `EXECUTE` grants on `trg_*` and `handle_new_user` | `is(..., 0)` |
| `9`–`14` | `N-08`, `N-09a/b`, `N-10a/b/c` | Parent denied `teacher-documents` upload (`42501`); Teacher updates/deletes pending doc (`lives_ok`); cross-user `profile-avatars` & `qualification-certificates` `is_empty`; resolved `support-attachments` delete `is_empty` | `42501` / `lives_ok` / `is_empty` |
| `15`–`16` | `N-11`, `N-12` | Limited admin denied `DELETE user_roles` and `UPDATE admin_permissions` | `is_empty` |
| `17`–`19` | `N-13a/b/c` | Cross-order `gateway_payment_id` reuse throws `23514`; rejected order remains `'created'` with `0` unlocks | `23514` / `'created'` / `0` |
| `20`–`25` | `N-14a`–`N-14f` | Late capture returns `'late_capture_manual_review'`, preserves `'failed'` order & `'parent_interested'` match, `0` unlocks, `reconciliation_flag = 'late_capture'`, triggers `admin_audit_logs` alert | `'late_capture_manual_review'` / `'failed'` / `0` / `'late_capture'` / `1` |
| `26`–`27` | `N-15`, `N-16` | `UPDATE teacher_unlocks` (`42501`); concurrent active refund `uq_refunds_active_tx` (`23505`) | `42501` / `23505` |
| `28`–`29` | `N-17a`, `N-17b` | Unknown `gateway_order_id` (`23514`); unsupported `event_type = 'payment.failed'` (`23514`) | `23514` |
| `30`–`31` | `N-18a`, `N-18b` | `authenticated` denied `UPDATE payment_orders` (`42501`) and `DELETE refunds` (`42501`) | `42501` |
| `32`–`34` | `N-19a/b/c` | `is_contact_unlocked`: `anon` (`42501`), non-participant (`false`), unlocked teacher (`true`) | `42501` / `false` / `true` |
| `35`–`37` | `N-20a/b/c` | `list_approved_teachers`: `anon` (`42501`), `p_limit = 51` (`22023`), excludes `'pending'` & `'suspended'` | `42501` / `22023` / `0` |
| `38`–`40` | `N-21a/b/c` | `transition_match_status` denies client `'contact_unlocked'` (`42501`) and unapproved `C-02` (`42501`); direct `matches` unlock without `teacher_unlocks` throws `23514` | `42501` / `23514` |
| `41`–`43` | `N-22a/b/c` | `match_status_history` `DELETE` (`42501`); `active_user_role = 'admin'` (`23514`); unheld `'teacher'` role (`42501`) | `42501` / `23514` |
| **`44`** | **`N-23` *(V1.6.3 A1)*** | Same order + **SAME** `gateway_payment_id` on captured order returns `'already_captured'` | `is(..., 'already_captured')` |
| **`45`–`48`** | **`N-24a`–`N-24d` *(V1.6.3 A1)*** | Same order + **SECOND DISTINCT** `gateway_payment_id` returns `'second_charge_manual_review'`, sets `reconciliation_flag = 'second_charge'`, logs `admin_audit_logs`, creates `0` new unlocks | `'second_charge_manual_review'` / `'second_charge'` / `1` / `1` |
| **`49`–`51`** | **`N-25a`–`N-25c` *(V1.6.3 A3)*** | Second order captured on already-unlocked match returns `'duplicate_match_charge_manual_review'`, sets order `'failed'`, logs `reconciliation_flag = 'duplicate_match_charge'` | `'duplicate_match_charge_manual_review'` / `'failed'` / `'duplicate_match_charge'` |
| **`52`** | **`N-26` *(V1.6.3 E)*** | Pending-verification teacher WITH `teacher_unlocks` row still denied `get_unlocked_parent_contact` | `throws_ok('42501')` |
| **`53`** | **`N-27` *(V1.6.3 B)*** | Exact canonical 30 intended `public` table name array matches catalog 1:1 | `is(..., ARRAY[30])` |
| `54`–`57` | `N-28`, `N-29a/b`, `N-30` *(V1.6.3 C)* | Limited admin denied `SELECT` on `payment_orders` (`N-28`), `support_tickets` (`N-29a`), `parent_addresses` (`N-30`); `support.manage` admin allowed `support_tickets` (`N-29b`) | `is_empty` / `is(..., 1)` |
| **`58`–`59`** | **`N-31`, `N-32` *(V1.6.3 A2/A5)*** | Tampered amount on same-order replay throws `23514` (`N-31`); duplicate `gateway_refund_id` throws `23505` (`N-32`) | `23514` / `23505` |

---

## 4. Integration & Concurrency Test Specifications (`INT-01`–`INT-09`)

*(Status: `Authored (Spec Only) = 9`, `Static-reviewed = 9`, `Executed = 0`, `Passed = 0`, `Failed = 0`, `Blocked = 9`.)*

| ID | Area | Expected Behavior & Assertion | Blocker |
|---|---|---|---|
| `INT-01` | Storage Upload/Download Auth | Real Storage HTTP API: owner `POST`/`GET` `200`; outsider `403`; oversized `413`; disallowed MIME `415`. | Docker + `supabase start` + `0007` |
| `INT-02` | Signed URL Access & Expiry | `createSignedUrl` respects `SELECT` RLS; expired signed token returns `400`/`403`; avatar cross-user signed URL via `service_role` only. | Docker + `0007` + Edge Fn |
| `INT-03` | Razorpay HMAC Signature | `POST /razorpay-webhook`: raw-byte HMAC pass `200`; body mutation or wrong hex `401` with `0` DB writes; transient RPC error persists `payment_webhooks` `'failed'` (`500`). | Deno + `razorpay-webhook` |
| `INT-04` | Duplicate Webhook Concurrency | Parallel `POST /razorpay-webhook` with identical `(gateway, event_id)`: `1` `'processed'`, `1` `'duplicate_ignored'`; `1` tx + `1` unlock. | Docker + `0005` + Edge Fn |
| `INT-05` | Multi-Session Order Race | Two parallel `POST /create-payment-order` calls for same `(match_id, purpose)` with distinct keys -> `1` inserts, `1` catches `23505`, both return winning order. | Docker + `0005` + Edge Fn |
| `INT-06` | Concurrent Refunds (`FOR UPDATE`) | Two parallel `psql` sessions insert `12000` + `12000` on `19900` tx -> `1` commits, `1` throws `23514`. | Docker + `0005` |
| `INT-07` | Concurrent Capture & Second Charge | (a) Parallel `payment.captured` + `order.paid` with same `pay_1` -> `'processed'` + `'already_captured'`; (b) Second distinct `pay_2` on captured order -> `'second_charge_manual_review'` + `0` extra unlocks. | Docker + `0005` |
| `INT-08` | Supabase Auth Profile Trigger | Real GoTrue Email+Password and Phone OTP signups invoke `handle_new_user()` seeding `profiles` (`status='active'`), stripping `admin`/`super_admin` metadata. | Docker + GoTrue + `0002` |
| `INT-09` | PG 17 Catalog Parity | Inspect `major_version() = 17`, `storage.objects` (`owner` vs `owner_id`), `storage.foldername(text)`, and `postgis` in `extensions` before running `0007`. | Docker + `supabase start` |
