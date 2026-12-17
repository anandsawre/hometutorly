# Home Tutorly — Row Level Security Matrix (V1.1)

> **Non-Negotiables:**
> 1. `ALTER TABLE ... ENABLE ROW LEVEL SECURITY` on **every** `public` table.
> 2. All `SECURITY DEFINER` helpers must explicitly declare `SET search_path = public, auth` (or `public`) and avoid recursive RLS lookups.
> 3. Column-level privilege escalation on `profiles` and `teacher_profiles` is blocked via `BEFORE UPDATE` trigger guards, not prose.

---

## 1. Hardened Security Helpers (`SECURITY DEFINER`)

- `public.current_user_is_active()`: `profiles.status = 'active'` for `auth.uid()`.
- `public.has_role(target app_role)`: Checks `user_roles` (`user_id = auth.uid() AND role = target AND revoked_at IS NULL`).
- `public.is_admin()`: `has_role('admin') OR has_role('super_admin')`.
- `public.has_admin_permission(perm text)`: `has_role('super_admin') OR (has_role('admin') AND EXISTS (SELECT 1 FROM admin_permissions WHERE user_id = auth.uid() AND permission_key = perm))`.
- `public.is_conversation_participant(conv_id uuid)`: Checks `conversation_participants` (`conversation_id = conv_id AND user_id = auth.uid()`) **without triggering RLS recursion**.
- `public.is_contact_unlocked(target_match_id uuid)`: Checks `teacher_unlocks` for `target_match_id`.

---

## 2. Table-by-Table RLS Matrix

| Table | SELECT | INSERT | UPDATE | DELETE |
|---|---|---|---|---|
| `profiles` | `auth.uid() = id` OR `is_admin()` | Auth trigger / Service Role only | `auth.uid() = id` (guarded by `trg_profiles_guard`) OR `has_admin_permission('users.manage')` | Service Role only |
| `user_roles` | `user_id = auth.uid()` OR `is_admin()` | `has_role('super_admin')` OR Service Role | `has_role('super_admin')` OR Service Role | `has_role('super_admin')` OR Service Role |
| `admin_permissions` | `user_id = auth.uid()` OR `has_role('super_admin')` | `has_role('super_admin')` | `has_role('super_admin')` | `has_role('super_admin')` |
| `parent_profiles` | `user_id = auth.uid()` OR `is_admin()` | `user_id = auth.uid()` AND `has_role('parent')` | `user_id = auth.uid()` AND `current_user_is_active()` | `has_role('super_admin')` |
| `parent_addresses` | `parent_id = auth.uid()` OR `is_admin()` OR (matched teacher AND `is_contact_unlocked`) | `parent_id = auth.uid()` AND `has_role('parent')` | `parent_id = auth.uid()` | `parent_id = auth.uid()` |
| `parent_preferences` | `parent_id = auth.uid()` OR `is_admin()` | `parent_id = auth.uid()` | `parent_id = auth.uid()` | `parent_id = auth.uid()` |
| `teacher_profiles` | `user_id = auth.uid()` OR `is_admin()` OR (`verification_status = 'approved'` AND `current_user_is_active()`) | `user_id = auth.uid()` AND `has_role('teacher')` | `user_id = auth.uid()` (guarded by `trg_teacher_profiles_guard`) OR `has_admin_permission('teachers.verify')` | `has_role('super_admin')` |
| `teacher_qualifications` | `teacher_id = auth.uid()` OR `is_admin()` OR approved teacher public view | `teacher_id = auth.uid()` | `teacher_id = auth.uid()` | `teacher_id = auth.uid()` |
| `teacher_experience` | `teacher_id = auth.uid()` OR `is_admin()` OR approved teacher public view | `teacher_id = auth.uid()` | `teacher_id = auth.uid()` | `teacher_id = auth.uid()` |
| `teacher_subjects` | `teacher_id = auth.uid()` OR `is_admin()` OR approved teacher public view | `teacher_id = auth.uid()` | `teacher_id = auth.uid()` | `teacher_id = auth.uid()` |
| `teacher_availability` | `teacher_id = auth.uid()` OR `is_admin()` OR approved teacher public view | `teacher_id = auth.uid()` | `teacher_id = auth.uid()` | `teacher_id = auth.uid()` |
| `teacher_documents` | `teacher_id = auth.uid()` OR `has_admin_permission('teachers.verify')` | `teacher_id = auth.uid()` AND `has_role('teacher')` | `has_admin_permission('teachers.verify')` only | `teacher_id = auth.uid()` AND `status IN ('pending', 'rejected', 'resubmission_required')` |
| `tuition_requirements` | `parent_id = auth.uid()` OR `is_admin()` OR (`status = 'open'` AND `has_role('teacher')` AND `current_user_is_active()`) | `parent_id = auth.uid()` AND `has_role('parent')` | `parent_id = auth.uid()` | `parent_id = auth.uid()` AND `status = 'draft'` |
| `tuition_subjects` | Parent owner OR `is_admin()` OR open requirement teacher | Parent owner | Parent owner | Parent owner |
| `tuition_preferences` | Parent owner OR `is_admin()` OR open requirement teacher | Parent owner | Parent owner | Parent owner |
| `matches` | `parent_id = auth.uid()` OR `teacher_id = auth.uid()` OR `is_admin()` | Service Role / `has_admin_permission('matching.manage')` | Service Role / `has_admin_permission('matching.manage')` | `has_role('super_admin')` |
| `match_status_history` | Participant of match OR `is_admin()` | Trigger / Service Role only | **DENY ALL** | **DENY ALL** |
| `teacher_unlocks` | Participant of match OR `is_admin()` | **Service Role only** | **DENY ALL** | **DENY ALL** |
| `payment_orders` | `user_id = auth.uid()` OR `has_admin_permission('payments.read')` | **Service Role only** | **Service Role only** | **DENY ALL** |
| `payment_transactions` | Order owner OR `has_admin_permission('payments.read')` | **Service Role only** | **DENY ALL** | **DENY ALL** |
| `refunds` | Order owner OR `has_admin_permission('payments.refund')` | **Service Role only** (Edge Function) | **Service Role only** | **DENY ALL** |
| `payment_webhooks` | **Service Role only** | **Service Role only** | **Service Role only** | **DENY ALL** |
| `conversations` | `is_conversation_participant(id)` OR `is_admin()` | **Service Role only** | **Service Role only** | **DENY ALL** |
| `conversation_participants` | `is_conversation_participant(conversation_id)` OR `is_admin()` | **Service Role only** | `user_id = auth.uid()` (`last_read_at` only) | **DENY ALL** |
| `messages` | `is_conversation_participant(conversation_id)` OR `is_admin()` | `sender_id = auth.uid()` AND `is_conversation_participant(conversation_id)` AND `current_user_is_active()` | **DENY ALL** | **DENY ALL** |
| `notifications` | `user_id = auth.uid()` | **Service Role / Trigger only** | `user_id = auth.uid()` (`read_at` only) | `user_id = auth.uid()` |
| `support_tickets` | `user_id = auth.uid()` OR `has_admin_permission('support.manage')` | `user_id = auth.uid()` | `has_admin_permission('support.manage')` | **DENY ALL** |
| `reviews` | `is_published = true` OR `reviewer_id = auth.uid()` OR `is_admin()` | `reviewer_id = auth.uid()` (via verified match check) | `has_admin_permission('reviews.moderate')` | `has_role('super_admin')` |
| `admin_audit_logs` | `is_admin()` | **Service Role / Trigger only** | **DENY ALL** | **DENY ALL** |
| `system_settings` | `is_admin()` | `has_role('super_admin')` | `has_role('super_admin')` | `has_role('super_admin')` |
