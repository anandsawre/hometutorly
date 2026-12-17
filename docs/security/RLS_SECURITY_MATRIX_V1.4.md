# Home Tutorly — Authoritative RLS Security Matrix (V1.4)

> **Authoritative Table Count:** **30 `public` tables** (reconciled from V1.3's 27 vs. 30 discrepancy).  
> **Verification Status:** **Authored in `supabase/tests/database/*.test.sql` — Not Yet Executed** (pending migrations `0001`–`0007`).

---

## 1. Schema Grants & `SECURITY DEFINER` Functions

- **Schema:** `REVOKE ALL ON ALL TABLES/FUNCTIONS/SEQUENCES IN SCHEMA public FROM PUBLIC, anon; GRANT USAGE ON SCHEMA public TO authenticated, service_role;`
- **`SECURITY DEFINER` Functions:** All pin `SET search_path = public, auth`, revoke `PUBLIC`/`anon`, and grant `EXECUTE` only to `authenticated` (or `service_role` for `process_razorpay_capture_webhook`).

---

## 2. Authoritative 30-Table RLS & Grant Coverage

| # | Domain | Table | `authenticated` Grants | SELECT | INSERT | UPDATE | DELETE |
|---|---|---|---|---|---|---|---|
| 1 | A | `profiles` | `SELECT, UPDATE` | `id = auth.uid()` OR `is_admin()` | Trigger / `service_role` | `id = auth.uid()` (`trg_profiles_guard`) OR `has_admin_permission('users.manage')` | `service_role` |
| 2 | A | `user_roles` | `SELECT, INSERT, UPDATE, DELETE` | `user_id = auth.uid()` OR `is_admin()` | `has_role('super_admin')` | `has_role('super_admin')` | `has_role('super_admin')` |
| 3 | A | `admin_permissions` | `SELECT, INSERT, UPDATE, DELETE` | `user_id = auth.uid()` OR `has_role('super_admin')` | `has_role('super_admin')` | `has_role('super_admin')` | `has_role('super_admin')` |
| 4 | B | `parent_profiles` | `SELECT, INSERT, UPDATE` | `user_id = auth.uid()` OR `is_admin()` | `user_id = auth.uid()` AND `has_role('parent')` | `user_id = auth.uid()` AND `current_user_is_active()` | `service_role` |
| 5 | B | `parent_addresses` | `SELECT, INSERT, UPDATE, DELETE` | `parent_id = auth.uid()` OR `is_admin()` | `parent_id = auth.uid()` AND `has_role('parent')` | `parent_id = auth.uid()` | `parent_id = auth.uid()` |
| 6 | B | `parent_preferences` | `SELECT, INSERT, UPDATE, DELETE` | `parent_id = auth.uid()` OR `is_admin()` | `parent_id = auth.uid()` AND `has_role('parent')` | `parent_id = auth.uid()` | `parent_id = auth.uid()` |
| 7 | C | `teacher_profiles` | `SELECT, INSERT, UPDATE` | `user_id = auth.uid()` OR `is_admin()` OR (`verification_status = 'approved'` AND `current_user_is_active()`) | `user_id = auth.uid()` AND `has_role('teacher')` | `user_id = auth.uid()` (`trg_teacher_profiles_guard`) OR `has_admin_permission('teachers.verify')` | `service_role` |
| 8 | C | `teacher_qualifications` | `SELECT, INSERT, UPDATE, DELETE` | Owner OR `is_admin()` OR approved teacher | `teacher_id = auth.uid()` | `teacher_id = auth.uid()` | `teacher_id = auth.uid()` |
| 9 | C | `teacher_experience` | `SELECT, INSERT, UPDATE, DELETE` | Owner OR `is_admin()` OR approved teacher | `teacher_id = auth.uid()` | `teacher_id = auth.uid()` | `teacher_id = auth.uid()` |
| 10 | C | `teacher_subjects` | `SELECT, INSERT, UPDATE, DELETE` | Owner OR `is_admin()` OR approved teacher | `teacher_id = auth.uid()` | `teacher_id = auth.uid()` | `teacher_id = auth.uid()` |
| 11 | C | `teacher_availability` | `SELECT, INSERT, UPDATE, DELETE` | Owner OR `is_admin()` OR approved teacher | `teacher_id = auth.uid()` | `teacher_id = auth.uid()` | `teacher_id = auth.uid()` |
| 12 | C | `teacher_documents` | `SELECT, INSERT, UPDATE, DELETE` | `teacher_id = auth.uid()` OR `has_admin_permission('teachers.verify')` | `teacher_id = auth.uid()` AND `has_role('teacher')` | `has_admin_permission('teachers.verify')` | `teacher_id = auth.uid()` AND `status IN ('pending','rejected','resubmission_required')` |
| 13 | D | `tuition_requirements` | `SELECT, INSERT, UPDATE, DELETE` | `parent_id = auth.uid()` OR `is_admin()` OR (`status = 'open'` AND `has_role('teacher')` AND `current_user_is_active()`) | `parent_id = auth.uid()` AND `has_role('parent')` | `parent_id = auth.uid()` | `parent_id = auth.uid()` AND `status = 'draft'` |
| 14 | D | `tuition_subjects` | `SELECT, INSERT, UPDATE, DELETE` | Same as `tuition_requirements` | Requirement owner | Requirement owner | Requirement owner |
| 15 | D | `tuition_preferences` | `SELECT, INSERT, UPDATE, DELETE` | Same as `tuition_requirements` | Requirement owner | Requirement owner | Requirement owner |
| 16 | E | `matches` | `SELECT, UPDATE` | `parent_id = auth.uid()` OR `teacher_id = auth.uid()` OR `is_admin()` | `service_role` / `has_admin_permission('matching.manage')` | `has_admin_permission('matching.manage')` | `service_role` |
| 17 | E | `match_status_history` | `SELECT` | Match participant OR `is_admin()` | Trigger / `service_role` | **DENY ALL** | **DENY ALL** |
| 18 | E | `teacher_unlocks` | `SELECT` | `teacher_id = auth.uid()` OR match `parent_id = auth.uid()` OR `is_admin()` | `service_role` | **DENY ALL** | **DENY ALL** |
| 19 | F | `payment_orders` | `SELECT` | `user_id = auth.uid()` OR `has_admin_permission('payments.read')` | `service_role` | `service_role` | **DENY ALL** |
| 20 | F | `payment_transactions` | `SELECT` | Order owner OR `has_admin_permission('payments.read')` | `service_role` | **DENY ALL** | **DENY ALL** |
| 21 | F | `refunds` | `SELECT` | Order owner OR `has_admin_permission('payments.refund')` | `service_role` | `service_role` | **DENY ALL** |
| 22 | F | `payment_webhooks` | **NONE** | **DENY ALL** (`service_role` only) | **DENY ALL** | **DENY ALL** | **DENY ALL** |
| 23 | G | `conversations` | `SELECT` | `is_conversation_participant(id)` OR `is_admin()` | `service_role` | `service_role` | **DENY ALL** |
| 24 | G | `conversation_participants` | `SELECT, UPDATE` | `is_conversation_participant(conversation_id)` OR `is_admin()` | `service_role` | `user_id = auth.uid()` (`last_read_at` only) | **DENY ALL** |
| 25 | G | `messages` | `SELECT, INSERT` | `is_conversation_participant(conversation_id)` OR `is_admin()` | `sender_id = auth.uid()` AND `is_conversation_participant(conversation_id)` AND `current_user_is_active()` | **DENY ALL** | **DENY ALL** |
| 26 | G | `notifications` | `SELECT, UPDATE, DELETE` | `user_id = auth.uid()` | `service_role` / Trigger | `user_id = auth.uid()` (`read_at` only) | `user_id = auth.uid()` |
| 27 | H | `support_tickets` | `SELECT, INSERT, UPDATE` | `user_id = auth.uid()` OR `has_admin_permission('support.manage')` | `user_id = auth.uid()` | `has_admin_permission('support.manage')` | **DENY ALL** |
| 28 | H | `reviews` | `SELECT, INSERT, UPDATE` | `is_published = true` OR `reviewer_id = auth.uid()` OR `is_admin()` | `reviewer_id = auth.uid()` AND verified match participant | `has_admin_permission('reviews.moderate')` | `has_role('super_admin')` |
| 29 | H | `admin_audit_logs` | `SELECT` | `is_admin()` | `service_role` / Trigger | **DENY ALL** | **DENY ALL** |
| 30 | H | `system_settings` | `SELECT, INSERT, UPDATE, DELETE` | `is_admin()` | `has_role('super_admin')` | `has_role('super_admin')` | `has_role('super_admin')` |
