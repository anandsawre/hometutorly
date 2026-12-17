# Home Tutorly — PostgreSQL Database Schema Proposal (V1.0)

> **Status:** Architecture Proposal — **Pending Business Approval**  
> **Target Engine:** Supabase PostgreSQL 17  
> **Important:** No migrations have been applied. Confirmed vs. approval-required tables are explicitly marked.

---

## 1. Confirmed Requirements vs. Approval-Required Decisions

### Confirmed Requirements
- Single `auth.users` identity per person; one account can hold `parent` and/or `teacher` roles in the User App without duplicate accounts.
- Independent administrative authorization (`admin` and `super_admin`) for the Admin App.
- Separation of Parent domain, Teacher domain (including verification documents), Tuition Requirements, Matching, Payments, Communication, and Admin Audit Logs.
- Server-enforced Row Level Security (RLS) on all tables; payment records must never be client-editable.
- Protected contact unlock workflow via Edge Functions.

### Tables & Rules Requiring Business Approval
- Exact `parent_preferences` and `tuition_preferences` fields (e.g., tutor gender preference, language preference, online vs. home tuition).
- Whether `teacher_unlocks` uses a per-lead fee, subscription quota, or free/admin-mediated unlock.
- Exact payment gateway (`Razorpay`, `Stripe`, etc.) fields in `payment_orders` / `payment_transactions` / `refunds`.
- Retention/moderation rules for `reviews` and `support_tickets`.
- `user_sessions` is **omitted** from `public` because Supabase Auth (`auth.sessions`) manages sessions natively; only add a custom device-token table (`user_devices`) if FCM push tokens are stored per device.

---

## 2. Shared PostgreSQL Enums

- `app_role`: `'parent' | 'teacher' | 'admin' | 'super_admin'`
- `account_status`: `'active' | 'suspended' | 'pending_verification' | 'deactivated'`
- `verification_status`: `'unsubmitted' | 'pending' | 'approved' | 'rejected' | 'resubmission_required'`
- `requirement_status`: `'draft' | 'open' | 'matched' | 'paused' | 'closed'`
- `match_status`: `'proposed' | 'parent_interested' | 'teacher_accepted' | 'contact_unlocked' | 'active' | 'rejected' | 'cancelled' | 'completed'`
- `payment_status`: `'created' | 'pending' | 'authorized' | 'captured' | 'failed' | 'refunded' | 'partially_refunded'`
- `refund_status`: `'requested' | 'processing' | 'succeeded' | 'failed'`
- `ticket_status`: `'open' | 'in_progress' | 'waiting_on_user' | 'resolved' | 'closed'`

---

## 3. Domain A — Identity & Access

### `public.profiles` *(Confirmed)*
- **Purpose:** Core user profile 1:1 with `auth.users`.
- **Columns:**
  - `id` `uuid` PK, FK -> `auth.users(id)` ON DELETE CASCADE
  - `email` `text` UNIQUE NOT NULL
  - `phone` `text` UNIQUE NULL
  - `full_name` `text` NOT NULL
  - `avatar_path` `text` NULL *(storage object path, not public URL)*
  - `status` `account_status` NOT NULL DEFAULT `'active'`
  - `active_user_role` `app_role` NULL *(UI preference for User App: `'parent'` or `'teacher'`)*
  - `created_at` `timestamptz` NOT NULL DEFAULT `now()`
  - `updated_at` `timestamptz` NOT NULL DEFAULT `now()`
- **Indexes:** `idx_profiles_status (status)`, `idx_profiles_phone (phone)`
- **Relationships:** 1:1 with `auth.users`; 1:N with `user_roles`.

### `public.user_roles` *(Confirmed)*
- **Purpose:** Multi-role assignment allowing a single user to hold `parent`, `teacher`, `admin`, or `super_admin` without duplicate accounts.
- **Columns:**
  - `id` `uuid` PK DEFAULT `gen_random_uuid()`
  - `user_id` `uuid` NOT NULL FK -> `public.profiles(id)` ON DELETE CASCADE
  - `role` `app_role` NOT NULL
  - `granted_by` `uuid` NULL FK -> `public.profiles(id)`
  - `granted_at` `timestamptz` NOT NULL DEFAULT `now()`
  - `revoked_at` `timestamptz` NULL
- **Unique Constraints:** `uq_user_roles_user_role (user_id, role)` WHERE `revoked_at IS NULL` (partial unique index)
- **Indexes:** `idx_user_roles_user_id (user_id)`, `idx_user_roles_role (role)`

### `public.admin_permissions` *(Confirmed)*
- **Purpose:** Granular capability flags for `admin` users (`super_admin` bypasses via role check).
- **Columns:**
  - `id` `uuid` PK DEFAULT `gen_random_uuid()`
  - `user_id` `uuid` NOT NULL FK -> `public.profiles(id)` ON DELETE CASCADE
  - `permission_key` `text` NOT NULL *(e.g. `'teachers.verify'`, `'payments.refund'`, `'users.suspend'`)*
  - `granted_by` `uuid` NULL FK -> `public.profiles(id)`
  - `created_at` `timestamptz` NOT NULL DEFAULT `now()`
- **Unique Constraints:** `uq_admin_permissions (user_id, permission_key)`
- **Indexes:** `idx_admin_permissions_user_id (user_id)`

---

## 4. Domain B — Parent Management

### `public.parent_profiles` *(Confirmed)*
- **Purpose:** Parent-specific profile metadata.
- **Columns:**
  - `user_id` `uuid` PK, FK -> `public.profiles(id)` ON DELETE CASCADE
  - `guardian_relation` `text` NULL
  - `emergency_contact_phone` `text` NULL
  - `created_at` `timestamptz` NOT NULL DEFAULT `now()`
  - `updated_at` `timestamptz` NOT NULL DEFAULT `now()`

### `public.parent_addresses` *(Confirmed)*
- **Purpose:** Saved service addresses for home tutoring with coordinates for distance matching.
- **Columns:**
  - `id` `uuid` PK DEFAULT `gen_random_uuid()`
  - `parent_id` `uuid` NOT NULL FK -> `public.parent_profiles(user_id)` ON DELETE CASCADE
  - `label` `text` NOT NULL DEFAULT `'Home'`
  - `address_line_1` `text` NOT NULL
  - `address_line_2` `text` NULL
  - `city` `text` NOT NULL
  - `state` `text` NOT NULL
  - `postal_code` `text` NOT NULL
  - `latitude` `double precision` NOT NULL
  - `longitude` `double precision` NOT NULL
  - `is_primary` `boolean` NOT NULL DEFAULT `false`
  - `created_at` `timestamptz` NOT NULL DEFAULT `now()`
- **Indexes:** `idx_parent_addresses_parent_id (parent_id)`, GIST/spatial index on `ll_to_earth(latitude, longitude)` (or PostGIS `geography(Point, 4326)` if enabled).

### `public.parent_preferences` *(Needs Business Approval)*
- **Purpose:** Default matching preferences for a parent.
- **Columns:** `parent_id` `uuid` PK FK -> `parent_profiles(user_id)`, `preferred_tutor_gender` `text`, `preferred_mode` `text`, `max_distance_km` `integer`, `updated_at` `timestamptz`.

---

## 5. Domain C — Teacher Management

### `public.teacher_profiles` *(Confirmed)*
- **Purpose:** Teacher profile, bio, verification state, and service radius.
- **Columns:**
  - `user_id` `uuid` PK, FK -> `public.profiles(id)` ON DELETE CASCADE
  - `bio` `text` NULL
  - `headline` `text` NULL
  - `verification_status` `verification_status` NOT NULL DEFAULT `'unsubmitted'`
  - `verified_at` `timestamptz` NULL
  - `verified_by` `uuid` NULL FK -> `public.profiles(id)`
  - `rejection_reason` `text` NULL
  - `base_city` `text` NULL
  - `base_latitude` `double precision` NULL
  - `base_longitude` `double precision` NULL
  - `service_radius_km` `integer` NOT NULL DEFAULT `10`
  - `hourly_rate_min` `numeric(10,2)` NULL
  - `hourly_rate_max` `numeric(10,2)` NULL
  - `is_accepting_students` `boolean` NOT NULL DEFAULT `true`
  - `created_at` `timestamptz` NOT NULL DEFAULT `now()`
  - `updated_at` `timestamptz` NOT NULL DEFAULT `now()`
- **Indexes:** `idx_teacher_profiles_verification (verification_status)`, `idx_teacher_profiles_city (base_city)`

### `public.teacher_qualifications` *(Confirmed)*
- **Columns:** `id` `uuid` PK, `teacher_id` `uuid` FK -> `teacher_profiles(user_id)` ON DELETE CASCADE, `degree` `text` NOT NULL, `institution` `text` NOT NULL, `graduation_year` `smallint` NULL, `certificate_path` `text` NULL, `created_at` `timestamptz`.
- **Indexes:** `idx_teacher_qualifications_teacher (teacher_id)`

### `public.teacher_experience` *(Confirmed)*
- **Columns:** `id` `uuid` PK, `teacher_id` `uuid` FK -> `teacher_profiles(user_id)` ON DELETE CASCADE, `organization` `text` NOT NULL, `role_title` `text` NOT NULL, `start_date` `date` NOT NULL, `end_date` `date` NULL, `description` `text` NULL.
- **Indexes:** `idx_teacher_experience_teacher (teacher_id)`

### `public.teacher_subjects` *(Confirmed)*
- **Columns:** `id` `uuid` PK, `teacher_id` `uuid` FK -> `teacher_profiles(user_id)` ON DELETE CASCADE, `subject_name` `text` NOT NULL, `grade_level` `text` NOT NULL, `board` `text` NULL.
- **Unique Constraints:** `uq_teacher_subject_grade (teacher_id, subject_name, grade_level, board)`
- **Indexes:** `idx_teacher_subjects_lookup (subject_name, grade_level)`

### `public.teacher_availability` *(Confirmed)*
- **Columns:** `id` `uuid` PK, `teacher_id` `uuid` FK -> `teacher_profiles(user_id)` ON DELETE CASCADE, `day_of_week` `smallint` NOT NULL (`0..6`), `start_time` `time` NOT NULL, `end_time` `time` NOT NULL.
- **Constraints:** `CHECK (day_of_week BETWEEN 0 AND 6)`, `CHECK (end_time > start_time)`
- **Indexes:** `idx_teacher_availability_teacher (teacher_id, day_of_week)`

### `public.teacher_documents` *(Confirmed)*
- **Purpose:** Identity and verification documents stored in private Storage buckets.
- **Columns:** `id` `uuid` PK, `teacher_id` `uuid` FK -> `teacher_profiles(user_id)` ON DELETE CASCADE, `document_type` `text` NOT NULL, `storage_bucket` `text` NOT NULL, `storage_path` `text` NOT NULL UNIQUE, `status` `verification_status` NOT NULL DEFAULT `'pending'`, `reviewed_by` `uuid` NULL FK -> `profiles(id)`, `reviewed_at` `timestamptz` NULL, `review_notes` `text` NULL, `created_at` `timestamptz`.
- **Indexes:** `idx_teacher_documents_teacher (teacher_id)`, `idx_teacher_documents_status (status)`

---

## 6. Domain D — Tuition Requirements

### `public.tuition_requirements` *(Confirmed)*
- **Columns:** `id` `uuid` PK, `parent_id` `uuid` NOT NULL FK -> `parent_profiles(user_id)`, `address_id` `uuid` NOT NULL FK -> `parent_addresses(id)`, `student_grade` `text` NOT NULL, `board` `text` NULL, `budget_min` `numeric(10,2)` NULL, `budget_max` `numeric(10,2)` NULL, `sessions_per_week` `smallint` NULL, `status` `requirement_status` NOT NULL DEFAULT `'open'`, `notes` `text` NULL, `created_at` `timestamptz`, `updated_at` `timestamptz`.
- **Indexes:** `idx_tuition_req_parent (parent_id)`, `idx_tuition_req_status (status)`

### `public.tuition_subjects` *(Confirmed)*
- **Columns:** `id` `uuid` PK, `requirement_id` `uuid` NOT NULL FK -> `tuition_requirements(id)` ON DELETE CASCADE, `subject_name` `text` NOT NULL.
- **Unique Constraints:** `uq_tuition_subject (requirement_id, subject_name)`

### `public.tuition_preferences` *(Needs Business Approval)*
- **Columns:** `requirement_id` `uuid` PK FK -> `tuition_requirements(id)` ON DELETE CASCADE, `preferred_gender` `text` NULL, `preferred_days` `smallint[]` NULL, `preferred_time_slot` `text` NULL, `mode` `text` NULL.

---

## 7. Domain E — Matching

### `public.matches` *(Confirmed)*
- **Columns:** `id` `uuid` PK, `requirement_id` `uuid` NOT NULL FK -> `tuition_requirements(id)`, `parent_id` `uuid` NOT NULL FK -> `parent_profiles(user_id)`, `teacher_id` `uuid` NOT NULL FK -> `teacher_profiles(user_id)`, `status` `match_status` NOT NULL DEFAULT `'proposed'`, `match_score` `numeric(5,2)` NULL, `initiated_by` `uuid` NULL FK -> `profiles(id)`, `created_at` `timestamptz`, `updated_at` `timestamptz`.
- **Unique Constraints:** `uq_matches_req_teacher (requirement_id, teacher_id)`
- **Indexes:** `idx_matches_parent (parent_id, status)`, `idx_matches_teacher (teacher_id, status)`

### `public.match_status_history` *(Confirmed)*
- **Columns:** `id` `uuid` PK, `match_id` `uuid` NOT NULL FK -> `matches(id)` ON DELETE CASCADE, `from_status` `match_status` NULL, `to_status` `match_status` NOT NULL, `changed_by` `uuid` NULL FK -> `profiles(id)`, `reason` `text` NULL, `created_at` `timestamptz`.
- **Indexes:** `idx_match_history_match (match_id, created_at DESC)`

### `public.teacher_unlocks` *(Needs Business Approval on Monetization Rule)*
- **Purpose:** Records authorized contact-detail unlocks so phone/address are never exposed before unlock.
- **Columns:** `id` `uuid` PK, `match_id` `uuid` NOT NULL UNIQUE FK -> `matches(id)`, `unlocked_by` `uuid` NOT NULL FK -> `profiles(id)`, `payment_order_id` `uuid` NULL FK -> `payment_orders(id)`, `unlocked_at` `timestamptz` NOT NULL DEFAULT `now()`.

---

## 8. Domain F — Payments (Server-Controlled)

### `public.payment_orders` *(Confirmed, Gateway Details Pending Approval)*
- **Columns:** `id` `uuid` PK, `user_id` `uuid` NOT NULL FK -> `profiles(id)`, `match_id` `uuid` NULL FK -> `matches(id)`, `purpose` `text` NOT NULL, `amount_minor` `bigint` NOT NULL, `currency` `text` NOT NULL DEFAULT `'INR'`, `gateway` `text` NOT NULL, `gateway_order_id` `text` UNIQUE NULL, `status` `payment_status` NOT NULL DEFAULT `'created'`, `created_at` `timestamptz`, `updated_at` `timestamptz`.
- **Indexes:** `idx_payment_orders_user (user_id, created_at DESC)`

### `public.payment_transactions` *(Confirmed)*
- **Columns:** `id` `uuid` PK, `order_id` `uuid` NOT NULL FK -> `payment_orders(id)`, `gateway_payment_id` `text` UNIQUE NOT NULL, `amount_minor` `bigint` NOT NULL, `status` `payment_status` NOT NULL, `raw_metadata` `jsonb` NOT NULL DEFAULT `'{}'::jsonb`, `created_at` `timestamptz`.
- **Indexes:** `idx_payment_tx_order (order_id)`

### `public.refunds` *(Confirmed)*
- **Columns:** `id` `uuid` PK, `transaction_id` `uuid` NOT NULL FK -> `payment_transactions(id)`, `requested_by` `uuid` NOT NULL FK -> `profiles(id)`, `approved_by` `uuid` NULL FK -> `profiles(id)`, `amount_minor` `bigint` NOT NULL, `reason` `text` NOT NULL, `gateway_refund_id` `text` UNIQUE NULL, `status` `refund_status` NOT NULL DEFAULT `'requested'`, `created_at` `timestamptz`, `updated_at` `timestamptz`.

### `public.payment_webhooks` *(Confirmed — Service Role Only)*
- **Purpose:** Idempotent webhook event log for payment gateway callbacks.
- **Columns:** `id` `uuid` PK, `gateway` `text` NOT NULL, `event_id` `text` NOT NULL, `event_type` `text` NOT NULL, `payload` `jsonb` NOT NULL, `processed_at` `timestamptz` NULL, `created_at` `timestamptz`.
- **Unique Constraints:** `uq_payment_webhook_event (gateway, event_id)`

---

## 9. Domain G — Communication

### `public.conversations` *(Confirmed)*
- **Columns:** `id` `uuid` PK, `match_id` `uuid` UNIQUE NULL FK -> `matches(id)`, `created_at` `timestamptz`, `last_message_at` `timestamptz` NULL.

### `public.conversation_participants` *(Confirmed)*
- **Columns:** `conversation_id` `uuid` NOT NULL FK -> `conversations(id)` ON DELETE CASCADE, `user_id` `uuid` NOT NULL FK -> `profiles(id)` ON DELETE CASCADE, `last_read_at` `timestamptz` NULL, `joined_at` `timestamptz`.
- **Primary Key:** `(conversation_id, user_id)`

### `public.messages` *(Confirmed)*
- **Columns:** `id` `uuid` PK, `conversation_id` `uuid` NOT NULL FK -> `conversations(id)` ON DELETE CASCADE, `sender_id` `uuid` NOT NULL FK -> `profiles(id)`, `body` `text` NOT NULL, `created_at` `timestamptz` NOT NULL DEFAULT `now()`.
- **Indexes:** `idx_messages_conv_time (conversation_id, created_at DESC)`

### `public.notifications` *(Confirmed)*
- **Columns:** `id` `uuid` PK, `user_id` `uuid` NOT NULL FK -> `profiles(id)` ON DELETE CASCADE, `type` `text` NOT NULL, `title` `text` NOT NULL, `body` `text` NOT NULL, `data` `jsonb` NOT NULL DEFAULT `'{}'::jsonb`, `read_at` `timestamptz` NULL, `created_at` `timestamptz` NOT NULL DEFAULT `now()`.
- **Indexes:** `idx_notifications_user_unread (user_id, created_at DESC)` WHERE `read_at IS NULL`

---

## 10. Domain H — Platform Management

### `public.support_tickets` *(Confirmed)*
- **Columns:** `id` `uuid` PK, `user_id` `uuid` NOT NULL FK -> `profiles(id)`, `assigned_admin_id` `uuid` NULL FK -> `profiles(id)`, `subject` `text` NOT NULL, `description` `text` NOT NULL, `status` `ticket_status` NOT NULL DEFAULT `'open'`, `priority` `text` NOT NULL DEFAULT `'normal'`, `created_at` `timestamptz`, `updated_at` `timestamptz`.

### `public.reviews` *(Needs Business Approval on Moderation & Eligibility)*
- **Columns:** `id` `uuid` PK, `match_id` `uuid` NOT NULL UNIQUE FK -> `matches(id)`, `reviewer_id` `uuid` NOT NULL FK -> `profiles(id)`, `reviewee_id` `uuid` NOT NULL FK -> `profiles(id)`, `rating` `smallint` NOT NULL CHECK (`rating BETWEEN 1 AND 5`), `comment` `text` NULL, `is_published` `boolean` NOT NULL DEFAULT `true`, `created_at` `timestamptz`.

### `public.admin_audit_logs` *(Confirmed — Immutable)*
- **Columns:** `id` `uuid` PK, `actor_id` `uuid` NOT NULL FK -> `profiles(id)`, `action` `text` NOT NULL, `target_table` `text` NOT NULL, `target_id` `text` NOT NULL, `metadata` `jsonb` NOT NULL DEFAULT `'{}'::jsonb`, `created_at` `timestamptz` NOT NULL DEFAULT `now()`.
- **Indexes:** `idx_audit_logs_actor (actor_id, created_at DESC)`, `idx_audit_logs_target (target_table, target_id)`

### `public.system_settings` *(Confirmed)*
- **Columns:** `key` `text` PK, `value` `jsonb` NOT NULL, `description` `text` NULL, `updated_by` `uuid` NULL FK -> `profiles(id)`, `updated_at` `timestamptz` NOT NULL DEFAULT `now()`.
