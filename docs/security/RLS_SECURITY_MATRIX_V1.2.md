# Home Tutorly — Row Level Security Matrix (V1.2)

> **Verification Disclaimer:** RLS policies below are designed for V1.2 and **not yet verified by executable database tests**. Executable `supabase test db` / pgTAP verification must pass during the migration phase.

---

## 1. Security Helper Functions (`SECURITY DEFINER`, `SET search_path = public, auth`)

- `public.current_user_is_active()`
- `public.has_role(target app_role)`
- `public.is_admin()` (`admin` or `super_admin`)
- `public.has_admin_permission(perm text)`
- `public.is_conversation_participant(conv_id uuid)`
- `public.is_contact_unlocked(target_match_id uuid)` (`EXISTS` in `teacher_unlocks` for `match_id = target_match_id AND teacher_id = auth.uid()`)

---

## 2. Key V1.2 Policy Updates

| Table | SELECT | INSERT | UPDATE | DELETE |
|---|---|---|---|---|
| `profiles` | `auth.uid() = id` OR `is_admin()` *(no unrestricted public PII joins)* | Auth trigger / Service Role | `auth.uid() = id` (guarded by `trg_profiles_guard`) OR `has_admin_permission('users.manage')` | Service Role only |
| `parent_addresses` | `parent_id = auth.uid()` OR `is_admin()` OR (matched teacher AND `is_contact_unlocked`) | `parent_id = auth.uid()` AND `has_role('parent')` | `parent_id = auth.uid()` | `parent_id = auth.uid()` |
| `teacher_profiles` | `user_id = auth.uid()` OR `is_admin()` OR (`verification_status = 'approved'` AND `current_user_is_active()`) | `user_id = auth.uid()` AND `has_role('teacher')` | `user_id = auth.uid()` (guarded by `trg_teacher_profiles_guard`) OR `has_admin_permission('teachers.verify')` | `has_role('super_admin')` |
| `teacher_documents` | `teacher_id = auth.uid()` OR `has_admin_permission('teachers.verify')` | `teacher_id = auth.uid()` AND `has_role('teacher')` | `has_admin_permission('teachers.verify')` | `teacher_id = auth.uid()` AND `status IN ('pending', 'rejected', 'resubmission_required')` |
| `matches` | `parent_id = auth.uid()` OR `teacher_id = auth.uid()` OR `is_admin()` | Service Role / `has_admin_permission('matching.manage')` | Service Role / `has_admin_permission('matching.manage')` | `has_role('super_admin')` |
| `teacher_unlocks` | `teacher_id = auth.uid()` OR match's `parent_id = auth.uid()` OR `is_admin()` | **Service Role only** (`trg_teacher_unlocks_verify_captured` enforced) | **DENY ALL** (immutable trigger) | **DENY ALL** (immutable trigger) |
| `payment_orders` | `user_id = auth.uid()` OR `has_admin_permission('payments.read')` | **Service Role only** (`create-payment-order`) | **Service Role only** (`razorpay-webhook` / `verify-payment`) | **DENY ALL** |
| `payment_transactions` | Order owner (`payment_orders.user_id = auth.uid()`) OR `has_admin_permission('payments.read')` | **Service Role only** | **DENY ALL** | **DENY ALL** |
| `refunds` | Order owner OR `has_admin_permission('payments.refund')` | **Service Role only** (`trg_refunds_validate_total` enforced) | **Service Role only** | **DENY ALL** |
| `payment_webhooks` | **Service Role only** | **Service Role only** | **Service Role only** | **DENY ALL** |
| `system_settings` | `is_admin()` *(pricing read by Edge Function via Service Role)* | `has_role('super_admin')` | `has_role('super_admin')` | `has_role('super_admin')` |
| `conversations` | `is_conversation_participant(id)` OR `is_admin()` | **Service Role only** | **Service Role only** | **DENY ALL** |
| `conversation_participants` | `is_conversation_participant(conversation_id)` OR `is_admin()` | **Service Role only** | `user_id = auth.uid()` (`last_read_at` only) | **DENY ALL** |
| `messages` | `is_conversation_participant(conversation_id)` OR `is_admin()` | `sender_id = auth.uid()` AND `is_conversation_participant(conversation_id)` AND `current_user_is_active()` | **DENY ALL** | **DENY ALL** |
| `admin_audit_logs` | `is_admin()` | **Service Role / Trigger only** | **DENY ALL** | **DENY ALL** |

---

## 3. Public Approved Teacher View

To ensure private fields (`profiles.phone`, `profiles.email`, `teacher_profiles.rejection_reason`) are never exposed via unrestricted joins, expose a restricted view or RPC `public.list_approved_teachers(...)` returning only:
- `teacher_id`, `display_name`, `headline`, `bio`, `base_city`, `service_radius_km`, `hourly_rate_min`, `hourly_rate_max`, `subjects`, `qualifications`, `availability`.
