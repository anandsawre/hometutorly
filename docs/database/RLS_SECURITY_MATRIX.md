# Home Tutorly — Row Level Security (RLS) Matrix (V1.0)

> **Core Rule:** `ALTER TABLE ... ENABLE ROW LEVEL SECURITY` on **every** `public` table. Default deny: no policy = no access.  
> **Service Role:** Never exposed to Flutter apps; used only inside Edge Functions / server jobs.

---

## 1. Security Helper Functions (`SECURITY DEFINER`, `SET search_path = public`)

- `public.current_user_is_active()`: Returns `true` if `profiles.status = 'active'` for `auth.uid()`.
- `public.has_role(target_role app_role)`: Checks `public.user_roles` for `user_id = auth.uid()`, `role = target_role`, `revoked_at IS NULL`.
- `public.is_admin()`: Returns `has_role('admin') OR has_role('super_admin')`.
- `public.has_admin_permission(perm text)`: Returns `has_role('super_admin') OR (has_role('admin') AND EXISTS (SELECT 1 FROM admin_permissions WHERE user_id = auth.uid() AND permission_key = perm))`.
- `public.is_contact_unlocked(target_match_id uuid)`: Returns `true` if `teacher_unlocks` has a row for `target_match_id`.

---

## 2. Table-by-Table RLS Matrix

| Table | SELECT | INSERT | UPDATE | DELETE |
|---|---|---|---|---|
| `profiles` | Own row (`auth.uid() = id`); Admin (`is_admin()`); Public/Matched non-PII via secure view only | Trigger on `auth.users` / Edge Function | Own non-privileged fields (`auth.uid() = id`, cannot change `status`); Admin (`users.manage`) | `super_admin` / Service Role only |
| `user_roles` | Own rows (`user_id = auth.uid()`); `is_admin()` | Edge Function / `super_admin` (`roles.manage`) only | `super_admin` only | `super_admin` only |
| `admin_permissions` | Own rows; `super_admin` | `super_admin` only | `super_admin` only | `super_admin` only |
| `parent_profiles` | Own (`user_id = auth.uid()`); `is_admin()` | Own (`user_id = auth.uid()`) via role onboarding | Own (`user_id = auth.uid()`) | `super_admin` |
| `parent_addresses` | Own (`parent_id = auth.uid()`); `is_admin()`; Matched teacher **only if** `is_contact_unlocked` | Own (`parent_id = auth.uid()`) | Own (`parent_id = auth.uid()`) | Own (`parent_id = auth.uid()`) |
| `parent_preferences` | Own (`parent_id = auth.uid()`); `is_admin()` | Own (`parent_id = auth.uid()`) | Own (`parent_id = auth.uid()`) | Own (`parent_id = auth.uid()`) |
| `teacher_profiles` | Own (`user_id = auth.uid()`); `is_admin()`; Active Parents see `verification_status = 'approved'` only | Own (`user_id = auth.uid()`) | Own (`user_id = auth.uid()`, cannot self-set `verification_status = 'approved'`); Admin (`teachers.verify`) | `super_admin` |
| `teacher_qualifications` | Own; `is_admin()`; Parents for approved teachers | Own (`teacher_id = auth.uid()`) | Own (`teacher_id = auth.uid()`) | Own (`teacher_id = auth.uid()`) |
| `teacher_experience` | Own; `is_admin()`; Parents for approved teachers | Own (`teacher_id = auth.uid()`) | Own (`teacher_id = auth.uid()`) | Own (`teacher_id = auth.uid()`) |
| `teacher_subjects` | Own; `is_admin()`; Parents for approved teachers | Own (`teacher_id = auth.uid()`) | Own (`teacher_id = auth.uid()`) | Own (`teacher_id = auth.uid()`) |
| `teacher_availability` | Own; `is_admin()`; Parents for approved teachers | Own (`teacher_id = auth.uid()`) | Own (`teacher_id = auth.uid()`) | Own (`teacher_id = auth.uid()`) |
| `teacher_documents` | Own (`teacher_id = auth.uid()`); Admin (`teachers.verify`) — **Never** Parents | Own (`teacher_id = auth.uid()`) | Admin (`teachers.verify`) only | Own while `status = 'pending'` |
| `tuition_requirements` | Own (`parent_id = auth.uid()`); `is_admin()`; Approved Teachers (via matched/open feed without PII) | Own (`parent_id = auth.uid()`) + `has_role('parent')` | Own (`parent_id = auth.uid()`) | Own while `'draft'` |
| `tuition_subjects` | Same as parent `tuition_requirements` | Own requirement owner | Own requirement owner | Own requirement owner |
| `tuition_preferences` | Same as parent `tuition_requirements` | Own requirement owner | Own requirement owner | Own requirement owner |
| `matches` | `parent_id = auth.uid()` OR `teacher_id = auth.uid()` OR `is_admin()` | Edge Function / Admin (`matching.manage`) | Edge Function / Admin (state transitions audited) | `super_admin` only |
| `match_status_history` | Participants of parent `matches` row; `is_admin()` | Trigger / Edge Function only | **Never** (immutable) | **Never** |
| `teacher_unlocks` | `parent_id` or `teacher_id` of the match; `is_admin()` | **Edge Function only** (Service Role) | **Never** | **Never** |
| `payment_orders` | Own (`user_id = auth.uid()`); Admin (`payments.read`) | **Edge Function only** | **Edge Function / Webhook only** | **Never** |
| `payment_transactions` | Order owner (`payment_orders.user_id = auth.uid()`); Admin (`payments.read`) | **Edge Function / Webhook only** | **Never** | **Never** |
| `refunds` | Order owner; Admin (`payments.refund`) | Authenticated owner request or Admin (`payments.refund`) via Edge Function | **Edge Function / Admin (`payments.refund`) only** | **Never** |
| `payment_webhooks` | **Service Role only** (no client access) | **Edge Function only** | **Edge Function only** | **Never** |
| `conversations` | Participants (`EXISTS` in `conversation_participants`); `is_admin()` | Edge Function (on match) | Edge Function / Trigger | **Never** |
| `conversation_participants` | Participants of same conversation; `is_admin()` | Edge Function | Own `last_read_at` (`user_id = auth.uid()`) | **Never** |
| `messages` | Participants of conversation; `is_admin()` | Participant (`sender_id = auth.uid()`) | **Never** (or soft-edit if approved) | **Never** |
| `notifications` | Own (`user_id = auth.uid()`) | **Edge Function / Trigger only** | Own `read_at` only (`user_id = auth.uid()`) | Own (`user_id = auth.uid()`) |
| `support_tickets` | Own (`user_id = auth.uid()`); Admin (`support.manage`) | Own (`user_id = auth.uid()`) | Own (`description` while open) or Admin (`support.manage`) | **Never** |
| `reviews` | Published reviews (`is_published = true`); Own; `is_admin()` | Match participant (`reviewer_id = auth.uid()`) | Admin (`reviews.moderate`) | `super_admin` |
| `admin_audit_logs` | `is_admin()` (read-only) | **Trigger / Edge Function only** | **Never** (immutable) | **Never** |
| `system_settings` | `is_admin()` (non-secret public keys via view/RPC) | `super_admin` | `super_admin` | `super_admin` |

---

## 3. Sensitive Contact Protection

Phone numbers, emails, and exact street addresses in `profiles` and `parent_addresses` are **never** returned in public/discovery queries.  
They are exposed only when:
1. The requester is the owner (`auth.uid()`),
2. The requester is an authorized Admin (`is_admin()`), or
3. A `teacher_unlocks` record exists for the active `match_id`, enforced via a `SECURITY DEFINER` RPC or Edge Function.
