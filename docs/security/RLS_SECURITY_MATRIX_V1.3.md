# Home Tutorly — Complete RLS Security Matrix (V1.3)

> **Scope:** All **27** `public` schema tables + `storage.objects` + `SECURITY DEFINER` functions.  
> **Verification Status:** **Not yet verified by executable tests** — must pass `DATABASE_SECURITY_TEST_PLAN_V1.3.md` pgTAP suite before production release.

---

## 1. Schema-Level Grants & Revokes

```sql
REVOKE ALL ON ALL TABLES IN SCHEMA public FROM PUBLIC, anon;
REVOKE ALL ON ALL FUNCTIONS IN SCHEMA public FROM PUBLIC, anon;
REVOKE ALL ON ALL SEQUENCES IN SCHEMA public FROM PUBLIC, anon;

GRANT USAGE ON SCHEMA public TO authenticated, service_role;
GRANT ALL ON ALL TABLES IN SCHEMA public TO service_role;
GRANT ALL ON ALL FUNCTIONS IN SCHEMA public TO service_role;
GRANT ALL ON ALL SEQUENCES IN SCHEMA public TO service_role;
```

Client tables grant only the required `SELECT, INSERT, UPDATE, DELETE` privileges to `authenticated`, relying on RLS for row-level enforcement. Payment/unlock/audit tables grant **only `SELECT`** (or none for `payment_webhooks`) to `authenticated`.

---

## 2. `SECURITY DEFINER` Functions & `EXECUTE` Permissions

Every `SECURITY DEFINER` function pins `SET search_path = public, auth` (or `public`), revokes `PUBLIC` / `anon` execute, and grants explicitly:

| Function | `EXECUTE` Granted To | Purpose |
|---|---|---|
| `current_user_is_active()` | `authenticated` | Verifies `profiles.status = 'active'` for `auth.uid()`. |
| `has_role(app_role)` | `authenticated` | Checks active non-revoked role in `user_roles`. |
| `is_admin()` | `authenticated` | `has_role('admin') OR has_role('super_admin')`. |
| `has_admin_permission(text)` | `authenticated` | Checks `super_admin` or `admin_permissions` key. |
| `is_conversation_participant(uuid)` | `authenticated` | Non-recursive check on `conversation_participants`. |
| `is_contact_unlocked(uuid)` | `authenticated` | Checks `teacher_unlocks` for `auth.uid()`. |
| `get_unlocked_parent_contact(uuid)` | `authenticated` | Returns Parent contact + full service address only if unlocked & active. |
| `list_approved_teachers(...)` | `authenticated` | Safe discovery RPC excluding PII (`phone`, `email`, `rejection_reason`). |
| `process_razorpay_capture_webhook(...)` | `service_role` **only** | Atomic capture, transaction, unlock, and match transition. |
| `trg_profiles_guard()` / `trg_teacher_profiles_guard()` | Trigger (`service_role` / internal) | Column-level privilege-escalation prevention. |
| `trg_refunds_validate_total()` | Trigger | `FOR UPDATE` row lock + refund sum check. |
| `trg_system_settings_validate_pricing()` | Trigger | Enforces `amount_minor > 0` and `currency = 'INR'`. |

---

## 3. Complete Table-by-Table RLS Matrix (All 27 Public Tables)

| # | Table | `authenticated` Grants | SELECT | INSERT | UPDATE | DELETE |
|---|---|---|---|---|---|---|
| 1 | `profiles` | `SELECT, UPDATE` | `id = auth.uid()` OR `is_admin()` | Trigger / `service_role` | `id = auth.uid()` (column-guarded by `trg_profiles_guard`) OR `has_admin_permission('users.manage')` | `service_role` |
| 2 | `user_roles` | `SELECT, INSERT, UPDATE, DELETE` | `user_id = auth.uid()` OR `is_admin()` | `has_role('super_admin')` | `has_role('super_admin')` | `has_role('super_admin')` |
| 3 | `admin_permissions` | `SELECT, INSERT, UPDATE, DELETE` | `user_id = auth.uid()` OR `has_role('super_admin')` | `has_role('super_admin')` | `has_role('super_admin')` | `has_role('super_admin')` |
| 4 | `system_settings` | `SELECT, INSERT, UPDATE, DELETE` | `is_admin()` | `has_role('super_admin')` | `has_role('super_admin')` | `has_role('super_admin')` |
| 5 | `parent_profiles` | `SELECT, INSERT, UPDATE` | `user_id = auth.uid()` OR `is_admin()` | `user_id = auth.uid()` AND `has_role('parent')` | `user_id = auth.uid()` AND `current_user_is_active()` | `service_role` |
| 6 | `parent_addresses` | `SELECT, INSERT, UPDATE, DELETE` | `parent_id = auth.uid()` OR `is_admin()` | `parent_id = auth.uid()` AND `has_role('parent')` | `parent_id = auth.uid()` | `parent_id = auth.uid()` |
| 7 | `parent_preferences` | `SELECT, INSERT, UPDATE, DELETE` | `parent_id = auth.uid()` OR `is_admin()` | `parent_id = auth.uid()` AND `has_role('parent')` | `parent_id = auth.uid()` | `parent_id = auth.uid()` |
| 8 | `teacher_profiles` | `SELECT, INSERT, UPDATE` | `user_id = auth.uid()` OR `is_admin()` OR (`verification_status = 'approved'` AND `current_user_is_active()`) | `user_id = auth.uid()` AND `has_role('teacher')` | `user_id = auth.uid()` (guarded by `trg_teacher_profiles_guard`) OR `has_admin_permission('teachers.verify')` | `service_role` |
| 9 | `teacher_qualifications` | `SELECT, INSERT, UPDATE, DELETE` | Owner OR `is_admin()` OR approved teacher | `teacher_id = auth.uid()` | `teacher_id = auth.uid()` | `teacher_id = auth.uid()` |
| 10 | `teacher_experience` | `SELECT, INSERT, UPDATE, DELETE` | Owner OR `is_admin()` OR approved teacher | `teacher_id = auth.uid()` | `teacher_id = auth.uid()` | `teacher_id = auth.uid()` |
| 11 | `teacher_subjects` | `SELECT, INSERT, UPDATE, DELETE` | Owner OR `is_admin()` OR approved teacher | `teacher_id = auth.uid()` | `teacher_id = auth.uid()` | `teacher_id = auth.uid()` |
| 12 | `teacher_availability` | `SELECT, INSERT, UPDATE, DELETE` | Owner OR `is_admin()` OR approved teacher | `teacher_id = auth.uid()` | `teacher_id = auth.uid()` | `teacher_id = auth.uid()` |
| 13 | `teacher_documents` | `SELECT, INSERT, UPDATE, DELETE` | `teacher_id = auth.uid()` OR `has_admin_permission('teachers.verify')` | `teacher_id = auth.uid()` AND `has_role('teacher')` | `has_admin_permission('teachers.verify')` | `teacher_id = auth.uid()` AND `status IN ('pending','rejected','resubmission_required')` |
| 14 | `tuition_requirements` | `SELECT, INSERT, UPDATE, DELETE` | `parent_id = auth.uid()` OR `is_admin()` OR (`status = 'open'` AND `has_role('teacher')` AND `current_user_is_active()`) | `parent_id = auth.uid()` AND `has_role('parent')` | `parent_id = auth.uid()` | `parent_id = auth.uid()` AND `status = 'draft'` |
| 15 | `tuition_subjects` | `SELECT, INSERT, UPDATE, DELETE` | Same as `tuition_requirements` | Requirement owner | Requirement owner | Requirement owner |
| 16 | `tuition_preferences` | `SELECT, INSERT, UPDATE, DELETE` | Same as `tuition_requirements` | Requirement owner | Requirement owner | Requirement owner |
| 17 | `matches` | `SELECT, UPDATE` | `parent_id = auth.uid()` OR `teacher_id = auth.uid()` OR `is_admin()` | `service_role` / `has_admin_permission('matching.manage')` | `has_admin_permission('matching.manage')` (participants via controlled RPCs) | `service_role` |
| 18 | `match_status_history` | `SELECT` | Match participant OR `is_admin()` | Trigger / `service_role` | **DENY ALL** | **DENY ALL** |
| 19 | `payment_orders` | `SELECT` | `user_id = auth.uid()` OR `has_admin_permission('payments.read')` | `service_role` | `service_role` | **DENY ALL** |
| 20 | `payment_transactions` | `SELECT` | Order owner OR `has_admin_permission('payments.read')` | `service_role` | **DENY ALL** | **DENY ALL** |
| 21 | `refunds` | `SELECT` | Order owner OR `has_admin_permission('payments.refund')` | `service_role` | `service_role` | **DENY ALL** |
| 22 | `payment_webhooks` | **NONE** | **DENY ALL** (`service_role` only) | **DENY ALL** | **DENY ALL** | **DENY ALL** |
| 23 | `teacher_unlocks` | `SELECT` | `teacher_id = auth.uid()` OR match `parent_id = auth.uid()` OR `is_admin()` | `service_role` | **DENY ALL** (immutable) | **DENY ALL** (immutable) |
| 24 | `conversations` | `SELECT` | `is_conversation_participant(id)` OR `is_admin()` | `service_role` | `service_role` | **DENY ALL** |
| 25 | `conversation_participants` | `SELECT, UPDATE` | `is_conversation_participant(conversation_id)` OR `is_admin()` | `service_role` | `user_id = auth.uid()` (`last_read_at` only via guard) | **DENY ALL** |
| 26 | `messages` | `SELECT, INSERT` | `is_conversation_participant(conversation_id)` OR `is_admin()` | `sender_id = auth.uid()` AND `is_conversation_participant(conversation_id)` AND `current_user_is_active()` | **DENY ALL** | **DENY ALL** |
| 27 | `notifications` | `SELECT, UPDATE, DELETE` | `user_id = auth.uid()` | `service_role` / Trigger | `user_id = auth.uid()` (`read_at` only) | `user_id = auth.uid()` |
| 28 | `support_tickets` | `SELECT, INSERT, UPDATE` | `user_id = auth.uid()` OR `has_admin_permission('support.manage')` | `user_id = auth.uid()` | `has_admin_permission('support.manage')` | **DENY ALL** |
| 29 | `reviews` | `SELECT, INSERT, UPDATE` | `is_published = true` OR `reviewer_id = auth.uid()` OR `is_admin()` | `reviewer_id = auth.uid()` AND verified match participant | `has_admin_permission('reviews.moderate')` | `has_role('super_admin')` |
| 30 | `admin_audit_logs` | `SELECT` | `is_admin()` | `service_role` / Trigger | **DENY ALL** (immutable) | **DENY ALL** (immutable) |

*(All 30 `public` tables in V1.3 are explicitly accounted for above; `parent_addresses` is read for unlocked teachers exclusively through `get_unlocked_parent_contact(uuid)`.)*

---

## 4. Storage Bucket Policies (`storage.objects`)

- Buckets (`profile-avatars`, `teacher-documents`, `qualification-certificates`, `support-attachments`) are all `public = false`.
- `INSERT`: `(storage.foldername(name))[1] = auth.uid()::text` AND (`has_role('teacher')` for teacher/qualification buckets).
- `SELECT`: Owner OR `has_admin_permission('teachers.verify')` (for teacher docs/certificates) OR `has_admin_permission('support.manage')` (for support attachments).
- `UPDATE/DELETE`: Owner only while `teacher_documents.status <> 'approved'` (never overwrite approved verification docs).
