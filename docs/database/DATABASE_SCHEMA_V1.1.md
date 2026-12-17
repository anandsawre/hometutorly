# Home Tutorly — PostgreSQL Database Schema (V1.1)

> **Status:** Corrected Architecture Specification — **Pending Business Approval**  
> **Target Engine:** Supabase PostgreSQL 17 (`postgis` enabled in `extensions` schema)  
> **Migration Dependency Order:** `0001` Extensions & Enums -> `0002` Identity & Roles -> `0003` Parent & Teacher -> `0004` Requirements & Payments -> `0005` Matching & Unlocks -> `0006` Communication & Platform -> `0007` Storage Buckets & Policies.

---

## 1. Extensions & Shared Enums (`0001`)

- Extensions: `pgcrypto`, `postgis` (installed in `extensions` schema)
- Enums:
  - `app_role`: `'parent' | 'teacher' | 'admin' | 'super_admin'`
  - `account_status`: `'active' | 'suspended' | 'pending_verification' | 'deactivated'`
  - `verification_status`: `'unsubmitted' | 'pending' | 'approved' | 'rejected' | 'resubmission_required'`
  - `requirement_status`: `'draft' | 'open' | 'matched' | 'paused' | 'closed'`
  - `match_status`: `'proposed' | 'parent_interested' | 'teacher_accepted' | 'contact_unlocked' | 'active' | 'rejected' | 'cancelled' | 'completed'`
  - `payment_status`: `'created' | 'pending' | 'authorized' | 'captured' | 'failed' | 'refunded' | 'partially_refunded'`
  - `refund_status`: `'requested' | 'processing' | 'succeeded' | 'failed'`
  - `ticket_status`: `'open' | 'in_progress' | 'waiting_on_user' | 'resolved' | 'closed'`

---

## 2. Domain A — Identity & Access (`0002`)

### `public.profiles` *(Confirmed)*
- `id` `uuid` PK FK -> `auth.users(id)` ON DELETE CASCADE
- `email` `text` UNIQUE NULL *(nullable for Phone OTP users)*
- `phone` `text` UNIQUE NULL *(nullable for Email/Password users)*
- `full_name` `text` NOT NULL DEFAULT `''`
- `avatar_path` `text` NULL
- `status` `account_status` NOT NULL DEFAULT `'active'`
- `active_user_role` `app_role` NULL
- `created_at` `timestamptz` NOT NULL DEFAULT `now()`
- `updated_at` `timestamptz` NOT NULL DEFAULT `now()`
- **Constraints:**
  - `CHECK (email IS NOT NULL OR phone IS NOT NULL)`
  - `CHECK (active_user_role IS NULL OR active_user_role IN ('parent', 'teacher'))`
- **Triggers:**
  - `trg_profiles_updated_at`: sets `updated_at = now()`
  - `trg_profiles_guard`: prevents non-admin users from modifying `status`, and validates `active_user_role` exists in `user_roles`.

### `public.user_roles` *(Confirmed)*
- `id` `uuid` PK DEFAULT `gen_random_uuid()`
- `user_id` `uuid` NOT NULL FK -> `public.profiles(id)` ON DELETE CASCADE
- `role` `app_role` NOT NULL
- `granted_by` `uuid` NULL FK -> `public.profiles(id)`
- `granted_at` `timestamptz` NOT NULL DEFAULT `now()`
- `revoked_at` `timestamptz` NULL
- **Unique Index:** `uq_user_roles_active (user_id, role) WHERE revoked_at IS NULL`

### `public.admin_permissions` *(Confirmed)*
- `id` `uuid` PK DEFAULT `gen_random_uuid()`
- `user_id` `uuid` NOT NULL FK -> `public.profiles(id)` ON DELETE CASCADE
- `permission_key` `text` NOT NULL
- `granted_by` `uuid` NULL FK -> `public.profiles(id)`
- `created_at` `timestamptz` NOT NULL DEFAULT `now()`
- **Unique Constraint:** `uq_admin_permissions (user_id, permission_key)`

---

## 3. Domain B — Parent Management (`0003`)

### `public.parent_profiles` *(Confirmed)*
- `user_id` `uuid` PK FK -> `public.profiles(id)` ON DELETE CASCADE
- `guardian_relation` `text` NULL
- `emergency_contact_phone` `text` NULL
- `created_at` `timestamptz` NOT NULL DEFAULT `now()`
- `updated_at` `timestamptz` NOT NULL DEFAULT `now()`

### `public.parent_addresses` *(Confirmed)*
- `id` `uuid` PK DEFAULT `gen_random_uuid()`
- `parent_id` `uuid` NOT NULL FK -> `public.parent_profiles(user_id)` ON DELETE CASCADE
- `label` `text` NOT NULL DEFAULT `'Home'`
- `address_line_1` `text` NOT NULL
- `address_line_2` `text` NULL
- `city` `text` NOT NULL
- `state` `text` NOT NULL
- `postal_code` `text` NOT NULL
- `latitude` `double precision` NOT NULL CHECK (`latitude BETWEEN -90 AND 90`)
- `longitude` `double precision` NOT NULL CHECK (`longitude BETWEEN -180 AND 180`)
- `location` `extensions.geography(Point, 4326)` GENERATED ALWAYS AS (`extensions.ST_SetSRID(extensions.ST_MakePoint(longitude, latitude), 4326)::extensions.geography`) STORED
- `is_primary` `boolean` NOT NULL DEFAULT `false`
- `created_at` `timestamptz` NOT NULL DEFAULT `now()`
- **Indexes:** `idx_parent_addresses_parent (parent_id)`, `idx_parent_addresses_geo GIST (location)`

### `public.parent_preferences` *(Pending Business Approval)*
- `parent_id` `uuid` PK FK -> `public.parent_profiles(user_id)` ON DELETE CASCADE
- `preferred_tutor_gender` `text` NULL
- `preferred_mode` `text` NULL
- `max_distance_km` `integer` NULL CHECK (`max_distance_km IS NULL OR max_distance_km > 0`)
- `updated_at` `timestamptz` NOT NULL DEFAULT `now()`

---

## 4. Domain C — Teacher Management (`0003`)

### `public.teacher_profiles` *(Confirmed)*
- `user_id` `uuid` PK FK -> `public.profiles(id)` ON DELETE CASCADE
- `headline` `text` NULL
- `bio` `text` NULL
- `verification_status` `verification_status` NOT NULL DEFAULT `'unsubmitted'`
- `verified_at` `timestamptz` NULL
- `verified_by` `uuid` NULL FK -> `public.profiles(id)`
- `rejection_reason` `text` NULL
- `base_city` `text` NULL
- `base_latitude` `double precision` NULL CHECK (`base_latitude IS NULL OR base_latitude BETWEEN -90 AND 90`)
- `base_longitude` `double precision` NULL CHECK (`base_longitude IS NULL OR base_longitude BETWEEN -180 AND 180`)
- `base_location` `extensions.geography(Point, 4326)` GENERATED ALWAYS AS (CASE WHEN `base_latitude IS NOT NULL AND base_longitude IS NOT NULL` THEN `extensions.ST_SetSRID(extensions.ST_MakePoint(base_longitude, base_latitude), 4326)::extensions.geography` ELSE NULL END) STORED
- `service_radius_km` `integer` NOT NULL DEFAULT `10` CHECK (`service_radius_km > 0 AND service_radius_km <= 100`)
- `hourly_rate_min` `numeric(10,2)` NULL CHECK (`hourly_rate_min IS NULL OR hourly_rate_min >= 0`)
- `hourly_rate_max` `numeric(10,2)` NULL CHECK (`hourly_rate_max IS NULL OR hourly_rate_min IS NULL OR hourly_rate_max >= hourly_rate_min`)
- `is_accepting_students` `boolean` NOT NULL DEFAULT `true`
- `created_at` `timestamptz` NOT NULL DEFAULT `now()`
- `updated_at` `timestamptz` NOT NULL DEFAULT `now()`
- **Indexes:** `idx_teacher_profiles_verification (verification_status)`, `idx_teacher_profiles_geo GIST (base_location)`
- **Trigger:** `trg_teacher_profiles_guard` prevents non-admins from modifying `verification_status`, `verified_at`, `verified_by`, `rejection_reason`.

### `public.teacher_qualifications` *(Confirmed)*
- `id` `uuid` PK DEFAULT `gen_random_uuid()`, `teacher_id` `uuid` NOT NULL FK -> `teacher_profiles(user_id)` ON DELETE CASCADE, `degree` `text` NOT NULL, `institution` `text` NOT NULL, `graduation_year` `smallint` NULL, `certificate_path` `text` NULL, `created_at` `timestamptz` NOT NULL DEFAULT `now()`.

### `public.teacher_experience` *(Confirmed)*
- `id` `uuid` PK DEFAULT `gen_random_uuid()`, `teacher_id` `uuid` NOT NULL FK -> `teacher_profiles(user_id)` ON DELETE CASCADE, `organization` `text` NOT NULL, `role_title` `text` NOT NULL, `start_date` `date` NOT NULL, `end_date` `date` NULL CHECK (`end_date IS NULL OR end_date >= start_date`), `description` `text` NULL, `created_at` `timestamptz` NOT NULL DEFAULT `now()`.

### `public.teacher_subjects` *(Confirmed)*
- `id` `uuid` PK DEFAULT `gen_random_uuid()`, `teacher_id` `uuid` NOT NULL FK -> `teacher_profiles(user_id)` ON DELETE CASCADE, `subject_name` `text` NOT NULL, `grade_level` `text` NOT NULL, `board` `text` NULL.
- **Unique Index:** `uq_teacher_subject (teacher_id, lower(subject_name), lower(grade_level), COALESCE(lower(board), ''))`

### `public.teacher_availability` *(Confirmed)*
- `id` `uuid` PK DEFAULT `gen_random_uuid()`, `teacher_id` `uuid` NOT NULL FK -> `teacher_profiles(user_id)` ON DELETE CASCADE, `day_of_week` `smallint` NOT NULL CHECK (`day_of_week BETWEEN 0 AND 6`), `start_time` `time` NOT NULL, `end_time` `time` NOT NULL CHECK (`end_time > start_time`).

### `public.teacher_documents` *(Confirmed)*
- `id` `uuid` PK DEFAULT `gen_random_uuid()`, `teacher_id` `uuid` NOT NULL FK -> `teacher_profiles(user_id)` ON DELETE CASCADE, `document_type` `text` NOT NULL, `storage_bucket` `text` NOT NULL, `storage_path` `text` NOT NULL UNIQUE, `status` `verification_status` NOT NULL DEFAULT `'pending'`, `reviewed_by` `uuid` NULL FK -> `profiles(id)`, `reviewed_at` `timestamptz` NULL, `review_notes` `text` NULL, `created_at` `timestamptz` NOT NULL DEFAULT `now()`.

---

## 5. Domain D & F — Requirements & Payments (`0004`)

### `public.tuition_requirements` *(Confirmed)*
- `id` `uuid` PK DEFAULT `gen_random_uuid()`, `parent_id` `uuid` NOT NULL FK -> `parent_profiles(user_id)` ON DELETE CASCADE, `address_id` `uuid` NOT NULL FK -> `parent_addresses(id)`, `student_grade` `text` NOT NULL, `board` `text` NULL, `budget_min` `numeric(10,2)` NULL CHECK (`budget_min IS NULL OR budget_min >= 0`), `budget_max` `numeric(10,2)` NULL CHECK (`budget_max IS NULL OR budget_min IS NULL OR budget_max >= budget_min`), `sessions_per_week` `smallint` NULL CHECK (`sessions_per_week IS NULL OR sessions_per_week BETWEEN 1 AND 14`), `status` `requirement_status` NOT NULL DEFAULT `'open'`, `notes` `text` NULL, `created_at` `timestamptz` NOT NULL DEFAULT `now()`, `updated_at` `timestamptz` NOT NULL DEFAULT `now()`.

### `public.tuition_subjects` *(Confirmed)*
- `id` `uuid` PK DEFAULT `gen_random_uuid()`, `requirement_id` `uuid` NOT NULL FK -> `tuition_requirements(id)` ON DELETE CASCADE, `subject_name` `text` NOT NULL.
- **Unique Index:** `uq_tuition_subject (requirement_id, lower(subject_name))`

### `public.tuition_preferences` *(Pending Business Approval)*
- `requirement_id` `uuid` PK FK -> `tuition_requirements(id)` ON DELETE CASCADE, `preferred_gender` `text` NULL, `preferred_days` `smallint[]` NULL, `preferred_time_slot` `text` NULL, `mode` `text` NULL.

### `public.payment_orders` *(Confirmed, Gateway Pending Approval)*
- `id` `uuid` PK DEFAULT `gen_random_uuid()`, `user_id` `uuid` NOT NULL FK -> `profiles(id)`, `requirement_id` `uuid` NULL FK -> `tuition_requirements(id)`, `purpose` `text` NOT NULL, `amount_minor` `bigint` NOT NULL CHECK (`amount_minor > 0`), `currency` `text` NOT NULL DEFAULT `'INR'`, `gateway` `text` NOT NULL, `gateway_order_id` `text` UNIQUE NULL, `status` `payment_status` NOT NULL DEFAULT `'created'`, `created_at` `timestamptz` NOT NULL DEFAULT `now()`, `updated_at` `timestamptz` NOT NULL DEFAULT `now()`.

### `public.payment_transactions` *(Confirmed)*
- `id` `uuid` PK DEFAULT `gen_random_uuid()`, `order_id` `uuid` NOT NULL FK -> `payment_orders(id)`, `gateway_payment_id` `text` UNIQUE NOT NULL, `amount_minor` `bigint` NOT NULL CHECK (`amount_minor > 0`), `status` `payment_status` NOT NULL, `raw_metadata` `jsonb` NOT NULL DEFAULT `'{}'::jsonb`, `created_at` `timestamptz` NOT NULL DEFAULT `now()`.

### `public.refunds` *(Confirmed)*
- `id` `uuid` PK DEFAULT `gen_random_uuid()`, `transaction_id` `uuid` NOT NULL FK -> `payment_transactions(id)`, `requested_by` `uuid` NOT NULL FK -> `profiles(id)`, `approved_by` `uuid` NULL FK -> `profiles(id)`, `amount_minor` `bigint` NOT NULL CHECK (`amount_minor > 0`), `reason` `text` NOT NULL, `gateway_refund_id` `text` UNIQUE NULL, `status` `refund_status` NOT NULL DEFAULT `'requested'`, `created_at` `timestamptz` NOT NULL DEFAULT `now()`, `updated_at` `timestamptz` NOT NULL DEFAULT `now()`.

### `public.payment_webhooks` *(Confirmed — Service Role Only)*
- `id` `uuid` PK DEFAULT `gen_random_uuid()`, `gateway` `text` NOT NULL, `event_id` `text` NOT NULL, `event_type` `text` NOT NULL, `payload` `jsonb` NOT NULL, `processed_at` `timestamptz` NULL, `created_at` `timestamptz` NOT NULL DEFAULT `now()`.
- **Unique Constraint:** `uq_payment_webhook (gateway, event_id)`

---

## 6. Domain E — Matching & Unlocks (`0005`)

### `public.matches` *(Confirmed)*
- `id` `uuid` PK DEFAULT `gen_random_uuid()`, `requirement_id` `uuid` NOT NULL FK -> `tuition_requirements(id)`, `parent_id` `uuid` NOT NULL FK -> `parent_profiles(user_id)`, `teacher_id` `uuid` NOT NULL FK -> `teacher_profiles(user_id)`, `status` `match_status` NOT NULL DEFAULT `'proposed'`, `match_score` `numeric(5,2)` NULL, `initiated_by` `uuid` NULL FK -> `profiles(id)`, `created_at` `timestamptz` NOT NULL DEFAULT `now()`, `updated_at` `timestamptz` NOT NULL DEFAULT `now()`.
- **Constraints:** `CHECK (parent_id <> teacher_id)`, `UNIQUE (requirement_id, teacher_id)`.

### `public.match_status_history` *(Confirmed — Immutable)*
- `id` `uuid` PK DEFAULT `gen_random_uuid()`, `match_id` `uuid` NOT NULL FK -> `matches(id)` ON DELETE CASCADE, `from_status` `match_status` NULL, `to_status` `match_status` NOT NULL, `changed_by` `uuid` NULL FK -> `profiles(id)`, `reason` `text` NULL, `created_at` `timestamptz` NOT NULL DEFAULT `now()`.

### `public.teacher_unlocks` *(Pending Monetization Approval)*
- `id` `uuid` PK DEFAULT `gen_random_uuid()`, `match_id` `uuid` NOT NULL UNIQUE FK -> `matches(id)`, `unlocked_by` `uuid` NOT NULL FK -> `profiles(id)`, `payment_order_id` `uuid` NULL UNIQUE FK -> `payment_orders(id)`, `unlocked_at` `timestamptz` NOT NULL DEFAULT `now()`.

---

## 7. Domain G & H — Communication & Platform (`0006`)

- `public.conversations`: `id` PK, `match_id` UNIQUE NULL FK -> `matches(id)`, `created_at`, `last_message_at`.
- `public.conversation_participants`: `(conversation_id, user_id)` PK, `last_read_at`, `joined_at`.
- `public.messages`: `id` PK, `conversation_id` FK -> `conversations(id)` ON DELETE CASCADE, `sender_id` FK -> `profiles(id)`, `body` NOT NULL CHECK (`length(trim(body)) > 0`), `created_at`.
- `public.notifications`: `id` PK, `user_id` FK -> `profiles(id)` ON DELETE CASCADE, `type`, `title`, `body`, `data` `jsonb`, `read_at`, `created_at`.
- `public.support_tickets`: `id` PK, `user_id` FK -> `profiles(id)`, `assigned_admin_id` FK -> `profiles(id)`, `subject`, `description`, `status` `ticket_status`, `priority`, `created_at`, `updated_at`.
- `public.reviews`: `id` PK, `match_id` UNIQUE FK -> `matches(id)`, `reviewer_id` FK -> `profiles(id)`, `reviewee_id` FK -> `profiles(id)`, `rating` CHECK (`rating BETWEEN 1 AND 5`), `comment`, `is_published`, `created_at`, `CHECK (reviewer_id <> reviewee_id)`.
- `public.admin_audit_logs`: `id` PK, `actor_id` FK -> `profiles(id)`, `action`, `target_table`, `target_id`, `metadata` `jsonb`, `created_at`.
- `public.system_settings`: `key` PK, `value` `jsonb`, `description`, `updated_by` FK -> `profiles(id)`, `updated_at`.
