# Home Tutorly — Executable Database Security Test Plan (V1.6)

> **Baseline:** Carries forward the **76 `pgTAP` assertions** authored in the V1.5.2 test files (`29 + 25 + 22`) as the verified test baseline (`C-08`).  
> **Execution Status:** **76 Baseline `pgTAP` Assertions Authored / 0 Executed / 0 Passed** — Pending business approvals, `0001`–`0007` migration authoring, Edge Function implementation, and local `supabase db reset` + `supabase test db`.  
> **Cross-References:** [DATABASE_SCHEMA_V1.6.md](file:///f:/Home%20Tutorly/docs/database/DATABASE_SCHEMA_V1.6.md) | [RLS_SECURITY_MATRIX_V1.6.md](file:///f:/Home%20Tutorly/docs/security/RLS_SECURITY_MATRIX_V1.6.md) | [RAZORPAY_PAYMENT_FLOW_V1.6.md](file:///f:/Home%20Tutorly/docs/payments/RAZORPAY_PAYMENT_FLOW_V1.6.md)

---

## 1. Baseline `pgTAP` Assertion Mapping (All 76 Existing Assertions — `Unverified`)

### 1.1 Suite 01 — [01_rls_coverage_and_ownership.test.sql](file:///f:/Home%20Tutorly/supabase/tests/database/01_rls_coverage_and_ownership.test.sql) (`plan(29)`)

**Shared Fixtures:** `auth.users` & `public.profiles` (`Parent A` `1111...`, `Parent B` `2222...`, `Teacher A` `3333...`, `Teacher B` `4444...`, `Limited Admin` `6666...`, `Verification Admin` `7777...` with `'teachers.verify'`); `parent_addresses` (`a111...` for Parent A, `a222...` for Parent B); `tuition_requirements` (`aaaa1111...`); `matches` (`bbbb1111...`); `conversations` (`cccc1111...`); `messages` (`dddd1111...`); `notifications` (`eeee1111...`); bucket `'teacher-documents'` + `storage.objects` `'3333.../approved_doc.pdf'` linked to `teacher_documents` (`77772222...`, `status='approved'`).

| # | Schema / Table Requirement | RLS Policy | RPC / Trigger | Expected Result | SQLSTATE | Required Fixture Data |
|---|---|---|---|---|---|---|
| 01.1 | Exactly 30 intended `public` tables (`relkind IN ('r','p')`, non-partition, non-extension) | — | — | `is(..., 30)` | — | `0001`–`0006` DDL |
| 01.2 | Zero intended `public` tables have `relrowsecurity = false` | All 30 tables `ENABLE ROW LEVEL SECURITY` | — | `is(..., 0)` | — | `0001`–`0006` DDL |
| 01.3 | `tuition_requirements` composite `FK (address_id, parent_id)` | — | — | `throws_ok` | `23503` | Parent A (`1111...`), Parent B address (`a222...`) |
| 01.4 | `matches` composite `FK (requirement_id, parent_id)` | — | — | `throws_ok` | `23503` | Req `aaaa1111...` (Parent A), Parent B (`2222...`), Teacher B (`4444...`) |
| 01.5 | `matches` `CHECK (parent_id <> teacher_id)` | — | — | `throws_ok` | `23514` | Req `aaaa1111...`, Parent A (`1111...`) |
| 01.6 | `system_settings` positive INR pricing | — | `trg_system_settings_validate_pricing` | `throws_ok` | `23514` | `key='contact_unlock_pricing'`, `amount_minor=0` |
| 01.7 | `parent_addresses` owner isolation | `parent_addresses` `SELECT` (`parent_id = auth.uid()`) | — | `is_empty` | — | Parent B JWT, Parent A address `a111...` |
| 01.8 | `tuition_requirements` owner update isolation | `tuition_requirements` `UPDATE` (`parent_id = auth.uid()`) | — | `is_empty` | — | Parent B JWT, Parent A req `aaaa1111...` |
| 01.9 | `messages` participant-only read | `messages` `SELECT` | `is_conversation_participant(uuid)` | `is_empty` | — | Teacher B JWT, `dddd1111...` in `cccc1111...` |
| 01.10 | `messages` participant-only insert | `messages` `INSERT` | `is_conversation_participant`, `current_user_is_active` | `throws_ok` | `42501` | Teacher B JWT, `cccc1111...` |
| 01.11 | `conversation_participants.last_read_at` writable by participant | `conversation_participants` `UPDATE` | `trg_conversation_participants_guard` | `lives_ok` | — | Parent A JWT, row `(cccc1111..., 1111...)` |
| 01.12 | `conversation_participants.user_id` protected | `GRANT UPDATE (last_read_at)` | `trg_conversation_participants_guard` | `throws_ok` | `42501` | Parent A JWT, row `(cccc1111..., 1111...)` |
| 01.13 | `notifications.read_at` writable by owner | `notifications` `UPDATE` | `trg_notifications_guard` | `lives_ok` | — | Parent A JWT, row `eeee1111...` |
| 01.14 | `notifications.title` protected | `GRANT UPDATE (read_at)` | `trg_notifications_guard` | `throws_ok` | `42501` | Parent A JWT, row `eeee1111...` |
| 01.15 | `storage.objects` valid teacher upload | `teacher-documents` `INSERT` | `has_role('teacher')` | `lives_ok` | — | Teacher A JWT, bucket `teacher-documents` |
| 01.16 | `storage.objects` cross-teacher upload block | `teacher-documents` `INSERT` | — | `throws_ok` | `42501` | Teacher B JWT, Teacher A folder `3333.../id.pdf` |
| 01.17 | `storage.objects` cross-teacher delete block | `teacher-documents` `DELETE` | — | `is_empty` | — | Teacher B JWT, Teacher A object `3333.../own_id.pdf` |
| 01.18 | Approved `teacher_documents` file delete lock | `teacher-documents` `DELETE` (`NOT EXISTS approved`) | — | `is_empty` | — | Teacher A JWT, approved doc `77772222...` |
| 01.19 | Approved `teacher_documents` file overwrite lock | `teacher-documents` `UPDATE` (`NOT EXISTS approved`) | — | `is_empty` | — | Teacher A JWT, `3333.../approved_doc.pdf` |
| 01.20 | Approved `teacher_documents` path rename lock | `teacher-documents` `UPDATE` (`USING`/`WITH CHECK`) | — | `is_empty` | — | Teacher A JWT, `3333.../approved_doc.pdf` |
| 01.21 | `teacher_documents.storage_path` immutable to owner | `teacher_documents` `UPDATE` (`teachers.verify`) | `has_admin_permission` | `is_empty` | — | Teacher A JWT, row `77772222...` |
| 01.22 | Non-owner teacher private `storage.objects` read block | `teacher-documents` `SELECT` | — | `is_empty` | — | Teacher B JWT, `3333.../approved_doc.pdf` |
| 01.23 | Non-owner teacher private `teacher_documents` read block | `teacher_documents` `SELECT` | — | `is_empty` | — | Teacher B JWT, row `77772222...` |
| 01.24 | Limited admin without `teachers.verify` storage read block | `teacher-documents` `SELECT` | `has_admin_permission('teachers.verify')` | `is_empty` | — | Limited Admin JWT (`6666...`) |
| 01.25 | Authorized verification admin storage read | `teacher-documents` `SELECT` | `has_admin_permission('teachers.verify')` | `is(..., 1)` | — | Verification Admin JWT (`7777...`) |
| 01.26 | Authorized verification admin `teacher_documents` read | `teacher_documents` `SELECT` | `has_admin_permission('teachers.verify')` | `is(..., 1)` | — | Verification Admin JWT (`7777...`) |
| 01.27 | Schema `public` `CREATE` revoked from `anon`/`authenticated` | — | — | `is(..., true)` | — | `0002` schema revokes |
| 01.28 | All `public` `SECURITY DEFINER` fns owned by `postgres` & `search_path=''` | — | All `SECURITY DEFINER` fns | `is(..., 0)` | — | `pg_proc` catalog |
| 01.29 | `anon` lacks `EXECUTE` on `SECURITY DEFINER`; `authenticated` lacks webhook RPC | — | All `SECURITY DEFINER` fns | `is(..., 0)` | — | `pg_proc` + ACLs |

### 1.2 Suite 02 — [02_auth_rpc_and_admin_escalation.test.sql](file:///f:/Home%20Tutorly/supabase/tests/database/02_auth_rpc_and_admin_escalation.test.sql) (`plan(25)`)

**Shared Fixtures:** `Parent A` (`1111...`, phone `+919800000001`), `Teacher A` (`3333...`, `verification_status='pending'`), `Teacher B` (`4444...`), `Suspended User` (`5555...`, `profiles.status='suspended'`, unlocked `bbbb2222...`), `Limited Admin` (`6666...`, `role='admin'`), `Super Admin` (`8888...`, `role='super_admin'`), `teacher_documents` (`77771111...`, `'pending'`), `payment_orders` (`cccc1111...`, `cccc2222...` `'captured'`).

| # | Schema / Table Requirement | RLS Policy | RPC / Trigger | Expected Result | SQLSTATE | Required Fixture Data |
|---|---|---|---|---|---|---|
| 02.1 | `anon` denied contact RPC | — | `get_unlocked_parent_contact` | `throws_ok` | `42501` | `anon` role, match `bbbb1111...` |
| 02.2 | Locked match contact denied to Teacher A | — | `get_unlocked_parent_contact` | `throws_ok` | `42501` | Teacher A JWT, no `teacher_unlocks` for `bbbb1111...` |
| 02.3 | Unlocked match contact returned to Teacher A | — | `get_unlocked_parent_contact` | `is(..., 1)` | — | `teacher_unlocks` inserted for `(bbbb1111..., 3333..., cccc2222...)` |
| 02.4 | Unlocked match contact denied to non-owner Teacher B | — | `get_unlocked_parent_contact` | `throws_ok` | `42501` | Teacher B JWT, match `bbbb1111...` |
| 02.5 | Suspended user denied even own unlocked contact | — | `get_unlocked_parent_contact` + `current_user_is_active` | `throws_ok` | `42501` | Suspended JWT (`5555...`), unlocked `bbbb2222...` |
| 02.6 | User cannot self-activate `profiles.status` | `profiles` `UPDATE` | `trg_profiles_guard` | `throws_ok` | `42501` | Suspended JWT (`5555...`) |
| 02.7 | User cannot self-insert `admin` role | `user_roles` `INSERT` (`super_admin`) | `has_role('super_admin')` | `throws_ok` | `42501` | Teacher A JWT |
| 02.8 | User cannot escalate `user_roles` via `UPDATE` | `user_roles` `UPDATE` (`super_admin`) | `has_role('super_admin')` | `is_empty` | — | Teacher A JWT, existing `'teacher'` row |
| 02.9 | Teacher cannot self-approve `verification_status` | `teacher_profiles` `UPDATE` | `trg_teacher_profiles_guard` | `throws_ok` | `42501` | Teacher A JWT |
| 02.10 | Limited admin cannot insert `super_admin` role | `user_roles` `INSERT` (`super_admin`) | `has_role('super_admin')` | `throws_ok` | `42501` | Limited Admin JWT (`6666...`) |
| 02.11 | Limited admin cannot escalate own `user_roles` via `UPDATE` | `user_roles` `UPDATE` (`super_admin`) | `has_role('super_admin')` | `is_empty` | — | Limited Admin JWT (`6666...`) |
| 02.12 | Limited admin cannot self-grant `'teachers.verify'` | `admin_permissions` `INSERT` | `has_role('super_admin')` | `throws_ok` | `42501` | Limited Admin JWT (`6666...`) |
| 02.13 | Limited admin without `teachers.verify` cannot approve doc | `teacher_documents` `UPDATE` | `has_admin_permission('teachers.verify')` | `is_empty` | — | Limited Admin JWT, doc `77771111...` |
| 02.14 | Denied doc remains `'pending'` | `teacher_documents` | — | `is(..., 'pending')` | — | Superuser check on `77771111...` |
| 02.15 | Permission grant creates audit log | `admin_permissions` `INSERT` | `trg_audit_sensitive_role_change` | `is(..., 1)` | — | Super Admin JWT (`8888...`), grants `'support.manage'` |
| 02.16 | Permission revocation creates audit log | `admin_permissions` `DELETE` | `trg_audit_sensitive_role_change` | `is(..., 2)` | — | Super Admin JWT, deletes `'support.manage'` |
| 02.17 | Role assignment creates audit log | `user_roles` `INSERT` | `trg_audit_sensitive_role_change` | `is(..., 1)` | — | Super Admin JWT, assigns `'admin'` to `4444...` |
| 02.18 | Role revocation (`revoked_at`) creates audit log | `user_roles` `UPDATE` | `trg_audit_sensitive_role_change` | `is(..., 2)` | — | Super Admin JWT, sets `revoked_at = now()` |
| 02.19 | Limited admin cannot `INSERT` into `admin_audit_logs` | `admin_audit_logs` `INSERT` | — | `throws_ok` | `42501` | Limited Admin JWT (`6666...`) |
| 02.20 | Limited admin cannot `UPDATE` `admin_audit_logs` | `admin_audit_logs` `UPDATE` | `trg_admin_audit_logs_immutable` | `throws_ok` | `42501` | Limited Admin JWT (`6666...`) |
| 02.21 | Limited admin cannot `DELETE` `admin_audit_logs` | `admin_audit_logs` `DELETE` | `trg_admin_audit_logs_immutable` | `throws_ok` | `42501` | Limited Admin JWT (`6666...`) |
| 02.22 | Super admin cannot `UPDATE` `admin_audit_logs` | `admin_audit_logs` `UPDATE` | `trg_admin_audit_logs_immutable` | `throws_ok` | `42501` | Super Admin JWT (`8888...`) |
| 02.23 | Super admin cannot `DELETE` `admin_audit_logs` | `admin_audit_logs` `DELETE` | `trg_admin_audit_logs_immutable` | `throws_ok` | `42501` | Super Admin JWT (`8888...`) |
| 02.24 | `service_role` cannot `UPDATE` `admin_audit_logs` | — | `trg_admin_audit_logs_immutable` | `throws_ok` | `42501` | `SET LOCAL ROLE service_role` |
| 02.25 | `service_role` cannot `DELETE` `admin_audit_logs` | — | `trg_admin_audit_logs_immutable` | `throws_ok` | `42501` | `SET LOCAL ROLE service_role` |

### 1.3 Suite 03 — [03_payments_webhooks_and_refunds.test.sql](file:///f:/Home%20Tutorly/supabase/tests/database/03_payments_webhooks_and_refunds.test.sql) (`plan(22)`)

**Shared Fixtures:** `Parent A` (`1111...`), `Teacher A` (`3333...`), `Super Admin` (`6666...`), 5 requirements/matches (`bbbb1111...`, `bbbb3333...`, `bbbb4444...`, `bbbb5555...`, `bbbb6666...`), 5 `payment_orders` (`dddd1111...` `'created'`, `dddd2222...` `'captured'`, `dddd3333...` `'created'`, `dddd4444...` `'failed'`, `dddd6666...` `'created'` expired `-5m`), `payment_transactions` (`eeee2222...` `'captured'` `19900`, `eeee4444...` `'failed'`), `refunds` (`99991111...` `'succeeded'` `5000`).

| # | Schema / Table Requirement | RLS Policy | RPC / Trigger | Expected Result | SQLSTATE | Required Fixture Data |
|---|---|---|---|---|---|---|
| 03.1 | `uq_payment_orders_idempotency` | — | — | `throws_ok` | `23505` | `dddd1111...` (`client_key_1`) |
| 03.2 | `uq_payment_orders_active_match` | — | — | `throws_ok` | `23505` | `dddd1111...` (`status='created'`), `client_key_different` |
| 03.3 | Unpaid `payment_orders` blocked from `teacher_unlocks` | — | `trg_teacher_unlocks_verify_captured` | `throws_ok` | `23514` | `dddd1111...` (`status='created'`) |
| 03.4 | `anon` denied webhook RPC | — | `process_razorpay_capture_webhook` | `throws_ok` | `42501` | `anon` role |
| 03.5 | `authenticated` denied webhook RPC | — | `process_razorpay_capture_webhook` | `throws_ok` | `42501` | Teacher A JWT |
| 03.6 | Mismatched `amount_minor` rejected | — | `process_razorpay_capture_webhook` | `throws_ok` | `23514` | `service_role`, `100` vs `19900` |
| 03.7 | Non-INR `currency` rejected | — | `process_razorpay_capture_webhook` | `throws_ok` | `23514` | `service_role`, `'USD'` |
| 03.8 | Atomic capture + transaction + unlock + match transition | — | `process_razorpay_capture_webhook` | `is(..., 'processed')` | — | `service_role`, `order_rzp_1`, `19900`, `'INR'` |
| 03.9 | Duplicate `(gateway, event_id)` ignored | — | `process_razorpay_capture_webhook` | `is(..., 'duplicate_ignored')` | — | Replay `evt_valid_1` |
| 03.10 | Out-of-order `order.paid` on captured order | — | `process_razorpay_capture_webhook` | `is(..., 'already_captured')` | — | `evt_order_paid_late`, `order_rzp_1` |
| 03.11 | Single transaction & unlock count verified | — | — | `is(..., 2)` | — | `dddd1111...` + `bbbb1111...` |
| 03.12 | Failed/interrupted webhook (`processed_at IS NULL`) recovery | — | `process_razorpay_capture_webhook` | `is(..., 'processed')` | — | Seeded `evt_interrupted_1` (`status='failed'`), `order_rzp_3` |
| 03.13 | `teacher_unlocks` `DELETE` blocked | `teacher_unlocks` `DELETE` | `trg_teacher_unlocks_immutable` | `throws_ok` | `42501` | `service_role`, `bbbb1111...` |
| 03.14 | Refund on non-captured tx rejected | — | `trg_refunds_validate_total` | `throws_ok` | `23514` | `eeee4444...` (`status='failed'`) |
| 03.15 | Over-capture refund `INSERT` rejected | — | `trg_refunds_validate_total` | `throws_ok` | `23514` | `eeee2222...` (`19900`), existing `5000`, insert `15000` |
| 03.16 | Refund `UPDATE` excludes `OLD.id` at exact cap (`14900`) | — | `trg_refunds_validate_total` | `lives_ok` | — | `99992222...` (`10000 -> 14900`), existing `5000` |
| 03.17 | Refund `UPDATE` over cap (`14901`) rejected | — | `trg_refunds_validate_total` | `throws_ok` | `23514` | `99992222...` (`14901`) |
| 03.18 | `refunds.transaction_id` immutable on `UPDATE` | — | `trg_refunds_validate_total` | `throws_ok` | `23514` | `99991111...` -> `pay_rzp_1` tx id |
| 03.19 | Reuse old `client_idempotency_key` after `'failed'` rejected | — | — | `throws_ok` | `23505` | `bbbb5555...`, `'client_key_4'` |
| 03.20 | New checkout intent with fresh key succeeds after `'failed'` | — | — | `lives_ok` | — | `bbbb5555...`, `'client_key_4_retry'` |
| 03.21 | Expired `'created'` order blocks duplicate until turned over | — | — | `throws_ok` | `23505` | `bbbb6666...`, `dddd6666...` (`created`, `-5m`) |
| 03.22 | Transitioning expired order to `'failed'` allows retry | — | — | `lives_ok` | — | Update `dddd6666...` to `'failed'`, insert `'client_key_after_expiry'` |

---

## 2. Missing Tests Identified & V1.6 Test Specifications Required (`Unverified`)

In addition to the 76 baseline assertions above, the following gaps were identified for implementation alongside `0001`–`0007` and Edge Functions:

1. **V1.6 Newly Specified RPC & Trigger `pgTAP` Tests (To Add in `04_rpc_and_match_state_machine.test.sql`):**
   - `list_approved_teachers(...)`: rejects `anon` (`42501`), rejects suspended user (`42501`), rejects `p_limit > 50` (`22023`), excludes `pending`/`rejected` teachers and inactive profiles, returns zero PII columns (`email`, `phone`, `rejection_reason`).
   - `is_contact_unlocked(p_match_id)`: returns `false` for `anon`/suspended/non-participant/locked match; returns `true` for unlocked match participant.
   - `transition_match_status(...)` & `trg_matches_validate_transition`: blocks setting `'contact_unlocked'` directly (`42501`), blocks transitions out of `'rejected'`/`'cancelled'`/`'completed'` (`23514`), verifies `match_status_history` appends rows on `INSERT` and `UPDATE OF status`, and verifies `trg_match_status_history_immutable` blocks `UPDATE`/`DELETE` (`42501`).
   - `profiles.active_user_role` guard: rejects setting `active_user_role = 'admin'` (`23514`) and rejects setting `'teacher'` when user lacks `'teacher'` in `user_roles` (`42501`).
2. **Razorpay HMAC Verification (Deno Edge Function `razorpay-webhook`):**
   - Valid `HMAC-SHA256(rawBytes, RAZORPAY_WEBHOOK_SECRET)` -> HTTP `200`, 1 row in `payment_webhooks`.
   - Tampered raw body / altered whitespace / missing or malformed `X-Razorpay-Signature` -> HTTP `401` and `0` rows written to `payment_webhooks` or `payment_orders`.
3. **Storage HTTP Authorization (`0007` + Supabase Storage API):**
   - Upload `> 2 MiB` to `profile-avatars` or `> 5 MiB` to `teacher-documents` -> HTTP `413` / rejected.
   - Disallowed MIME type (e.g., `application/javascript` or `.exe`) -> HTTP `415` / rejected.
   - `createSignedUrl` via `authenticated` succeeds for owner & `teachers.verify` admin; fails (`403`) for non-owner teacher; cross-user `profile-avatars` signed URL minted only via `service_role` Edge Function for active users.
4. **Multi-Session Concurrency Tests (Parallel `psql` / Deno Workers):**
   - **Refund Concurrency:** Two parallel sessions `INSERT` `12000` + `12000` against `19900` captured transaction -> `FOR UPDATE` serializes them so exactly `1` commits and `1` fails (`23514`).
   - **Duplicate Webhook Concurrency:** Two parallel `service_role` calls with identical `(gateway, event_id)` -> `payment_webhooks` `FOR UPDATE` serializes them so `1` returns `'processed'` and `1` returns `'duplicate_ignored'`.
   - **Payment-Order Concurrency:** Two parallel `POST /create-payment-order` calls for same `(match_id, purpose)` with distinct `client_idempotency_key`s -> `uq_payment_orders_active_match` allows `1` insert, catches `23505` on the second, and both return the same existing `{ order_id, gateway_order_id }`.
5. **Expanded Role Escalation & Cross-User Data Isolation (`pgTAP`):**
   - Non-admin `DELETE` on `user_roles` / `admin_permissions` (`is_empty`), non-`payments.read` admin `SELECT` on `payment_orders` / `payment_transactions` (`is_empty`), non-`support.manage` admin `UPDATE` on `support_tickets` (`is_empty`), and cross-user isolation on `parent_preferences`, `teacher_profiles` (`unsubmitted`), `tuition_subjects`, and `reviews` (unpublished).
