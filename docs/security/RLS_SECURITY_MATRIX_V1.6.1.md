# Home Tutorly — Authoritative RLS Security Matrix (V1.6.1)

> **Status:** V1.6.1 Corrected Pre-Migration Security Matrix — **0 Executed / 0 Passed** (pending business approvals and `0001`–`0007` migrations)  
> **Authoritative Scope:** **30 `public` tables** + `storage.objects` (4 private buckets) + **24 `SECURITY DEFINER` functions/triggers**  
> **Cross-References:** [DATABASE_SCHEMA_V1.6.1.md](file:///f:/Home%20Tutorly/docs/database/DATABASE_SCHEMA_V1.6.1.md) | [RAZORPAY_PAYMENT_FLOW_V1.6.1.md](file:///f:/Home%20Tutorly/docs/payments/RAZORPAY_PAYMENT_FLOW_V1.6.1.md) | [DATABASE_SECURITY_TEST_PLAN_V1.6.1.md](file:///f:/Home%20Tutorly/docs/testing/DATABASE_SECURITY_TEST_PLAN_V1.6.1.md)

---

## 1. Layered Security & Privilege Specification (V1.6.1 Correction #6)

PostgreSQL evaluates authorization across four distinct layers. V1.6.1 explicitly separates **Schema Privileges**, **Default Privileges**, **Table/Column/Function Grants**, and **Row-Level Security (RLS)**, and distinguishes `public` (migration-owned by `postgres`) from Supabase-managed schemas (`auth`, `storage`, `extensions`).

### 1.1 Layer 1A — `public` Schema Privileges & Default Privileges (`0002`)

```sql
-- 1. Schema-level privileges on postgres-owned schema public
REVOKE ALL ON SCHEMA public FROM PUBLIC, anon;
REVOKE CREATE ON SCHEMA public FROM PUBLIC, anon, authenticated;
GRANT USAGE ON SCHEMA public TO authenticated, service_role;

-- 2. Existing objects in public
REVOKE ALL ON ALL TABLES IN SCHEMA public FROM PUBLIC, anon;
REVOKE ALL ON ALL FUNCTIONS IN SCHEMA public FROM PUBLIC, anon;
REVOKE ALL ON ALL SEQUENCES IN SCHEMA public FROM PUBLIC, anon;

GRANT ALL ON ALL TABLES IN SCHEMA public TO service_role;
GRANT ALL ON ALL FUNCTIONS IN SCHEMA public TO service_role;
GRANT ALL ON ALL SEQUENCES IN SCHEMA public TO service_role;

-- 3. Default privileges for all FUTURE tables, functions, and sequences created by postgres in public
ALTER DEFAULT PRIVILEGES FOR ROLE postgres IN SCHEMA public REVOKE ALL ON TABLES FROM PUBLIC, anon, authenticated;
ALTER DEFAULT PRIVILEGES FOR ROLE postgres IN SCHEMA public REVOKE ALL ON FUNCTIONS FROM PUBLIC, anon, authenticated;
ALTER DEFAULT PRIVILEGES FOR ROLE postgres IN SCHEMA public REVOKE ALL ON SEQUENCES FROM PUBLIC, anon, authenticated;

ALTER DEFAULT PRIVILEGES FOR ROLE postgres IN SCHEMA public GRANT ALL ON TABLES TO service_role;
ALTER DEFAULT PRIVILEGES FOR ROLE postgres IN SCHEMA public GRANT ALL ON FUNCTIONS TO service_role;
ALTER DEFAULT PRIVILEGES FOR ROLE postgres IN SCHEMA public GRANT ALL ON SEQUENCES TO service_role;
```

- **Why `ALTER DEFAULT PRIVILEGES ... REVOKE ALL ON FUNCTIONS FROM PUBLIC` Matters:** PostgreSQL grants `EXECUTE` on newly created functions to `PUBLIC` by default. Revoking default function privileges ensures every future helper, trigger, or RPC fails closed (`42501`) until explicitly granted.

### 1.2 Layer 1B — Supabase-Managed Schemas (`auth`, `storage`, `extensions`)

- `auth`, `storage`, and `extensions` are owned by `supabase_admin` / internal Supabase roles (not `postgres`), so migrations must **not** issue blind `REVOKE` statements against their schema owners.
- Instead, migrations **verify via catalog checks** (`has_schema_privilege`) in `pgTAP` that neither `PUBLIC`, `anon`, nor `authenticated` holds `CREATE` privilege on `public`, `auth`, `storage`, or `extensions`.
- Combined with `SET search_path = ''` on all `SECURITY DEFINER` functions, no untrusted role can create shadow objects in any trusted or temporary (`pg_temp`) schema.

---

## 2. Layer 2 — Function Grants (`SECURITY DEFINER` Matrix — 24 Functions/Triggers)

Every `SECURITY DEFINER` function is owned by `postgres`, pins `SET search_path = ''`, schema-qualifies all references (`public.*`, `auth.*`, `pg_catalog.*`, `extensions.*`), and inherits `REVOKE ALL FROM PUBLIC, anon, authenticated` via default privileges (plus explicit `REVOKE`/`GRANT` statements):

| # | Function | Owner | `search_path` | `EXECUTE` Granted To | Migration | Purpose |
|---|---|---|---|---|---|---|
| 1 | `public.current_user_is_active()` | `postgres` | `''` | `authenticated`, `service_role` | `0002` | Checks `public.profiles.status = 'active'` for `auth.uid()`. |
| 2 | `public.has_role(public.app_role)` | `postgres` | `''` | `authenticated`, `service_role` | `0002` | Checks non-revoked role in `public.user_roles`. |
| 3 | `public.is_admin()` | `postgres` | `''` | `authenticated`, `service_role` | `0002` | `public.has_role('admin') OR public.has_role('super_admin')`. |
| 4 | `public.has_admin_permission(text)` | `postgres` | `''` | `authenticated`, `service_role` | `0002` | `super_admin` or active `admin` with `permission_key` in `public.admin_permissions`. |
| 5 | `public.list_approved_teachers(...)` | `postgres` | `''` | `authenticated`, `service_role` | `0003` | PII-free discovery projection (`42501` if inactive/unauthenticated). |
| 6 | `public.transition_match_status(...)` | `postgres` | `''` | `authenticated`, `service_role` | `0004` | Controlled match transition RPC (fail-closed on `C-02` participant transitions). |
| 7 | `public.is_contact_unlocked(uuid)` | `postgres` | `''` | `authenticated`, `service_role` | `0005` | Boolean predicate (`anon` receives `42501`; `authenticated` returns `true`/`false`). |
| 8 | `public.get_unlocked_parent_contact(uuid)` | `postgres` | `''` | `authenticated`, `service_role` | `0005` | Returns parent contact + service address if unlocked & active (`42501` otherwise). |
| 9 | `public.is_conversation_participant(uuid)` | `postgres` | `''` | `authenticated`, `service_role` | `0006` | Non-recursive lookup in `public.conversation_participants`. |
| 10 | `public.process_razorpay_capture_webhook(...)` | `postgres` | `''` | **`service_role` ONLY** | `0005` | Atomic webhook deduplication, payment identity verification, capture, unlock, and match transition. |
| 11 | `public.handle_new_user()` | `postgres` | `''` | **Trigger Only** (`NONE` to clients) | `0002` | Seeds `public.profiles` from `auth.users`; strips admin claims. |
| 12 | `public.trg_profiles_guard()` | `postgres` | `''` | **Trigger Only** (`NONE` to clients) | `0002` | Blocks non-`users.manage` edits to `id`, `status`, `created_at`; checks `active_user_role`. |
| 13 | `public.trg_system_settings_validate_pricing()` | `postgres` | `''` | **Trigger Only** (`NONE` to clients) | `0002` | Enforces `INR` and `amount_minor > 0` (`23514`). |
| 14 | `public.trg_teacher_profiles_guard()` | `postgres` | `''` | **Trigger Only** (`NONE` to clients) | `0003` | Blocks non-`teachers.verify` edits to verification columns (`42501`). |
| 15 | `public.trg_matches_validate_transition()` | `postgres` | `''` | **Trigger Only** (`NONE` to clients) | `0004` | Enforces terminal lock & `'contact_unlocked'` unlock check (`23514`). |
| 16 | `public.trg_matches_log_status_history()` | `postgres` | `''` | **Trigger Only** (`NONE` to clients) | `0004` | Appends `INSERT`/`UPDATE OF status` records to `public.match_status_history`. |
| 17 | `public.trg_match_status_history_immutable()` | `postgres` | `''` | **Trigger Only** (`NONE` to clients) | `0004` | Blocks `UPDATE`/`DELETE` on `public.match_status_history` (`42501`). |
| 18 | `public.trg_teacher_unlocks_verify_captured()` | `postgres` | `''` | **Trigger Only** (`NONE` to clients) | `0005` | Enforces captured `payment_orders` + matching `match_id` (`23514`). |
| 19 | `public.trg_teacher_unlocks_immutable()` | `postgres` | `''` | **Trigger Only** (`NONE` to clients) | `0005` | Blocks `UPDATE`/`DELETE` on `public.teacher_unlocks` (`42501`). |
| 20 | `public.trg_refunds_validate_total()` | `postgres` | `''` | **Trigger Only** (`NONE` to clients) | `0005` | Enforces `transaction_id` immutability, `FOR UPDATE` lock, `captured` tx, and cap excluding `OLD.id` (`23514`). |
| 21 | `public.trg_conversation_participants_guard()` | `postgres` | `''` | **Trigger Only** (`NONE` to clients) | `0006` | Rejects edits to `conversation_id`, `user_id`, `joined_at` (`42501`). |
| 22 | `public.trg_notifications_guard()` | `postgres` | `''` | **Trigger Only** (`NONE` to clients) | `0006` | Rejects edits to `id`, `user_id`, `type`, `title`, `body`, `data`, `created_at` (`42501`). |
| 23 | `public.trg_audit_sensitive_role_change()` | `postgres` | `''` | **Trigger Only** (`NONE` to clients) | `0006` | Audits `user_roles` & `admin_permissions` changes into `public.admin_audit_logs`. |
| 24 | `public.trg_admin_audit_logs_immutable()` | `postgres` | `''` | **Trigger Only** (`NONE` to clients) | `0006` | Blocks `UPDATE`/`DELETE` on `public.admin_audit_logs` even for `service_role` (`42501`). |

---

## 3. Layer 3 (Table/Column Grants) & Layer 4 (RLS Policies) — 30 Public Tables

### 3.1 Column-Level `UPDATE` Grants (`authenticated`)
- `public.conversation_participants`: `REVOKE UPDATE ON public.conversation_participants FROM authenticated; GRANT UPDATE (last_read_at) ON public.conversation_participants TO authenticated;`
- `public.notifications`: `REVOKE UPDATE ON public.notifications FROM authenticated; GRANT UPDATE (read_at) ON public.notifications TO authenticated;`

### 3.2 Authoritative 30-Table Grant & RLS Matrix (`authenticated`)

| # | Table | `authenticated` Table/Col Grants | `SELECT` Policy | `INSERT` Policy | `UPDATE` Policy | `DELETE` Policy |
|---|---|---|---|---|---|---|
| 1 | `profiles` | `SELECT, UPDATE` | `id = auth.uid()` OR `is_admin()` | **DENY** (`NONE` grant) | `id = auth.uid()` (`trg_profiles_guard`) OR `has_admin_permission('users.manage')` | **DENY** (`NONE` grant) |
| 2 | `user_roles` | `SELECT, INSERT, UPDATE, DELETE` | `user_id = auth.uid()` OR `is_admin()` | `has_role('super_admin')` | `has_role('super_admin')` | `has_role('super_admin')` |
| 3 | `admin_permissions` | `SELECT, INSERT, UPDATE, DELETE` | `user_id = auth.uid()` OR `has_role('super_admin')` | `has_role('super_admin')` | `has_role('super_admin')` | `has_role('super_admin')` |
| 4 | `parent_profiles` | `SELECT, INSERT, UPDATE` | `user_id = auth.uid()` OR `is_admin()` | `user_id = auth.uid()` AND `has_role('parent')` | `user_id = auth.uid()` AND `current_user_is_active()` | **DENY** (`NONE` grant) |
| 5 | `parent_addresses` | `SELECT, INSERT, UPDATE, DELETE` | `parent_id = auth.uid()` OR `is_admin()` | `parent_id = auth.uid()` AND `has_role('parent')` | `parent_id = auth.uid()` | `parent_id = auth.uid()` |
| 6 | `parent_preferences` | `SELECT, INSERT, UPDATE, DELETE` | `parent_id = auth.uid()` OR `is_admin()` | `parent_id = auth.uid()` AND `has_role('parent')` | `parent_id = auth.uid()` | `parent_id = auth.uid()` |
| 7 | `teacher_profiles` | `SELECT, INSERT, UPDATE` | `user_id = auth.uid()` OR `is_admin()` OR (`verification_status='approved'` AND `current_user_is_active()`) | `user_id = auth.uid()` AND `has_role('teacher')` | `user_id = auth.uid()` (`trg_teacher_profiles_guard`) OR `has_admin_permission('teachers.verify')` | **DENY** (`NONE` grant) |
| 8 | `teacher_qualifications` | `SELECT, INSERT, UPDATE, DELETE` | Owner OR `is_admin()` OR approved teacher | `teacher_id = auth.uid()` | `teacher_id = auth.uid()` | `teacher_id = auth.uid()` |
| 9 | `teacher_experience` | `SELECT, INSERT, UPDATE, DELETE` | Owner OR `is_admin()` OR approved teacher | `teacher_id = auth.uid()` | `teacher_id = auth.uid()` | `teacher_id = auth.uid()` |
| 10 | `teacher_subjects` | `SELECT, INSERT, UPDATE, DELETE` | Owner OR `is_admin()` OR approved teacher | `teacher_id = auth.uid()` | `teacher_id = auth.uid()` | `teacher_id = auth.uid()` |
| 11 | `teacher_availability` | `SELECT, INSERT, UPDATE, DELETE` | Owner OR `is_admin()` OR approved teacher | `teacher_id = auth.uid()` | `teacher_id = auth.uid()` | `teacher_id = auth.uid()` |
| 12 | `teacher_documents` | `SELECT, INSERT, UPDATE, DELETE` | `teacher_id = auth.uid()` OR `has_admin_permission('teachers.verify')` | `teacher_id = auth.uid()` AND `has_role('teacher')` | `has_admin_permission('teachers.verify')` | `teacher_id = auth.uid()` AND `status IN ('pending','rejected','resubmission_required')` |
| 13 | `tuition_requirements` | `SELECT, INSERT, UPDATE, DELETE` | `parent_id = auth.uid()` OR `is_admin()` OR (`status='open'` AND `has_role('teacher')` AND `current_user_is_active()`) | `parent_id = auth.uid()` AND `has_role('parent')` | `parent_id = auth.uid()` | `parent_id = auth.uid()` AND `status = 'draft'` |
| 14 | `tuition_subjects` | `SELECT, INSERT, UPDATE, DELETE` | Same as `tuition_requirements` | Requirement owner | Requirement owner | Requirement owner |
| 15 | `tuition_preferences` | `SELECT, INSERT, UPDATE, DELETE` | Same as `tuition_requirements` | Requirement owner | Requirement owner | Requirement owner |
| 16 | `matches` | `SELECT, UPDATE` | `parent_id = auth.uid()` OR `teacher_id = auth.uid()` OR `is_admin()` | **DENY** (`NONE` grant; `service_role` / `matching.manage` RPC) | `has_admin_permission('matching.manage')` | **DENY** (`NONE` grant) |
| 17 | `match_status_history` | `SELECT` | Match participant OR `is_admin()` | **DENY** (`NONE` grant) | **DENY ALL** | **DENY ALL** |
| 18 | `teacher_unlocks` | `SELECT` | `teacher_id = auth.uid()` OR match `parent_id = auth.uid()` OR `is_admin()` | **DENY** (`NONE` grant) | **DENY ALL** | **DENY ALL** |
| 19 | `payment_orders` | `SELECT` | `user_id = auth.uid()` OR `has_admin_permission('payments.read')` | **DENY** (`NONE` grant) | **DENY** (`NONE` grant) | **DENY ALL** |
| 20 | `payment_transactions` | `SELECT` | Order owner OR `has_admin_permission('payments.read')` | **DENY** (`NONE` grant) | **DENY ALL** | **DENY ALL** |
| 21 | `refunds` | `SELECT` | Order owner OR `has_admin_permission('payments.refund')` | **DENY** (`NONE` grant) | **DENY** (`NONE` grant) | **DENY ALL** |
| 22 | `payment_webhooks` | **NONE** | **DENY ALL** | **DENY ALL** | **DENY ALL** | **DENY ALL** |
| 23 | `conversations` | `SELECT` | `is_conversation_participant(id)` OR `is_admin()` | **DENY** (`NONE` grant) | **DENY** (`NONE` grant) | **DENY ALL** |
| 24 | `conversation_participants` | `SELECT, UPDATE(last_read_at)` | `is_conversation_participant(conversation_id)` OR `is_admin()` | **DENY** (`NONE` grant) | `user_id = auth.uid()` (`last_read_at` + guard) | **DENY ALL** |
| 25 | `messages` | `SELECT, INSERT` | `is_conversation_participant(conversation_id)` OR `is_admin()` | `sender_id = auth.uid()` AND `is_conversation_participant(conversation_id)` AND `current_user_is_active()` | **DENY ALL** | **DENY ALL** |
| 26 | `notifications` | `SELECT, UPDATE(read_at), DELETE` | `user_id = auth.uid()` | **DENY** (`NONE` grant) | `user_id = auth.uid()` (`read_at` + guard) | `user_id = auth.uid()` |
| 27 | `support_tickets` | `SELECT, INSERT, UPDATE` | `user_id = auth.uid()` OR `has_admin_permission('support.manage')` | `user_id = auth.uid()` | `has_admin_permission('support.manage')` | **DENY ALL** |
| 28 | `reviews` | `SELECT, INSERT, UPDATE` | `is_published = true` OR `reviewer_id = auth.uid()` OR `is_admin()` | `reviewer_id = auth.uid()` AND verified match participant *(eligibility `PENDING APPROVAL`)* | `has_admin_permission('reviews.moderate')` | `has_role('super_admin')` |
| 29 | `admin_audit_logs` | `SELECT` | `is_admin()` | **DENY** (`NONE` grant) | **DENY ALL** (`trg_admin_audit_logs_immutable`) | **DENY ALL** (`trg_admin_audit_logs_immutable`) |
| 30 | `system_settings` | `SELECT, INSERT, UPDATE, DELETE` | `is_admin()` | `has_role('super_admin')` | `has_role('super_admin')` | `has_role('super_admin')` |

---

## 4. Storage Bucket Configuration & `storage.objects` Policies (`0007`)

- **Buckets (`public = false`):** `profile-avatars` (`2 MiB`, JPEG/PNG/WebP), `teacher-documents` (`5 MiB`, PDF/JPEG/PNG), `qualification-certificates` (`5 MiB`, PDF/JPEG/PNG), `support-attachments` (`5 MiB`, JPEG/PNG/WebP/PDF).
- **`storage.objects` `owner`/`owner_id` Parity (`C-07`):** Requires runtime verification on local Supabase PostgreSQL 17 (`supabase start` + `supabase test db`).
- **Separate `INSERT`, `SELECT`, `UPDATE`, `DELETE` Policies:** Identical to [RLS_SECURITY_MATRIX_V1.6.md](file:///f:/Home%20Tutorly/docs/security/RLS_SECURITY_MATRIX_V1.6.md) §4 (owner-only folder `[1] = auth.uid()::text`, cross-user avatars via `service_role` signed URL Edge Function only, and approved verification documents locked against `UPDATE`/`DELETE`).
