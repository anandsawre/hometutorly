# Home Tutorly — Authoritative RLS Security Matrix (V1.5.2)

> **Authoritative Table Count:** **30 `public` tables** + `storage.objects` + `SECURITY DEFINER` functions.  
> **Verification Status:** **Authored in `supabase/tests/database/*.test.sql` (V1.5.2) — 0 Executed / 0 Passed** (pending `0001`–`0007` migrations and `supabase db reset` + `supabase test db`).

---

## 1. Schema Privileges & Anti-Shadowing Controls

```sql
REVOKE ALL ON SCHEMA public FROM PUBLIC, anon;
REVOKE CREATE ON SCHEMA public FROM PUBLIC, anon, authenticated;
REVOKE ALL ON ALL TABLES IN SCHEMA public FROM PUBLIC, anon;
REVOKE ALL ON ALL FUNCTIONS IN SCHEMA public FROM PUBLIC, anon;
REVOKE ALL ON ALL SEQUENCES IN SCHEMA public FROM PUBLIC, anon;

GRANT USAGE ON SCHEMA public TO authenticated, service_role;
GRANT ALL ON ALL TABLES IN SCHEMA public TO service_role;
GRANT ALL ON ALL FUNCTIONS IN SCHEMA public TO service_role;
GRANT ALL ON ALL SEQUENCES IN SCHEMA public TO service_role;
```

- **Untrusted Shadow-Object Prevention:** `PUBLIC`, `anon`, and `authenticated` hold **no `CREATE` privilege** on `public`, `auth`, `storage`, or `extensions` (owned by `postgres` / `supabase_admin`). Combined with `SET search_path = ''` on all `SECURITY DEFINER` functions, no untrusted role can shadow tables, functions, or operators via `public` or `pg_temp`.

---

## 2. `SECURITY DEFINER` Functions — Ownership, `search_path`, and `EXECUTE` Matrix

Every `SECURITY DEFINER` function:
1. Is owned by `postgres` (trusted migration owner; never an untrusted role).
2. Declares **`SET search_path = ''`** (empty search path).
3. **Fully schema-qualifies** every referenced relation, type, and function (`public.*`, `auth.uid()`, `pg_catalog.*`, `extensions.*`).
4. Explicitly executes `REVOKE ALL ON FUNCTION ... FROM PUBLIC, anon;` before granting minimal `EXECUTE`.

| Function | Owner | `search_path` | `EXECUTE` Granted To | Purpose & Guardrail |
|---|---|---|---|---|
| `public.current_user_is_active()` | `postgres` | `''` | `authenticated`, `service_role` | Checks `public.profiles.status = 'active'` for `auth.uid()`. |
| `public.has_role(public.app_role)` | `postgres` | `''` | `authenticated`, `service_role` | Checks active (`revoked_at IS NULL`) row in `public.user_roles` for `auth.uid()`. |
| `public.is_admin()` | `postgres` | `''` | `authenticated`, `service_role` | `public.has_role('admin') OR public.has_role('super_admin')`. |
| `public.has_admin_permission(text)` | `postgres` | `''` | `authenticated`, `service_role` | `public.has_role('super_admin') OR (public.has_role('admin') AND EXISTS (... public.admin_permissions ...))`. |
| `public.is_conversation_participant(uuid)` | `postgres` | `''` | `authenticated`, `service_role` | Non-recursive participant lookup in `public.conversation_participants`. |
| `public.is_contact_unlocked(uuid)` | `postgres` | `''` | `authenticated`, `service_role` | Verifies `public.teacher_unlocks` for `auth.uid()`. |
| `public.get_unlocked_parent_contact(uuid)` | `postgres` | `''` | `authenticated`, `service_role` | Enforces `auth.uid() IS NOT NULL`, `current_user_is_active()`, match ownership, and `teacher_unlocks`; raises `42501` otherwise. |
| `public.list_approved_teachers(...)` | `postgres` | `''` | `authenticated`, `service_role` | Discovery projection excluding PII (`phone`, `email`, `rejection_reason`). |
| `public.process_razorpay_capture_webhook(...)` | `postgres` | `''` | **`service_role` ONLY** | Atomic webhook deduplication, order capture, transaction, unlock, and match update (`REVOKE ALL FROM PUBLIC, anon, authenticated`). |
| `public.handle_new_user()` | `postgres` | `''` | **Trigger Only** (`REVOKE ALL FROM PUBLIC, anon, authenticated`) | Creates `public.profiles` from `auth.users`; never assigns `admin` or `super_admin`. |
| `public.trg_profiles_guard()` | `postgres` | `''` | **Trigger Only** (`REVOKE ALL FROM PUBLIC, anon, authenticated`) | Blocks non-admin edits to protected `public.profiles` columns; validates `active_user_role`. |
| `public.trg_teacher_profiles_guard()` | `postgres` | `''` | **Trigger Only** (`REVOKE ALL FROM PUBLIC, anon, authenticated`) | Blocks non-admin edits to verification columns on `public.teacher_profiles`. |
| `public.trg_conversation_participants_guard()` | `postgres` | `''` | **Trigger Only** (`REVOKE ALL FROM PUBLIC, anon, authenticated`) | Rejects changes to `conversation_id`, `user_id`, `joined_at` (`42501`). |
| `public.trg_notifications_guard()` | `postgres` | `''` | **Trigger Only** (`REVOKE ALL FROM PUBLIC, anon, authenticated`) | Rejects changes to `id`, `user_id`, `type`, `title`, `body`, `data`, `created_at` (`42501`). |
| `public.trg_system_settings_validate_pricing()` | `postgres` | `''` | **Trigger Only** (`REVOKE ALL FROM PUBLIC, anon, authenticated`) | Enforces `currency = 'INR'` and `amount_minor > 0` (`23514`). |
| `public.trg_teacher_unlocks_verify_captured()` | `postgres` | `''` | **Trigger Only** (`REVOKE ALL FROM PUBLIC, anon, authenticated`) | Requires `payment_orders.status = 'captured'` and matching `match_id` (`23514`). |
| `public.trg_teacher_unlocks_immutable()` | `postgres` | `''` | **Trigger Only** (`REVOKE ALL FROM PUBLIC, anon, authenticated`) | Blocks `UPDATE`/`DELETE` on `public.teacher_unlocks` (`42501`). |
| `public.trg_refunds_validate_total()` | `postgres` | `''` | **Trigger Only** (`REVOKE ALL FROM PUBLIC, anon, authenticated`) | Locks `payment_transactions` `FOR UPDATE`, enforces `transaction_id` immutability, validates `captured` cap (`23514`). |
| `public.trg_audit_sensitive_role_change()` | `postgres` | `''` | **Trigger Only** (`REVOKE ALL FROM PUBLIC, anon, authenticated`) | Logs all `INSERT`/`UPDATE`/`DELETE` on `user_roles` and `admin_permissions` into `public.admin_audit_logs`. |
| `public.trg_admin_audit_logs_immutable()` | `postgres` | `''` | **Trigger Only** (`REVOKE ALL FROM PUBLIC, anon, authenticated`) | Rejects `UPDATE`/`DELETE` on `public.admin_audit_logs` even for `service_role` (`42501`). |

---

## 3. Privilege Layer vs. Row-Level Security (RLS) Layer

### 3A. Table-Level & Column-Level `GRANT`s (`authenticated` Role)

Privilege grants restrict *which operations and columns* `authenticated` may touch **before** RLS evaluates rows:

- **Read + Column-Scoped `UPDATE` Only:**
  - `public.conversation_participants`: `GRANT SELECT ON ... TO authenticated; REVOKE UPDATE ON ... FROM authenticated; GRANT UPDATE (last_read_at) ON public.conversation_participants TO authenticated;`
  - `public.notifications`: `GRANT SELECT, DELETE ON ... TO authenticated; REVOKE UPDATE ON ... FROM authenticated; GRANT UPDATE (read_at) ON public.notifications TO authenticated;`
- **Read-Only for `authenticated` (`INSERT`/`UPDATE`/`DELETE` revoked; `service_role` only):**
  - `public.match_status_history`, `public.teacher_unlocks`, `public.payment_orders`, `public.payment_transactions`, `public.refunds`, `public.admin_audit_logs` (`SELECT` only).
  - `public.conversations` (`SELECT` only).
- **No Access for `authenticated`:**
  - `public.payment_webhooks` (`REVOKE ALL FROM PUBLIC, anon, authenticated`).

### 3B. Column-Guard & Role-Audit Triggers (`BEFORE UPDATE` / `AFTER DML`)

Column-level `GRANT`s are backed by `BEFORE UPDATE` triggers (for non-`service_role` / non-superuser sessions) so even accidental broad `GRANT`s cannot expose protected columns:
- **`public.profiles` (`trg_profiles_guard`):** Rejects changes to `id`, `status`, `created_at` unless `public.has_admin_permission('users.manage')` (`42501`); validates `active_user_role IN ('parent', 'teacher')` AND `public.has_role(NEW.active_user_role)` when non-null.
- **`public.teacher_profiles` (`trg_teacher_profiles_guard`):** Rejects changes to `user_id`, `verification_status`, `verified_at`, `verified_by`, `rejection_reason`, `created_at` unless `public.has_admin_permission('teachers.verify')` (`42501`).
- **`public.conversation_participants` (`trg_conversation_participants_guard`):** Rejects any change to `conversation_id`, `user_id`, `joined_at` (`42501`); only `last_read_at` may change.
- **`public.notifications` (`trg_notifications_guard`):** Rejects any change to `id`, `user_id`, `type`, `title`, `body`, `data`, `created_at` (`42501`); only `read_at` may change.
- **`public.user_roles` & `public.admin_permissions` (`trg_audit_sensitive_role_change`, `0006`):** `AFTER INSERT OR UPDATE OR DELETE` writes an immutable record into `public.admin_audit_logs` (`action`, `target_table`, `target_id`, `actor_id = COALESCE(auth.uid(), NEW.granted_by, OLD.granted_by, NEW.user_id, OLD.user_id)`, `metadata` containing old/new role or permission key and `'system_bootstrap'` flag when `auth.uid() IS NULL`).
- **`public.admin_audit_logs` (`trg_admin_audit_logs_immutable`, `0006`):** `BEFORE UPDATE OR DELETE` rejects all modifications (`42501`), ensuring audit rows cannot be modified or deleted even by `super_admin` or `service_role`.

### 3C. Authoritative 30-Table RLS Policy Matrix (`authenticated`)

| # | Domain | Table | `authenticated` Privileges | `SELECT` Policy | `INSERT` Policy | `UPDATE` Policy (`USING` / `WITH CHECK`) | `DELETE` Policy |
|---|---|---|---|---|---|---|---|
| 1 | A | `profiles` | `SELECT, UPDATE` | `id = auth.uid()` OR `is_admin()` | **DENY** (Trigger / `service_role`) | `id = auth.uid()` (`trg_profiles_guard`) OR `has_admin_permission('users.manage')` | **DENY** (`service_role`) |
| 2 | A | `user_roles` | `SELECT, INSERT, UPDATE, DELETE` | `user_id = auth.uid()` OR `is_admin()` | `has_role('super_admin')` | `has_role('super_admin')` / `has_role('super_admin')` | `has_role('super_admin')` |
| 3 | A | `admin_permissions` | `SELECT, INSERT, UPDATE, DELETE` | `user_id = auth.uid()` OR `has_role('super_admin')` | `has_role('super_admin')` | `has_role('super_admin')` / `has_role('super_admin')` | `has_role('super_admin')` |
| 4 | B | `parent_profiles` | `SELECT, INSERT, UPDATE` | `user_id = auth.uid()` OR `is_admin()` | `user_id = auth.uid()` AND `has_role('parent')` | `user_id = auth.uid()` AND `current_user_is_active()` | **DENY** (`service_role`) |
| 5 | B | `parent_addresses` | `SELECT, INSERT, UPDATE, DELETE` | `parent_id = auth.uid()` OR `is_admin()` | `parent_id = auth.uid()` AND `has_role('parent')` | `parent_id = auth.uid()` | `parent_id = auth.uid()` |
| 6 | B | `parent_preferences` | `SELECT, INSERT, UPDATE, DELETE` | `parent_id = auth.uid()` OR `is_admin()` | `parent_id = auth.uid()` AND `has_role('parent')` | `parent_id = auth.uid()` | `parent_id = auth.uid()` |
| 7 | C | `teacher_profiles` | `SELECT, INSERT, UPDATE` | `user_id = auth.uid()` OR `is_admin()` OR (`verification_status = 'approved'` AND `current_user_is_active()`) | `user_id = auth.uid()` AND `has_role('teacher')` | `user_id = auth.uid()` (`trg_teacher_profiles_guard`) OR `has_admin_permission('teachers.verify')` | **DENY** (`service_role`) |
| 8 | C | `teacher_qualifications` | `SELECT, INSERT, UPDATE, DELETE` | Owner OR `is_admin()` OR approved teacher | `teacher_id = auth.uid()` | `teacher_id = auth.uid()` | `teacher_id = auth.uid()` |
| 9 | C | `teacher_experience` | `SELECT, INSERT, UPDATE, DELETE` | Owner OR `is_admin()` OR approved teacher | `teacher_id = auth.uid()` | `teacher_id = auth.uid()` | `teacher_id = auth.uid()` |
| 10 | C | `teacher_subjects` | `SELECT, INSERT, UPDATE, DELETE` | Owner OR `is_admin()` OR approved teacher | `teacher_id = auth.uid()` | `teacher_id = auth.uid()` | `teacher_id = auth.uid()` |
| 11 | C | `teacher_availability` | `SELECT, INSERT, UPDATE, DELETE` | Owner OR `is_admin()` OR approved teacher | `teacher_id = auth.uid()` | `teacher_id = auth.uid()` | `teacher_id = auth.uid()` |
| 12 | C | `teacher_documents` | `SELECT, INSERT, UPDATE, DELETE` | `teacher_id = auth.uid()` OR `has_admin_permission('teachers.verify')` | `teacher_id = auth.uid()` AND `has_role('teacher')` | `has_admin_permission('teachers.verify')` | `teacher_id = auth.uid()` AND `status IN ('pending','rejected','resubmission_required')` |
| 13 | D | `tuition_requirements` | `SELECT, INSERT, UPDATE, DELETE` | `parent_id = auth.uid()` OR `is_admin()` OR (`status = 'open'` AND `has_role('teacher')` AND `current_user_is_active()`) | `parent_id = auth.uid()` AND `has_role('parent')` | `parent_id = auth.uid()` | `parent_id = auth.uid()` AND `status = 'draft'` |
| 14 | D | `tuition_subjects` | `SELECT, INSERT, UPDATE, DELETE` | Same as `tuition_requirements` | Requirement owner | Requirement owner | Requirement owner |
| 15 | D | `tuition_preferences` | `SELECT, INSERT, UPDATE, DELETE` | Same as `tuition_requirements` | Requirement owner | Requirement owner | Requirement owner |
| 16 | E | `matches` | `SELECT, UPDATE` | `parent_id = auth.uid()` OR `teacher_id = auth.uid()` OR `is_admin()` | **DENY** (`service_role` / `has_admin_permission('matching.manage')`) | `has_admin_permission('matching.manage')` | **DENY** (`service_role`) |
| 17 | E | `match_status_history` | `SELECT` | Match participant OR `is_admin()` | **DENY** (Trigger / `service_role`) | **DENY ALL** | **DENY ALL** |
| 18 | E | `teacher_unlocks` | `SELECT` | `teacher_id = auth.uid()` OR match `parent_id = auth.uid()` OR `is_admin()` | **DENY** (`service_role`) | **DENY ALL** (trigger immutable) | **DENY ALL** (trigger immutable) |
| 19 | F | `payment_orders` | `SELECT` | `user_id = auth.uid()` OR `has_admin_permission('payments.read')` | **DENY** (`service_role`) | **DENY** (`service_role`) | **DENY ALL** |
| 20 | F | `payment_transactions` | `SELECT` | Order owner OR `has_admin_permission('payments.read')` | **DENY** (`service_role`) | **DENY ALL** | **DENY ALL** |
| 21 | F | `refunds` | `SELECT` | Order owner OR `has_admin_permission('payments.refund')` | **DENY** (`service_role`) | **DENY** (`service_role`; `transaction_id` immutable) | **DENY ALL** |
| 22 | F | `payment_webhooks` | **NONE** | **DENY ALL** (`service_role` only) | **DENY ALL** | **DENY ALL** | **DENY ALL** |
| 23 | G | `conversations` | `SELECT` | `is_conversation_participant(id)` OR `is_admin()` | **DENY** (`service_role`) | **DENY** (`service_role`) | **DENY ALL** |
| 24 | G | `conversation_participants` | `SELECT, UPDATE(last_read_at)` | `is_conversation_participant(conversation_id)` OR `is_admin()` | **DENY** (`service_role`) | `user_id = auth.uid()` (`last_read_at` only + guard trigger) | **DENY ALL** |
| 25 | G | `messages` | `SELECT, INSERT` | `is_conversation_participant(conversation_id)` OR `is_admin()` | `sender_id = auth.uid()` AND `is_conversation_participant(conversation_id)` AND `current_user_is_active()` | **DENY ALL** | **DENY ALL** |
| 26 | G | `notifications` | `SELECT, UPDATE(read_at), DELETE` | `user_id = auth.uid()` | **DENY** (`service_role` / Trigger) | `user_id = auth.uid()` (`read_at` only + guard trigger) | `user_id = auth.uid()` |
| 27 | H | `support_tickets` | `SELECT, INSERT, UPDATE` | `user_id = auth.uid()` OR `has_admin_permission('support.manage')` | `user_id = auth.uid()` | `has_admin_permission('support.manage')` | **DENY ALL** |
| 28 | H | `reviews` | `SELECT, INSERT, UPDATE` | `is_published = true` OR `reviewer_id = auth.uid()` OR `is_admin()` | `reviewer_id = auth.uid()` AND verified match participant | `has_admin_permission('reviews.moderate')` | `has_role('super_admin')` |
| 29 | H | `admin_audit_logs` | `SELECT` | `is_admin()` | **DENY** (`service_role` / Trigger) | **DENY ALL** (trigger immutable) | **DENY ALL** (trigger immutable) |
| 30 | H | `system_settings` | `SELECT, INSERT, UPDATE, DELETE` | `is_admin()` | `has_role('super_admin')` | `has_role('super_admin')` | `has_role('super_admin')` |

---

## 4. Storage Bucket Configuration & `storage.objects` Policies (`0007`)

### 4A. Exact Bucket Configuration (`storage.buckets`)

All four buckets are **private** (`public = false`) and created idempotently in `0007_storage_buckets_and_policies.sql`:

| Bucket `id` / `name` | `public` | `file_size_limit` (bytes) | `allowed_mime_types` |
|---|---|---|---|
| `profile-avatars` | `false` | `2097152` (`2 MiB`) | `{'image/jpeg', 'image/png', 'image/webp'}` |
| `teacher-documents` | `false` | `5242880` (`5 MiB`) | `{'application/pdf', 'image/jpeg', 'image/png'}` |
| `qualification-certificates` | `false` | `5242880` (`5 MiB`) | `{'application/pdf', 'image/jpeg', 'image/png'}` |
| `support-attachments` | `false` | `5242880` (`5 MiB`) | `{'image/jpeg', 'image/png', 'image/webp', 'application/pdf'}` |

- **MIME Type & Size Enforcement:** Enforced at upload time by the Supabase Storage HTTP API using `storage.buckets.file_size_limit` and `storage.buckets.allowed_mime_types`.
- **Signed URL vs. Direct `SELECT` Authorization:**
  - Client-initiated `createSignedUrl` (`authenticated` JWT) is gated by `storage.objects` `SELECT` RLS (owner or authorized admin only).
  - Cross-user avatar reads (e.g., Parent viewing an approved Teacher's avatar) are served exclusively by a controlled Edge Function using `service_role` after verifying `current_user_is_active()` and profile/match visibility, minting a short-lived signed URL without loosening `storage.objects` `SELECT` RLS.

### 4B. Separate `INSERT`, `SELECT`, `UPDATE`, `DELETE` Policies on `storage.objects`

Every `UPDATE` policy applies **both `USING` and `WITH CHECK`** on `(storage.foldername(name))[1] = auth.uid()::text` so owners cannot move or overwrite an object into another user's folder.

| Bucket | `INSERT` (`WITH CHECK`) | `SELECT` (`USING`) | `UPDATE` (`USING` & `WITH CHECK`) | `DELETE` (`USING`) |
|---|---|---|---|---|
| `profile-avatars` | `bucket_id = 'profile-avatars' AND (storage.foldername(name))[1] = auth.uid()::text` | Owner folder OR `public.is_admin()` *(cross-user reads via `service_role` signed URL Edge Function only)* | Owner folder | Owner folder |
| `teacher-documents` | `bucket_id = 'teacher-documents' AND (storage.foldername(name))[1] = auth.uid()::text AND public.has_role('teacher'::public.app_role)` | Owner folder OR `public.has_admin_permission('teachers.verify')` | Owner folder **AND** `NOT EXISTS (SELECT 1 FROM public.teacher_documents td WHERE td.storage_bucket = storage.objects.bucket_id AND td.storage_path = storage.objects.name AND td.status = 'approved')` | Same as `UPDATE` (approved verification documents cannot be deleted or overwritten by owner) |
| `qualification-certificates` | `bucket_id = 'qualification-certificates' AND (storage.foldername(name))[1] = auth.uid()::text AND public.has_role('teacher'::public.app_role)` | Owner folder OR `public.has_admin_permission('teachers.verify')` | Owner folder **AND** `NOT EXISTS (SELECT 1 FROM public.teacher_documents td WHERE td.storage_bucket = storage.objects.bucket_id AND td.storage_path = storage.objects.name AND td.status = 'approved')` | Same as `UPDATE` |
| `support-attachments` | `bucket_id = 'support-attachments' AND (storage.foldername(name))[1] = auth.uid()::text` | Owner folder OR `public.has_admin_permission('support.manage')` | Owner folder **AND** `EXISTS (SELECT 1 FROM public.support_tickets st WHERE st.id::text = (storage.foldername(name))[2] AND st.user_id = auth.uid() AND st.status NOT IN ('resolved', 'closed'))` | Same as `UPDATE` |
