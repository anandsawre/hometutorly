# Home Tutorly — Authoritative RLS Security Matrix (V1.6.3 Specification Freeze)

> **Status:** V1.6.3 Final Pre-Migration Security Matrix — **0 SQL Assertions Executed** (Docker/PG17 runtime unavailable locally; Dart analyzer & tests executed — see [V1.6.3_FINAL_REVIEW_REPORT.md](file:///f:/Home%20Tutorly/docs/audit/V1.6.3_FINAL_REVIEW_REPORT.md))  
> **Authoritative Scope:** **30 `public` tables** + `storage.objects` (4 private buckets) + **26 `SECURITY DEFINER` functions/triggers**  
> **Cross-References:** [DATABASE_SCHEMA_V1.6.3.md](file:///f:/Home%20Tutorly/docs/database/DATABASE_SCHEMA_V1.6.3.md) | [RAZORPAY_PAYMENT_FLOW_V1.6.3.md](file:///f:/Home%20Tutorly/docs/payments/RAZORPAY_PAYMENT_FLOW_V1.6.3.md) | [DATABASE_SECURITY_TEST_PLAN_V1.6.3.md](file:///f:/Home%20Tutorly/docs/testing/DATABASE_SECURITY_TEST_PLAN_V1.6.3.md)

---

## 1. Layered Security & Privilege Specification (4 Separate Layers)

### 1.1 Layer 1A — Schema Privileges & `ALTER DEFAULT PRIVILEGES` (`0002`)

```sql
REVOKE ALL ON SCHEMA public FROM PUBLIC, anon;
REVOKE CREATE ON SCHEMA public FROM PUBLIC, anon, authenticated;
GRANT USAGE ON SCHEMA public TO authenticated, service_role;

REVOKE ALL ON ALL TABLES IN SCHEMA public FROM PUBLIC, anon;
REVOKE ALL ON ALL FUNCTIONS IN SCHEMA public FROM PUBLIC, anon;
REVOKE ALL ON ALL SEQUENCES IN SCHEMA public FROM PUBLIC, anon;

GRANT ALL ON ALL TABLES IN SCHEMA public TO service_role;
GRANT ALL ON ALL FUNCTIONS IN SCHEMA public TO service_role;
GRANT ALL ON ALL SEQUENCES IN SCHEMA public TO service_role;

-- Both CURRENT_USER (migration executor) and postgres role covered:
ALTER DEFAULT PRIVILEGES IN SCHEMA public REVOKE ALL ON TABLES FROM PUBLIC, anon, authenticated;
ALTER DEFAULT PRIVILEGES IN SCHEMA public REVOKE ALL ON FUNCTIONS FROM PUBLIC, anon, authenticated;
ALTER DEFAULT PRIVILEGES IN SCHEMA public REVOKE ALL ON SEQUENCES FROM PUBLIC, anon, authenticated;
ALTER DEFAULT PRIVILEGES IN SCHEMA public GRANT ALL ON TABLES TO service_role;
ALTER DEFAULT PRIVILEGES IN SCHEMA public GRANT ALL ON FUNCTIONS TO service_role;
ALTER DEFAULT PRIVILEGES IN SCHEMA public GRANT ALL ON SEQUENCES TO service_role;

ALTER DEFAULT PRIVILEGES FOR ROLE postgres IN SCHEMA public REVOKE ALL ON TABLES FROM PUBLIC, anon, authenticated;
ALTER DEFAULT PRIVILEGES FOR ROLE postgres IN SCHEMA public REVOKE ALL ON FUNCTIONS FROM PUBLIC, anon, authenticated;
ALTER DEFAULT PRIVILEGES FOR ROLE postgres IN SCHEMA public REVOKE ALL ON SEQUENCES FROM PUBLIC, anon, authenticated;
ALTER DEFAULT PRIVILEGES FOR ROLE postgres IN SCHEMA public GRANT ALL ON TABLES TO service_role;
ALTER DEFAULT PRIVILEGES FOR ROLE postgres IN SCHEMA public GRANT ALL ON FUNCTIONS TO service_role;
ALTER DEFAULT PRIVILEGES FOR ROLE postgres IN SCHEMA public GRANT ALL ON SEQUENCES TO service_role;
```

### 1.2 Layer 1B — Supabase-Managed Schemas (`auth`, `storage`, `extensions`)

- Owned internally by `supabase_admin` / service roles; migrations must **not** run destructive `REVOKE` against internal owners.
- Instead, migrations and `pgTAP` tests `01.27` + `N-06a`/`N-06b` assert `NOT has_schema_privilege('anon', ..., 'CREATE')` and `NOT has_schema_privilege('authenticated', ..., 'CREATE')` across `public`, `auth`, `storage`, and `extensions`.

---

## 2. Layer 2 — `SECURITY DEFINER` Functions & `EXECUTE` Grants (**26 Functions/Triggers**)

Every `SECURITY DEFINER` function in `public`:
- Is owned by `postgres` (`ALTER FUNCTION ... OWNER TO postgres`).
- Sets `SET search_path = ''`.
- Schema-qualifies every table, type, and function (`public.*`, `auth.*`, `pg_catalog.*`, `extensions.*`), with zero dynamic SQL / identifier interpolation.
- Revokes `EXECUTE` from `PUBLIC` and `anon`.

| # | Function | Owner | `search_path` | `EXECUTE` Granted To | Migration | Purpose |
|---|---|---|---|---|---|---|
| 1 | `public.current_user_is_active()` | `postgres` | `''` | `authenticated`, `service_role` | `0002` | Checks `public.profiles.status = 'active'` for `auth.uid()`. |
| 2 | `public.has_role(public.app_role)` | `postgres` | `''` | `authenticated`, `service_role` | `0002` | Checks active (`revoked_at IS NULL`) role in `public.user_roles`. |
| 3 | `public.is_admin()` | `postgres` | `''` | `authenticated`, `service_role` | `0002` | Utility predicate `has_role('admin') OR has_role('super_admin')`; sensitive table policies in §3 use narrower `has_admin_permission(...)` / `has_role('super_admin')`! |
| 4 | `public.has_admin_permission(text)` | `postgres` | `''` | `authenticated`, `service_role` | `0002` | Active `super_admin` or active `admin` holding specific `permission_key` in `public.admin_permissions`. |
| 5 | `public.list_approved_teachers(...)` | `postgres` | `''` | `authenticated`, `service_role` | `0003` | PII-free discovery projection (`42501` if inactive/unauthenticated). |
| 6 | `public.transition_match_status(...)` | `postgres` | `''` | `authenticated`, `service_role` | `0004` | Controlled match transition RPC (fail-closed `42501` on `C-02` participant transitions). |
| 7 | `public.is_contact_unlocked(uuid)` | `postgres` | `''` | `authenticated`, `service_role` | `0005` | Boolean predicate (`anon` throws `42501`; `authenticated` returns `true`/`false`). |
| 8 | `public.get_unlocked_parent_contact(uuid)` | `postgres` | `''` | `authenticated`, `service_role` | `0005` | Enforces active + `has_role('teacher')` + `verification_status = 'approved'` + match ownership + unlock (`42501` otherwise). Returns minimal privacy-safe fields (`match_id`, `parent_id`, `parent_full_name`, `parent_phone`, `city`, `state`). |
| 9 | `public.is_conversation_participant(uuid)` | `postgres` | `''` | `authenticated`, `service_role` | `0006` | Non-recursive lookup in `public.conversation_participants`. |
| 10 | `public.process_razorpay_capture_webhook(...)` | `postgres` | `''` | **`service_role` ONLY** | `0005` | Atomic webhook deduplication, payment identity verification, second-charge/duplicate-match/late-capture handling, unlock, and match transition. |
| 11 | `public.handle_new_user()` | `postgres` | `''` | **Trigger Only** (`NONE`) | `0002` | Seeds `public.profiles` from `auth.users`; strips admin claims. |
| 12 | `public.trg_profiles_guard()` | `postgres` | `''` | **Trigger Only** (`NONE`) | `0002` | Blocks non-`users.manage` edits to `id`, `status`, `created_at`; enforces `active_user_role` role membership. |
| 13 | `public.trg_system_settings_validate_pricing()` | `postgres` | `''` | **Trigger Only** (`NONE`) | `0002` | Enforces `INR` and `amount_minor > 0` (`23514`). |
| 14 | `public.trg_teacher_profiles_guard()` | `postgres` | `''` | **Trigger Only** (`NONE`) | `0003` | Blocks non-`teachers.verify` edits to verification columns (`42501`). |
| 15 | `public.trg_matches_validate_transition()` | `postgres` | `''` | **Trigger Only** (`NONE`) | `0004` | Enforces terminal status lock (`23514`). |
| 16 | `public.trg_matches_log_status_history()` | `postgres` | `''` | **Trigger Only** (`NONE`) | `0004` | Appends `INSERT`/`UPDATE OF status` records to `public.match_status_history`. |
| 17 | `public.trg_match_status_history_immutable()` | `postgres` | `''` | **Trigger Only** (`NONE`) | `0004` | Blocks `UPDATE`/`DELETE` on `public.match_status_history` (`42501`). |
| 18 | `public.trg_matches_verify_unlock()` | `postgres` | `''` | **Trigger Only** (`NONE`) | `0005` | Requires existing `public.teacher_unlocks` row before `matches.status = 'contact_unlocked'` (`23514`). |
| 19 | `public.trg_teacher_unlocks_verify_captured()` | `postgres` | `''` | **Trigger Only** (`NONE`) | `0005` | Enforces captured `payment_orders` + matching `match_id` (`23514`). |
| 20 | `public.trg_teacher_unlocks_immutable()` | `postgres` | `''` | **Trigger Only** (`NONE`) | `0005` | Blocks `UPDATE`/`DELETE` on `public.teacher_unlocks` (`42501`). |
| 21 | `public.trg_refunds_validate_total()` | `postgres` | `''` | **Trigger Only** (`NONE`) | `0005` | Enforces `transaction_id` immutability, `FOR UPDATE` lock, `captured` tx, and cap excluding `OLD.id` (`23514`). |
| 22 | `public.trg_conversation_participants_guard()` | `postgres` | `''` | **Trigger Only** (`NONE`) | `0006` | Rejects edits to `conversation_id`, `user_id`, `joined_at` (`42501`). |
| 23 | `public.trg_notifications_guard()` | `postgres` | `''` | **Trigger Only** (`NONE`) | `0006` | Rejects edits to `id`, `user_id`, `type`, `title`, `body`, `data`, `created_at` (`42501`). |
| 24 | `public.trg_audit_sensitive_role_change()` | `postgres` | `''` | **Trigger Only** (`NONE`) | `0006` | Audits `user_roles` & `admin_permissions` changes into `public.admin_audit_logs`. |
| 25 | `public.trg_payment_exception_audit()` | `postgres` | `''` | **Trigger Only** (`NONE`) | `0006` | Audits `reconciliation_flag IS NOT NULL` (`late_capture`, `second_charge`, `duplicate_match_charge`) transactions into `public.admin_audit_logs`. |
| 26 | `public.trg_admin_audit_logs_immutable()` | `postgres` | `''` | **Trigger Only** (`NONE`) | `0006` | Blocks `UPDATE`/`DELETE` on `public.admin_audit_logs` even for `service_role` (`42501`). |

---

## 3. Layer 3 (Table/Column Grants) & Layer 4 (Narrowed RLS Policies) — 30 Public Tables

### 3.1 Column-Level `UPDATE` Grants (`authenticated`)
- `public.conversation_participants`: `REVOKE UPDATE ON public.conversation_participants FROM authenticated; GRANT UPDATE (last_read_at) ON public.conversation_participants TO authenticated;`
- `public.notifications`: `REVOKE UPDATE ON public.notifications FROM authenticated; GRANT UPDATE (read_at) ON public.notifications TO authenticated;`

### 3.2 V1.6.3 Hardening: Narrowing Broad `is_admin()` Exposure
V1.6.3 removes broad bare `is_admin()` `SELECT` grants on sensitive PII, financial, messaging, and security audit tables so an un-permissioned `admin` or single-domain operator cannot read unrelated operational data (`N-28`, `N-29a`, `N-30`). Note that `has_admin_permission(key)` always permits active `super_admin` as well as explicit holders of `key`.

| # | Table | `authenticated` Grants | `SELECT` Policy | `INSERT` Policy | `UPDATE` Policy | `DELETE` Policy |
|---|---|---|---|---|---|---|
| 1 | `profiles` | `SELECT, UPDATE` | `id = auth.uid()` OR `has_admin_permission('users.manage')` OR `has_admin_permission('teachers.verify')` OR `has_admin_permission('matching.manage')` OR `has_admin_permission('support.manage')` | **DENY** (`NONE`) | `id = auth.uid()` (`trg_profiles_guard`) OR `has_admin_permission('users.manage')` | **DENY** (`NONE`) |
| 2 | `user_roles` | `SELECT, INSERT, UPDATE, DELETE` | `user_id = auth.uid()` OR `has_admin_permission('users.manage')` | `has_role('super_admin')` | `has_role('super_admin')` | `has_role('super_admin')` |
| 3 | `admin_permissions` | `SELECT, INSERT, UPDATE, DELETE` | `user_id = auth.uid()` OR `has_role('super_admin')` | `has_role('super_admin')` | `has_role('super_admin')` | `has_role('super_admin')` |
| 4 | `parent_profiles` | `SELECT, INSERT, UPDATE` | `user_id = auth.uid()` OR `has_admin_permission('users.manage')` OR `has_admin_permission('matching.manage')` OR `has_admin_permission('support.manage')` | `user_id = auth.uid()` AND `has_role('parent')` | `user_id = auth.uid()` AND `current_user_is_active()` | **DENY** (`NONE`) |
| 5 | `parent_addresses` | `SELECT, INSERT, UPDATE, DELETE` | `parent_id = auth.uid()` OR `has_admin_permission('users.manage')` OR `has_admin_permission('matching.manage')` | `parent_id = auth.uid()` AND `has_role('parent')` | `parent_id = auth.uid()` | `parent_id = auth.uid()` |
| 6 | `parent_preferences` | `SELECT, INSERT, UPDATE, DELETE` | `parent_id = auth.uid()` OR `has_admin_permission('users.manage')` OR `has_admin_permission('matching.manage')` | `parent_id = auth.uid()` AND `has_role('parent')` | `parent_id = auth.uid()` | `parent_id = auth.uid()` |
| 7 | `teacher_profiles` | `SELECT, INSERT, UPDATE` | `user_id = auth.uid()` OR `has_admin_permission('teachers.verify')` OR `has_admin_permission('users.manage')` OR `has_admin_permission('matching.manage')` OR (`verification_status='approved'` AND `current_user_is_active()`) | `user_id = auth.uid()` AND `has_role('teacher')` | `user_id = auth.uid()` (`trg_teacher_profiles_guard`) OR `has_admin_permission('teachers.verify')` | **DENY** (`NONE`) |
| 8 | `teacher_qualifications` | `SELECT, INSERT, UPDATE, DELETE` | Owner OR `has_admin_permission('teachers.verify')` OR approved teacher (`active` reader) | `teacher_id = auth.uid()` | `teacher_id = auth.uid()` | `teacher_id = auth.uid()` |
| 9 | `teacher_experience` | `SELECT, INSERT, UPDATE, DELETE` | Owner OR `has_admin_permission('teachers.verify')` OR approved teacher (`active` reader) | `teacher_id = auth.uid()` | `teacher_id = auth.uid()` | `teacher_id = auth.uid()` |
| 10 | `teacher_subjects` | `SELECT, INSERT, UPDATE, DELETE` | Owner OR `has_admin_permission('teachers.verify')` OR approved teacher (`active` reader) | `teacher_id = auth.uid()` | `teacher_id = auth.uid()` | `teacher_id = auth.uid()` |
| 11 | `teacher_availability` | `SELECT, INSERT, UPDATE, DELETE` | Owner OR `has_admin_permission('teachers.verify')` OR approved teacher (`active` reader) | `teacher_id = auth.uid()` | `teacher_id = auth.uid()` | `teacher_id = auth.uid()` |
| 12 | `teacher_documents` | `SELECT, INSERT, UPDATE, DELETE` | `teacher_id = auth.uid()` OR `has_admin_permission('teachers.verify')` | `teacher_id = auth.uid()` AND `has_role('teacher')` | `has_admin_permission('teachers.verify')` | `teacher_id = auth.uid()` AND `status IN ('pending','rejected','resubmission_required')` |
| 13 | `tuition_requirements` | `SELECT, INSERT, UPDATE, DELETE` | `parent_id = auth.uid()` OR `has_admin_permission('matching.manage')` OR `has_admin_permission('support.manage')` OR (`status='open'` AND `has_role('teacher')` AND `current_user_is_active()`) | `parent_id = auth.uid()` AND `has_role('parent')` | `parent_id = auth.uid()` | `parent_id = auth.uid()` AND `status = 'draft'` |
| 14 | `tuition_subjects` | `SELECT, INSERT, UPDATE, DELETE` | Same as `tuition_requirements` | Requirement owner | Requirement owner | Requirement owner |
| 15 | `tuition_preferences` | `SELECT, INSERT, UPDATE, DELETE` | Same as `tuition_requirements` | Requirement owner | Requirement owner | Requirement owner |
| 16 | `matches` | `SELECT, UPDATE` | `parent_id = auth.uid()` OR `teacher_id = auth.uid()` OR `has_admin_permission('matching.manage')` OR `has_admin_permission('support.manage')` OR `has_admin_permission('payments.read')` | **DENY** (`NONE`; RPC/`service_role`) | `has_admin_permission('matching.manage')` | **DENY** (`NONE`) |
| 17 | `match_status_history` | `SELECT` | Match participant OR `has_admin_permission('matching.manage')` OR `has_admin_permission('support.manage')` | **DENY** (`NONE`) | **DENY ALL** | **DENY ALL** |
| 18 | `teacher_unlocks` | `SELECT` | `teacher_id = auth.uid()` OR match `parent_id = auth.uid()` OR `has_admin_permission('payments.read')` OR `has_admin_permission('matching.manage')` | **DENY** (`NONE`) | **DENY ALL** | **DENY ALL** |
| 19 | `payment_orders` | `SELECT` | `user_id = auth.uid()` OR `has_admin_permission('payments.read')` | **DENY** (`NONE`) | **DENY** (`NONE`) | **DENY ALL** |
| 20 | `payment_transactions` | `SELECT` | Order owner OR `has_admin_permission('payments.read')` | **DENY** (`NONE`) | **DENY ALL** | **DENY ALL** |
| 21 | `refunds` | `SELECT` | Order owner OR `has_admin_permission('payments.refund')` OR `has_admin_permission('payments.read')` | **DENY** (`NONE`) | **DENY** (`NONE`) | **DENY ALL** |
| 22 | `payment_webhooks` | **NONE** | **DENY ALL** | **DENY ALL** | **DENY ALL** | **DENY ALL** |
| 23 | `conversations` | `SELECT` | `is_conversation_participant(id)` OR `has_admin_permission('support.manage')` OR `has_admin_permission('matching.manage')` | **DENY** (`NONE`) | **DENY** (`NONE`) | **DENY ALL** |
| 24 | `conversation_participants` | `SELECT, UPDATE(last_read_at)` | `is_conversation_participant(conversation_id)` OR `has_admin_permission('support.manage')` OR `has_admin_permission('matching.manage')` | **DENY** (`NONE`) | `user_id = auth.uid()` (`last_read_at` + guard) | **DENY ALL** |
| 25 | `messages` | `SELECT, INSERT` | `is_conversation_participant(conversation_id)` OR `has_admin_permission('support.manage')` OR `has_admin_permission('matching.manage')` | `sender_id = auth.uid()` AND `is_conversation_participant(conversation_id)` AND `current_user_is_active()` | **DENY ALL** | **DENY ALL** |
| 26 | `notifications` | `SELECT, UPDATE(read_at), DELETE` | `user_id = auth.uid()` | **DENY** (`NONE`) | `user_id = auth.uid()` (`read_at` + guard) | `user_id = auth.uid()` |
| 27 | `support_tickets` | `SELECT, INSERT, UPDATE` | `user_id = auth.uid()` OR `has_admin_permission('support.manage')` | `user_id = auth.uid()` | `has_admin_permission('support.manage')` | **DENY ALL** |
| 28 | `reviews` | `SELECT, INSERT, UPDATE, DELETE` | `is_published = true` OR `reviewer_id = auth.uid()` OR `has_admin_permission('reviews.moderate')` | `reviewer_id = auth.uid()` AND verified match participant *(pending `C-05`)* | `has_admin_permission('reviews.moderate')` | `has_role('super_admin')` |
| 29 | `admin_audit_logs` | `SELECT` | `has_role('super_admin')` *(tightened from broad `is_admin()`)* | **DENY** (`NONE`) | **DENY ALL** (`trg_admin_audit_logs_immutable`) | **DENY ALL** (`trg_admin_audit_logs_immutable`) |
| 30 | `system_settings` | `SELECT, INSERT, UPDATE, DELETE` | `has_role('super_admin')` OR `has_admin_permission('payments.read')` | `has_role('super_admin')` | `has_role('super_admin')` | `has_role('super_admin')` |

---

## 4. Storage Bucket Security & PG 17 `owner`/`owner_id` Compatibility (`0007`)

### 4.1 Bucket Configuration (`public = false` for all 4)
- `profile-avatars`: `public = false`, `2097152` (`2 MiB`), `{'image/jpeg', 'image/png', 'image/webp'}`
- `teacher-documents`: `public = false`, `5242880` (`5 MiB`), `{'application/pdf', 'image/jpeg', 'image/png'}`
- `qualification-certificates`: `public = false`, `5242880` (`5 MiB`), `{'application/pdf', 'image/jpeg', 'image/png'}`
- `support-attachments`: `public = false`, `5242880` (`5 MiB`), `{'image/jpeg', 'image/png', 'image/webp', 'application/pdf'}`

### 4.2 Resolving `storage.objects.owner` vs `owner_id` (Docker Missing Locally)
- Do **not** assume either `owner` or `owner_id` exists/nullability on local Supabase PG 17 Storage before running `INT-09` (`information_schema.columns` inspection on `storage.objects` and `storage.foldername(text)`).
- **Policy Adaptation Rule:** Keep `0007` RLS policies anchored on `(storage.foldername(name))[1] = auth.uid()::text` AND reject `..` path traversal (`position('..' in name) = 0`), while keeping separate `INSERT`, `SELECT`, `UPDATE`, `DELETE` policies per bucket:
  - `profile-avatars`: owner `INSERT`/`SELECT`/`UPDATE`/`DELETE` in own UID folder (`[1] = auth.uid()::text`); cross-user avatar signed URLs minted ONLY by `service_role` Edge Function after active-user verification.
  - `teacher-documents`: `has_role('teacher')` owner `INSERT` in own UID folder; owner `SELECT` OR `has_admin_permission('teachers.verify')` `SELECT`; owner `UPDATE`/`DELETE` allowed ONLY while matching `public.teacher_documents.status <> 'approved'` (blocks overwriting, path-renaming, or deleting approved verification docs!).
  - `qualification-certificates`: `has_role('teacher')` owner `INSERT`/`UPDATE`/`DELETE` in own UID folder; owner `SELECT` OR `has_admin_permission('teachers.verify')` OR approved teacher visibility for verified certificates.
  - `support-attachments`: owner `INSERT`/`SELECT` in `<auth.uid()>/<ticket_id>/...` path; `has_admin_permission('support.manage')` `SELECT`; owner `DELETE` blocked once `support_tickets.status IN ('resolved','closed')`.
