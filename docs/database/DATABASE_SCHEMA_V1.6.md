# Home Tutorly — Authoritative PostgreSQL Database Schema (V1.6)

> **Status:** V1.6 Consolidated Pre-Migration Specification — **No SQL Migrations Created or Executed**  
> **Target Engine:** Supabase PostgreSQL 17 (`17.12.0.009`; requires updating [supabase/config.toml](file:///f:/Home%20Tutorly/supabase/config.toml) `major_version = 17` before `supabase start`)  
> **Authoritative Public Table Count:** **30 tables** (no partitioned tables; `user_devices` deferred to post-V1.6 `0008`)  
> **Cross-References:** [RLS_SECURITY_MATRIX_V1.6.md](file:///f:/Home%20Tutorly/docs/security/RLS_SECURITY_MATRIX_V1.6.md) | [RAZORPAY_PAYMENT_FLOW_V1.6.md](file:///f:/Home%20Tutorly/docs/payments/RAZORPAY_PAYMENT_FLOW_V1.6.md) | [DATABASE_SECURITY_TEST_PLAN_V1.6.md](file:///f:/Home%20Tutorly/docs/testing/DATABASE_SECURITY_TEST_PLAN_V1.6.md) | [BUSINESS_DECISIONS_PENDING_V1.6.md](file:///f:/Home%20Tutorly/docs/audit/BUSINESS_DECISIONS_PENDING_V1.6.md) | [FLUTTER_DATABASE_ALIGNMENT_V1.6.md](file:///f:/Home%20Tutorly/docs/audit/FLUTTER_DATABASE_ALIGNMENT_V1.6.md) | [DATABASE_SPECIFICATION_CHANGELOG_V1.6.md](file:///f:/Home%20Tutorly/docs/audit/DATABASE_SPECIFICATION_CHANGELOG_V1.6.md)

---

## 1. Authoritative Migration Dependency Order (`0001`–`0007`)

Resolves audit finding `C-01` (`SUPABASE_SETUP_V1.1.md` §2 superseded):

1. `0001_extensions_and_enums.sql` — `pgcrypto`, `postgis`, `pgtap` (dev/test), and all 8 `public` enums.
2. `0002_identity_and_roles.sql` — `profiles`, `user_roles`, `admin_permissions`, `system_settings`, RLS helper functions, `handle_new_user()`, `trg_profiles_guard()`, `trg_system_settings_validate_pricing()`.
3. `0003_parent_and_teacher_domains.sql` — `parent_profiles`, `parent_addresses`, `parent_preferences`, `teacher_profiles`, `teacher_qualifications`, `teacher_experience`, `teacher_subjects`, `teacher_availability`, `teacher_documents`, `trg_teacher_profiles_guard()`, `list_approved_teachers(...)`.
4. `0004_requirements_and_matching.sql` — `tuition_requirements`, `tuition_subjects`, `tuition_preferences`, `matches`, `match_status_history`, `trg_matches_validate_transition()`, `trg_matches_log_status_history()`, `trg_match_status_history_immutable()`, `transition_match_status(...)`.
5. `0005_payments_and_unlocks.sql` — `payment_orders`, `payment_transactions`, `refunds`, `payment_webhooks`, `teacher_unlocks`, `trg_teacher_unlocks_verify_captured()`, `trg_teacher_unlocks_immutable()`, `trg_refunds_validate_total()`, `process_razorpay_capture_webhook(...)`, `is_contact_unlocked(uuid)`, `get_unlocked_parent_contact(uuid)`.
6. `0006_communication_and_platform.sql` — `conversations`, `conversation_participants`, `messages`, `notifications`, `support_tickets`, `reviews`, `admin_audit_logs`, `is_conversation_participant(uuid)`, `trg_conversation_participants_guard()`, `trg_notifications_guard()`, `trg_audit_sensitive_role_change()`, `trg_admin_audit_logs_immutable()`.
7. `0007_storage_buckets_and_policies.sql` — 4 private buckets (`profile-avatars`, `teacher-documents`, `qualification-certificates`, `support-attachments`) and `storage.objects` RLS policies.

*(Deferred: `user_devices` FCM token table is explicitly deferred to `0008_user_devices.sql` post-V1.6 until FCM integration starts; see `BUSINESS_DECISIONS_PENDING_V1.6.md` §3.)*

---

## 2. Extensions & Shared PostgreSQL Enums (`0001`)

### Extensions
- `pgcrypto` (schema: `extensions`)
- `postgis` (schema: `extensions`)
- `pgtap` (dev/test environments for `supabase test db`)

### Shared Enums (`public`)
- `public.app_role`: `'parent' | 'teacher' | 'admin' | 'super_admin'`
- `public.account_status`: `'active' | 'suspended' | 'pending_verification' | 'deactivated'`
- `public.verification_status`: `'unsubmitted' | 'pending' | 'approved' | 'rejected' | 'resubmission_required'`
- `public.requirement_status`: `'draft' | 'open' | 'matched' | 'paused' | 'closed'`
- `public.match_status`: `'proposed' | 'parent_interested' | 'teacher_accepted' | 'contact_unlocked' | 'active' | 'rejected' | 'cancelled' | 'completed'`
- `public.payment_status`: `'created' | 'pending' | 'authorized' | 'captured' | 'failed' | 'refunded' | 'partially_refunded'`
- `public.refund_status`: `'requested' | 'processing' | 'succeeded' | 'failed'`
- `public.ticket_status`: `'open' | 'in_progress' | 'waiting_on_user' | 'resolved' | 'closed'`

---

## 3. Complete 30-Table Specification (Columns, Constraints, Indexes & Access)

### Domain A — Identity, Roles & Settings (`0002`)

#### Table 1: `public.profiles`
- **Columns:**
  | Column | Type | Nullability | Default | Key / Constraint |
  |---|---|---|---|---|
  | `id` | `uuid` | `NOT NULL` | — | `PK`, `FK -> auth.users(id) ON DELETE CASCADE` |
  | `email` | `text` | `NULL` | `NULL` | `UNIQUE` (`uq_profiles_email`) |
  | `phone` | `text` | `NULL` | `NULL` | `UNIQUE` (`uq_profiles_phone`) |
  | `full_name` | `text` | `NOT NULL` | `''` | — |
  | `avatar_path` | `text` | `NULL` | `NULL` | Private storage path in `profile-avatars` |
  | `status` | `public.account_status` | `NOT NULL` | `'active'` | Protected by `trg_profiles_guard` |
  | `active_user_role` | `public.app_role` | `NULL` | `NULL` | `CHECK (active_user_role IS NULL OR active_user_role IN ('parent','teacher'))` |
  | `created_at` | `timestamptz` | `NOT NULL` | `now()` | Protected by `trg_profiles_guard` |
  | `updated_at` | `timestamptz` | `NOT NULL` | `now()` | Auto-updated via `trg_profiles_updated_at` |
- **Table Check Constraints:** `CHECK (email IS NOT NULL OR phone IS NOT NULL)`
- **Indexes:** `idx_profiles_status (status)`, `idx_profiles_phone (phone)`
- **Triggers:** `trg_profiles_updated_at` (`BEFORE UPDATE`), `trg_profiles_guard` (`BEFORE UPDATE`, `42501` if non-`users.manage` modifies `id`, `status`, `created_at` or invalid `active_user_role`)
- **RLS & Actors:** `SELECT`: owner (`id = auth.uid()`) or `is_admin()`; `INSERT`: `handle_new_user()` trigger / `service_role` only; `UPDATE`: owner (guarded) or `has_admin_permission('users.manage')`; `DELETE`: `service_role` only.

#### Table 2: `public.user_roles`
- **Columns:**
  | Column | Type | Nullability | Default | Key / Constraint |
  |---|---|---|---|---|
  | `id` | `uuid` | `NOT NULL` | `gen_random_uuid()` | `PK` |
  | `user_id` | `uuid` | `NOT NULL` | — | `FK -> public.profiles(id) ON DELETE CASCADE` |
  | `role` | `public.app_role` | `NOT NULL` | — | — |
  | `granted_by` | `uuid` | `NULL` | `NULL` | `FK -> public.profiles(id)` |
  | `granted_at` | `timestamptz` | `NOT NULL` | `now()` | — |
  | `revoked_at` | `timestamptz` | `NULL` | `NULL` | — |
- **Indexes & Unique Constraints:** `uq_user_roles_active UNIQUE (user_id, role) WHERE revoked_at IS NULL`; `idx_user_roles_user_id (user_id)`, `idx_user_roles_role (role)`
- **Triggers (`0006`):** `trg_audit_sensitive_role_change` (`AFTER INSERT OR UPDATE OR DELETE`, writes to `admin_audit_logs`)
- **RLS & Actors:** `SELECT`: `user_id = auth.uid()` or `is_admin()`; `INSERT`/`UPDATE`/`DELETE`: `has_role('super_admin')` or `service_role` (initial `parent`/`teacher` via `enable-user-role`).

#### Table 3: `public.admin_permissions`
- **Columns:**
  | Column | Type | Nullability | Default | Key / Constraint |
  |---|---|---|---|---|
  | `id` | `uuid` | `NOT NULL` | `gen_random_uuid()` | `PK` |
  | `user_id` | `uuid` | `NOT NULL` | — | `FK -> public.profiles(id) ON DELETE CASCADE` |
  | `permission_key` | `text` | `NOT NULL` | — | `CHECK (permission_key IN ('users.manage','teachers.verify','matching.manage','payments.read','payments.refund','support.manage','reviews.moderate'))` *(Pending Approval for expansion; see `BUSINESS_DECISIONS_PENDING_V1.6.md`)* |
  | `granted_by` | `uuid` | `NULL` | `NULL` | `FK -> public.profiles(id)` |
  | `created_at` | `timestamptz` | `NOT NULL` | `now()` | — |
- **Unique Constraints & Indexes:** `uq_admin_permissions UNIQUE (user_id, permission_key)`; `idx_admin_permissions_user_id (user_id)`
- **Triggers (`0006`):** `trg_audit_sensitive_role_change` (`AFTER INSERT OR UPDATE OR DELETE`, writes to `admin_audit_logs`)
- **RLS & Actors:** `SELECT`: `user_id = auth.uid()` or `has_role('super_admin')`; `INSERT`/`UPDATE`/`DELETE`: `has_role('super_admin')` or `service_role`.

#### Table 30 (Defined in `0002` for Zero Forward Refs): `public.system_settings`
- **Columns:**
  | Column | Type | Nullability | Default | Key / Constraint |
  |---|---|---|---|---|
  | `key` | `text` | `NOT NULL` | — | `PK` |
  | `value` | `jsonb` | `NOT NULL` | — | Validated by `trg_system_settings_validate_pricing` when `key = 'contact_unlock_pricing'` |
  | `description` | `text` | `NULL` | `NULL` | — |
  | `updated_by` | `uuid` | `NULL` | `NULL` | `FK -> public.profiles(id)` |
  | `updated_at` | `timestamptz` | `NOT NULL` | `now()` | — |
- **Triggers:** `trg_system_settings_validate_pricing` (`BEFORE INSERT OR UPDATE`: requires `jsonb_typeof(value)='object'`, `value->>'currency' = 'INR'`, `value->>'amount_minor' ~ '^[0-9]+$'`, `(value->>'amount_minor')::bigint > 0`, else raises `23514`)
- **RLS & Actors:** `SELECT`: `is_admin()`; `INSERT`/`UPDATE`/`DELETE`: `has_role('super_admin')` or `service_role`.

---

### Domain B — Parent Management (`0003`)

#### Table 4: `public.parent_profiles`
- **Columns:**
  | Column | Type | Nullability | Default | Key / Constraint |
  |---|---|---|---|---|
  | `user_id` | `uuid` | `NOT NULL` | — | `PK`, `FK -> public.profiles(id) ON DELETE CASCADE` |
  | `guardian_relation` | `text` | `NULL` | `NULL` | — |
  | `emergency_contact_phone` | `text` | `NULL` | `NULL` | — |
  | `created_at` | `timestamptz` | `NOT NULL` | `now()` | — |
  | `updated_at` | `timestamptz` | `NOT NULL` | `now()` | — |
- **RLS & Actors:** `SELECT`: `user_id = auth.uid()` or `is_admin()`; `INSERT`: `user_id = auth.uid()` and `has_role('parent')`; `UPDATE`: `user_id = auth.uid()` and `current_user_is_active()`; `DELETE`: `service_role` only.

#### Table 5: `public.parent_addresses`
- **Columns:**
  | Column | Type | Nullability | Default | Key / Constraint |
  |---|---|---|---|---|
  | `id` | `uuid` | `NOT NULL` | `gen_random_uuid()` | `PK` |
  | `parent_id` | `uuid` | `NOT NULL` | — | `FK -> public.parent_profiles(user_id) ON DELETE CASCADE` |
  | `label` | `text` | `NOT NULL` | `'Home'` | — |
  | `address_line_1` | `text` | `NOT NULL` | — | — |
  | `address_line_2` | `text` | `NULL` | `NULL` | — |
  | `city` | `text` | `NOT NULL` | — | — |
  | `state` | `text` | `NOT NULL` | — | — |
  | `postal_code` | `text` | `NOT NULL` | — | — |
  | `latitude` | `double precision` | `NOT NULL` | — | `CHECK (latitude BETWEEN -90 AND 90)` |
  | `longitude` | `double precision` | `NOT NULL` | — | `CHECK (longitude BETWEEN -180 AND 180)` |
  | `location` | `extensions.geography(Point, 4326)` | `NULL` | `GENERATED ALWAYS AS (extensions.ST_SetSRID(extensions.ST_MakePoint(longitude, latitude), 4326)::extensions.geography) STORED` | Spatial column |
  | `is_primary` | `boolean` | `NOT NULL` | `false` | — |
  | `created_at` | `timestamptz` | `NOT NULL` | `now()` | — |
- **Unique Constraints & Indexes:** `uq_parent_addresses_id_parent UNIQUE (id, parent_id)`; `idx_parent_addresses_parent (parent_id)`; `idx_parent_addresses_geo GIST (location)`
- **RLS & Actors:** `SELECT`: `parent_id = auth.uid()` or `is_admin()` (unlocked teachers read exclusively via `get_unlocked_parent_contact`); `INSERT`: `parent_id = auth.uid()` and `has_role('parent')`; `UPDATE`/`DELETE`: `parent_id = auth.uid()`.

#### Table 6: `public.parent_preferences` *(Final Fields Pending Business Approval)*
- **Columns:**
  | Column | Type | Nullability | Default | Key / Constraint |
  |---|---|---|---|---|
  | `parent_id` | `uuid` | `NOT NULL` | — | `PK`, `FK -> public.parent_profiles(user_id) ON DELETE CASCADE` |
  | `preferred_tutor_gender` | `text` | `NULL` | `NULL` | Domain values pending approval |
  | `preferred_mode` | `text` | `NULL` | `NULL` | `CHECK (preferred_mode IS NULL OR preferred_mode IN ('home','online','both'))` *(Pending Approval)* |
  | `preferred_language` | `text` | `NULL` | `NULL` | *(Pending Approval)* |
  | `max_distance_km` | `integer` | `NULL` | `NULL` | `CHECK (max_distance_km IS NULL OR max_distance_km > 0)` |
  | `updated_at` | `timestamptz` | `NOT NULL` | `now()` | — |
- **RLS & Actors:** `SELECT`: `parent_id = auth.uid()` or `is_admin()`; `INSERT`: `parent_id = auth.uid()` and `has_role('parent')`; `UPDATE`/`DELETE`: `parent_id = auth.uid()`.

---

### Domain C — Teacher Management (`0003`)

#### Table 7: `public.teacher_profiles`
- **Columns:**
  | Column | Type | Nullability | Default | Key / Constraint |
  |---|---|---|---|---|
  | `user_id` | `uuid` | `NOT NULL` | — | `PK`, `FK -> public.profiles(id) ON DELETE CASCADE` |
  | `headline` | `text` | `NULL` | `NULL` | — |
  | `bio` | `text` | `NULL` | `NULL` | — |
  | `verification_status` | `public.verification_status` | `NOT NULL` | `'unsubmitted'` | Protected by `trg_teacher_profiles_guard` |
  | `verified_at` | `timestamptz` | `NULL` | `NULL` | Protected by `trg_teacher_profiles_guard` |
  | `verified_by` | `uuid` | `NULL` | `NULL` | `FK -> public.profiles(id)`, Protected by guard |
  | `rejection_reason` | `text` | `NULL` | `NULL` | Protected by `trg_teacher_profiles_guard` |
  | `base_city` | `text` | `NULL` | `NULL` | — |
  | `base_latitude` | `double precision` | `NULL` | `NULL` | `CHECK (base_latitude IS NULL OR base_latitude BETWEEN -90 AND 90)` |
  | `base_longitude` | `double precision` | `NULL` | `NULL` | `CHECK (base_longitude IS NULL OR base_longitude BETWEEN -180 AND 180)` |
  | `base_location` | `extensions.geography(Point, 4326)` | `NULL` | `GENERATED ALWAYS AS (CASE WHEN base_latitude IS NOT NULL AND base_longitude IS NOT NULL THEN extensions.ST_SetSRID(extensions.ST_MakePoint(base_longitude, base_latitude), 4326)::extensions.geography ELSE NULL END) STORED` | Spatial column |
  | `service_radius_km` | `integer` | `NOT NULL` | `10` | `CHECK (service_radius_km > 0 AND service_radius_km <= 100)` |
  | `hourly_rate_min` | `numeric(10,2)` | `NULL` | `NULL` | `CHECK (hourly_rate_min IS NULL OR hourly_rate_min >= 0)` |
  | `hourly_rate_max` | `numeric(10,2)` | `NULL` | `NULL` | `CHECK (hourly_rate_max IS NULL OR hourly_rate_min IS NULL OR hourly_rate_max >= hourly_rate_min)` |
  | `is_accepting_students` | `boolean` | `NOT NULL` | `true` | — |
  | `created_at` | `timestamptz` | `NOT NULL` | `now()` | Protected by `trg_teacher_profiles_guard` |
  | `updated_at` | `timestamptz` | `NOT NULL` | `now()` | — |
- **Indexes:** `idx_teacher_profiles_verification (verification_status)`, `idx_teacher_profiles_city (base_city)`, `idx_teacher_profiles_geo GIST (base_location)`
- **Triggers:** `trg_teacher_profiles_guard` (`BEFORE UPDATE`, `42501` if non-`teachers.verify` modifies `user_id`, `verification_status`, `verified_at`, `verified_by`, `rejection_reason`, `created_at`)
- **RLS & Actors:** `SELECT`: `user_id = auth.uid()` or `is_admin()` or (`verification_status = 'approved'` and `current_user_is_active()`); `INSERT`: `user_id = auth.uid()` and `has_role('teacher')`; `UPDATE`: owner (guarded) or `has_admin_permission('teachers.verify')`; `DELETE`: `service_role` only.

#### Table 8: `public.teacher_qualifications`
- **Columns:** `id uuid PK DEFAULT gen_random_uuid()`, `teacher_id uuid NOT NULL FK -> teacher_profiles(user_id) ON DELETE CASCADE`, `degree text NOT NULL`, `institution text NOT NULL`, `graduation_year smallint NULL`, `certificate_path text NULL`, `created_at timestamptz NOT NULL DEFAULT now()`
- **Indexes:** `idx_teacher_qualifications_teacher (teacher_id)`
- **RLS & Actors:** `SELECT`: owner or `is_admin()` or approved teacher (`EXISTS` approved `teacher_profiles` and `current_user_is_active()`); `INSERT`/`UPDATE`/`DELETE`: `teacher_id = auth.uid()`.

#### Table 9: `public.teacher_experience`
- **Columns:** `id uuid PK DEFAULT gen_random_uuid()`, `teacher_id uuid NOT NULL FK -> teacher_profiles(user_id) ON DELETE CASCADE`, `organization text NOT NULL`, `role_title text NOT NULL`, `start_date date NOT NULL`, `end_date date NULL CHECK (end_date IS NULL OR end_date >= start_date)`, `description text NULL`, `created_at timestamptz NOT NULL DEFAULT now()`
- **Indexes:** `idx_teacher_experience_teacher (teacher_id)`
- **RLS & Actors:** Same as `teacher_qualifications`.

#### Table 10: `public.teacher_subjects`
- **Columns:** `id uuid PK DEFAULT gen_random_uuid()`, `teacher_id uuid NOT NULL FK -> teacher_profiles(user_id) ON DELETE CASCADE`, `subject_name text NOT NULL`, `grade_level text NOT NULL`, `board text NULL`
- **Unique Constraints & Indexes:** `uq_teacher_subject UNIQUE (teacher_id, lower(subject_name), lower(grade_level), COALESCE(lower(board), ''))`; `idx_teacher_subjects_lookup (subject_name, grade_level)`
- **RLS & Actors:** Same as `teacher_qualifications`.

#### Table 11: `public.teacher_availability`
- **Columns:** `id uuid PK DEFAULT gen_random_uuid()`, `teacher_id uuid NOT NULL FK -> teacher_profiles(user_id) ON DELETE CASCADE`, `day_of_week smallint NOT NULL CHECK (day_of_week BETWEEN 0 AND 6)`, `start_time time NOT NULL`, `end_time time NOT NULL CHECK (end_time > start_time)`
- **Indexes:** `idx_teacher_availability_teacher (teacher_id, day_of_week)`
- **RLS & Actors:** Same as `teacher_qualifications`.

#### Table 12: `public.teacher_documents`
- **Columns:** `id uuid PK DEFAULT gen_random_uuid()`, `teacher_id uuid NOT NULL FK -> teacher_profiles(user_id) ON DELETE CASCADE`, `document_type text NOT NULL`, `storage_bucket text NOT NULL`, `storage_path text NOT NULL UNIQUE`, `status public.verification_status NOT NULL DEFAULT 'pending'`, `reviewed_by uuid NULL FK -> profiles(id)`, `reviewed_at timestamptz NULL`, `review_notes text NULL`, `created_at timestamptz NOT NULL DEFAULT now()`
- **Indexes:** `idx_teacher_documents_teacher (teacher_id)`, `idx_teacher_documents_status (status)`
- **RLS & Actors:** `SELECT`: `teacher_id = auth.uid()` or `has_admin_permission('teachers.verify')`; `INSERT`: `teacher_id = auth.uid()` and `has_role('teacher')`; `UPDATE`: `has_admin_permission('teachers.verify')`; `DELETE`: `teacher_id = auth.uid()` and `status IN ('pending','rejected','resubmission_required')`.

---

### Domain D — Tuition Requirements (`0004`)

#### Table 13: `public.tuition_requirements`
- **Columns:** `id uuid PK DEFAULT gen_random_uuid()`, `parent_id uuid NOT NULL FK -> parent_profiles(user_id) ON DELETE CASCADE`, `address_id uuid NOT NULL FK -> parent_addresses(id)`, `student_grade text NOT NULL`, `board text NULL`, `budget_min numeric(10,2) NULL CHECK (budget_min IS NULL OR budget_min >= 0)`, `budget_max numeric(10,2) NULL CHECK (budget_max IS NULL OR budget_min IS NULL OR budget_max >= budget_min)`, `sessions_per_week smallint NULL CHECK (sessions_per_week IS NULL OR sessions_per_week BETWEEN 1 AND 14)`, `status public.requirement_status NOT NULL DEFAULT 'open'`, `notes text NULL`, `created_at timestamptz NOT NULL DEFAULT now()`, `updated_at timestamptz NOT NULL DEFAULT now()`
- **Composite FK & Unique:** `FOREIGN KEY (address_id, parent_id) REFERENCES public.parent_addresses(id, parent_id)`; `uq_tuition_req_id_parent UNIQUE (id, parent_id)`
- **Indexes:** `idx_tuition_req_parent (parent_id)`, `idx_tuition_req_status (status)`
- **RLS & Actors:** `SELECT`: `parent_id = auth.uid()` or `is_admin()` or (`status = 'open'` and `has_role('teacher')` and `current_user_is_active()`); `INSERT`: `parent_id = auth.uid()` and `has_role('parent')`; `UPDATE`: `parent_id = auth.uid()`; `DELETE`: `parent_id = auth.uid()` and `status = 'draft'`.

#### Table 14: `public.tuition_subjects`
- **Columns:** `id uuid PK DEFAULT gen_random_uuid()`, `requirement_id uuid NOT NULL FK -> tuition_requirements(id) ON DELETE CASCADE`, `subject_name text NOT NULL`
- **Unique Index:** `uq_tuition_subject UNIQUE (requirement_id, lower(subject_name))`
- **RLS & Actors:** `SELECT`: same visibility as parent `tuition_requirements`; `INSERT`/`UPDATE`/`DELETE`: requirement owner (`parent_id = auth.uid()`).

#### Table 15: `public.tuition_preferences` *(Final Fields Pending Business Approval)*
- **Columns:** `requirement_id uuid PK FK -> tuition_requirements(id) ON DELETE CASCADE`, `preferred_gender text NULL`, `preferred_days smallint[] NULL`, `preferred_time_slot text NULL`, `mode text NULL CHECK (mode IS NULL OR mode IN ('home','online','both'))`, `preferred_language text NULL` *(Pending Approval)*
- **RLS & Actors:** Same as `tuition_subjects`.

---

### Domain E — Matching & Unlocks (`0004` & `0005`)

#### Table 16: `public.matches` (`0004`)
- **Columns:** `id uuid PK DEFAULT gen_random_uuid()`, `requirement_id uuid NOT NULL`, `parent_id uuid NOT NULL FK -> parent_profiles(user_id)`, `teacher_id uuid NOT NULL FK -> teacher_profiles(user_id)`, `status public.match_status NOT NULL DEFAULT 'proposed'`, `match_score numeric(5,2) NULL`, `initiated_by uuid NULL FK -> profiles(id)`, `created_at timestamptz NOT NULL DEFAULT now()`, `updated_at timestamptz NOT NULL DEFAULT now()`
- **Composite FK, Checks & Uniques:** `FOREIGN KEY (requirement_id, parent_id) REFERENCES public.tuition_requirements(id, parent_id)`; `CHECK (parent_id <> teacher_id)`; `uq_matches_req_teacher UNIQUE (requirement_id, teacher_id)`; `uq_matches_id_teacher UNIQUE (id, teacher_id)`
- **Indexes:** `idx_matches_parent (parent_id, status)`, `idx_matches_teacher (teacher_id, status)`
- **Triggers:** `trg_matches_validate_transition` (`BEFORE UPDATE OF status`), `trg_matches_log_status_history` (`AFTER INSERT OR UPDATE OF status`)
- **RLS & Actors:** `SELECT`: `parent_id = auth.uid()` or `teacher_id = auth.uid()` or `is_admin()`; `INSERT`: `service_role` or `has_admin_permission('matching.manage')`; `UPDATE`: `has_admin_permission('matching.manage')` or controlled via `transition_match_status(...)`; `DELETE`: `service_role` only.

#### Table 17: `public.match_status_history` (`0004`)
- **Columns:** `id uuid PK DEFAULT gen_random_uuid()`, `match_id uuid NOT NULL FK -> matches(id) ON DELETE CASCADE`, `from_status public.match_status NULL`, `to_status public.match_status NOT NULL`, `changed_by uuid NULL FK -> profiles(id)`, `reason text NULL`, `created_at timestamptz NOT NULL DEFAULT now()`
- **Indexes:** `idx_match_history_match (match_id, created_at DESC)`
- **Triggers:** `trg_match_status_history_immutable` (`BEFORE UPDATE OR DELETE`, raises `42501`)
- **RLS & Actors:** `SELECT`: match participant (`parent_id = auth.uid()` or `teacher_id = auth.uid()`) or `is_admin()`; `INSERT`: trigger / `service_role` only; `UPDATE`/`DELETE`: **DENY ALL**.

#### Table 18: `public.teacher_unlocks` (`0005`)
- **Columns:** `id uuid PK DEFAULT gen_random_uuid()`, `match_id uuid NOT NULL UNIQUE`, `teacher_id uuid NOT NULL`, `payment_order_id uuid NOT NULL UNIQUE`, `purpose text NOT NULL DEFAULT 'contact_unlock' CHECK (purpose = 'contact_unlock')`, `unlocked_at timestamptz NOT NULL DEFAULT now()`
- **Composite FKs:** `FOREIGN KEY (match_id, teacher_id) REFERENCES public.matches(id, teacher_id)`; `FOREIGN KEY (payment_order_id, teacher_id, purpose) REFERENCES public.payment_orders(id, user_id, purpose)`
- **Triggers:** `trg_teacher_unlocks_verify_captured` (`BEFORE INSERT`, `23514`), `trg_teacher_unlocks_immutable` (`BEFORE UPDATE OR DELETE`, `42501`)
- **RLS & Actors:** `SELECT`: `teacher_id = auth.uid()` or match `parent_id = auth.uid()` or `is_admin()`; `INSERT`: `service_role` only (via `process_razorpay_capture_webhook`); `UPDATE`/`DELETE`: **DENY ALL**.

---

### Domain F — Payments, Webhooks & Refunds (`0005`)

#### Table 19: `public.payment_orders`
- **Columns:** `id uuid PK DEFAULT gen_random_uuid()`, `user_id uuid NOT NULL FK -> profiles(id)`, `match_id uuid NOT NULL FK -> matches(id)`, `purpose text NOT NULL CHECK (purpose = 'contact_unlock')`, `client_idempotency_key text NOT NULL`, `amount_minor bigint NOT NULL CHECK (amount_minor > 0)`, `currency text NOT NULL DEFAULT 'INR' CHECK (currency = 'INR')`, `gateway text NOT NULL DEFAULT 'razorpay' CHECK (gateway = 'razorpay')`, `gateway_order_id text UNIQUE NULL`, `status public.payment_status NOT NULL DEFAULT 'created'`, `expires_at timestamptz NOT NULL DEFAULT (now() + interval '30 minutes')`, `created_at timestamptz NOT NULL DEFAULT now()`, `updated_at timestamptz NOT NULL DEFAULT now()`
- **Unique Constraints & Indexes:** `uq_payment_orders_idempotency UNIQUE (user_id, match_id, purpose, client_idempotency_key)`; `uq_payment_orders_id_user_purpose UNIQUE (id, user_id, purpose)`; `uq_payment_orders_active_match UNIQUE (match_id, purpose) WHERE status IN ('created','pending','authorized')`; `uq_payment_orders_captured_match UNIQUE (match_id, purpose) WHERE status = 'captured'`; `idx_payment_orders_user (user_id, created_at DESC)`
- **RLS & Actors:** `SELECT`: `user_id = auth.uid()` or `has_admin_permission('payments.read')`; `INSERT`/`UPDATE`: `service_role` only; `DELETE`: **DENY ALL**.

#### Table 20: `public.payment_transactions`
- **Columns:** `id uuid PK DEFAULT gen_random_uuid()`, `order_id uuid NOT NULL FK -> payment_orders(id)`, `gateway_payment_id text UNIQUE NOT NULL`, `amount_minor bigint NOT NULL CHECK (amount_minor > 0)`, `status public.payment_status NOT NULL`, `raw_metadata jsonb NOT NULL DEFAULT '{}'::jsonb`, `created_at timestamptz NOT NULL DEFAULT now()`
- **Indexes:** `idx_payment_tx_order (order_id)`
- **RLS & Actors:** `SELECT`: order owner (`payment_orders.user_id = auth.uid()`) or `has_admin_permission('payments.read')`; `INSERT`: `service_role` only; `UPDATE`/`DELETE`: **DENY ALL**.

#### Table 21: `public.refunds`
- **Columns:** `id uuid PK DEFAULT gen_random_uuid()`, `transaction_id uuid NOT NULL FK -> payment_transactions(id)`, `requested_by uuid NOT NULL FK -> profiles(id)`, `approved_by uuid NULL FK -> profiles(id)`, `amount_minor bigint NOT NULL CHECK (amount_minor > 0)`, `reason text NOT NULL`, `gateway_refund_id text UNIQUE NULL`, `status public.refund_status NOT NULL DEFAULT 'requested'`, `created_at timestamptz NOT NULL DEFAULT now()`, `updated_at timestamptz NOT NULL DEFAULT now()`
- **Unique Index:** `uq_refunds_active_tx UNIQUE (transaction_id) WHERE status IN ('requested','processing')`
- **Triggers:** `trg_refunds_validate_total` (`BEFORE INSERT OR UPDATE`: `transaction_id` immutable `23514`, locks `payment_transactions` `FOR UPDATE`, requires `status = 'captured'`, checks `SUM(requested+processing+succeeded)` excluding `OLD.id` on `UPDATE`)
- **RLS & Actors:** `SELECT`: order owner or `has_admin_permission('payments.refund')`; `INSERT`/`UPDATE`: `service_role` only (`process-refund` after `payments.refund` permission check); `DELETE`: **DENY ALL**.

#### Table 22: `public.payment_webhooks`
- **Columns:** `id uuid PK DEFAULT gen_random_uuid()`, `gateway text NOT NULL DEFAULT 'razorpay'`, `event_id text NOT NULL`, `event_type text NOT NULL`, `payload jsonb NOT NULL`, `status text NOT NULL DEFAULT 'received' CHECK (status IN ('received','processed','failed'))`, `error_message text NULL`, `attempts integer NOT NULL DEFAULT 1 CHECK (attempts >= 1)`, `processed_at timestamptz NULL`, `created_at timestamptz NOT NULL DEFAULT now()`
- **Unique Constraint:** `uq_payment_webhook UNIQUE (gateway, event_id)`
- **RLS & Actors:** `authenticated` / `anon` privileges: **NONE** (`DENY ALL`); `service_role` only.

---

### Domain G — Communication (`0006`)

#### Table 23: `public.conversations`
- **Columns:** `id uuid PK DEFAULT gen_random_uuid()`, `match_id uuid UNIQUE NULL FK -> matches(id)`, `created_at timestamptz NOT NULL DEFAULT now()`, `last_message_at timestamptz NULL`
- **RLS & Actors:** `SELECT`: `is_conversation_participant(id)` or `is_admin()`; `INSERT`/`UPDATE`: `service_role` only; `DELETE`: **DENY ALL**.

#### Table 24: `public.conversation_participants`
- **Columns:** `conversation_id uuid NOT NULL FK -> conversations(id) ON DELETE CASCADE`, `user_id uuid NOT NULL FK -> profiles(id) ON DELETE CASCADE`, `last_read_at timestamptz NULL`, `joined_at timestamptz NOT NULL DEFAULT now()`
- **PK:** `(conversation_id, user_id)`
- **Triggers:** `trg_conversation_participants_guard` (`BEFORE UPDATE`: rejects changes to `conversation_id`, `user_id`, `joined_at` with `42501`)
- **RLS & Actors:** `SELECT`: `is_conversation_participant(conversation_id)` or `is_admin()`; `INSERT`: `service_role` only; `UPDATE`: `GRANT UPDATE (last_read_at)` + `user_id = auth.uid()` + guard trigger; `DELETE`: **DENY ALL**.

#### Table 25: `public.messages`
- **Columns:** `id uuid PK DEFAULT gen_random_uuid()`, `conversation_id uuid NOT NULL FK -> conversations(id) ON DELETE CASCADE`, `sender_id uuid NOT NULL FK -> profiles(id)`, `body text NOT NULL CHECK (length(trim(body)) > 0)`, `created_at timestamptz NOT NULL DEFAULT now()`
- **Indexes:** `idx_messages_conv_time (conversation_id, created_at DESC)`
- **RLS & Actors:** `SELECT`: `is_conversation_participant(conversation_id)` or `is_admin()`; `INSERT`: `sender_id = auth.uid()` and `is_conversation_participant(conversation_id)` and `current_user_is_active()`; `UPDATE`/`DELETE`: **DENY ALL**.

#### Table 26: `public.notifications`
- **Columns:** `id uuid PK DEFAULT gen_random_uuid()`, `user_id uuid NOT NULL FK -> profiles(id) ON DELETE CASCADE`, `type text NOT NULL`, `title text NOT NULL`, `body text NOT NULL`, `data jsonb NOT NULL DEFAULT '{}'::jsonb`, `read_at timestamptz NULL`, `created_at timestamptz NOT NULL DEFAULT now()`
- **Indexes:** `idx_notifications_user_unread (user_id, created_at DESC) WHERE read_at IS NULL`
- **Triggers:** `trg_notifications_guard` (`BEFORE UPDATE`: rejects changes to `id`, `user_id`, `type`, `title`, `body`, `data`, `created_at` with `42501`)
- **RLS & Actors:** `SELECT`: `user_id = auth.uid()`; `INSERT`: `service_role` / Trigger; `UPDATE`: `GRANT UPDATE (read_at)` + `user_id = auth.uid()` + guard trigger; `DELETE`: `user_id = auth.uid()`.

---

### Domain H — Platform Management (`0006`)

#### Table 27: `public.support_tickets`
- **Columns:** `id uuid PK DEFAULT gen_random_uuid()`, `user_id uuid NOT NULL FK -> profiles(id)`, `assigned_admin_id uuid NULL FK -> profiles(id)`, `subject text NOT NULL`, `description text NOT NULL`, `status public.ticket_status NOT NULL DEFAULT 'open'`, `priority text NOT NULL DEFAULT 'normal'`, `created_at timestamptz NOT NULL DEFAULT now()`, `updated_at timestamptz NOT NULL DEFAULT now()`
- **RLS & Actors:** `SELECT`: `user_id = auth.uid()` or `has_admin_permission('support.manage')`; `INSERT`: `user_id = auth.uid()`; `UPDATE`: `has_admin_permission('support.manage')`; `DELETE`: **DENY ALL**.

#### Table 28: `public.reviews` *(Moderation & Eligibility Pending Business Approval)*
- **Columns:** `id uuid PK DEFAULT gen_random_uuid()`, `match_id uuid NOT NULL UNIQUE FK -> matches(id)`, `reviewer_id uuid NOT NULL FK -> profiles(id)`, `reviewee_id uuid NOT NULL FK -> profiles(id)`, `rating smallint NOT NULL CHECK (rating BETWEEN 1 AND 5)`, `comment text NULL`, `is_published boolean NOT NULL DEFAULT true`, `created_at timestamptz NOT NULL DEFAULT now()`
- **Table Check Constraints:** `CHECK (reviewer_id <> reviewee_id)`
- **RLS & Actors:** `SELECT`: `is_published = true` or `reviewer_id = auth.uid()` or `is_admin()`; `INSERT`: `reviewer_id = auth.uid()` and verified match participant *(exact `active`/`completed` match-status rule pending approval)*; `UPDATE`: `has_admin_permission('reviews.moderate')`; `DELETE`: `has_role('super_admin')`.

#### Table 29: `public.admin_audit_logs`
- **Columns:** `id uuid PK DEFAULT gen_random_uuid()`, `actor_id uuid NOT NULL FK -> profiles(id)`, `action text NOT NULL`, `target_table text NOT NULL`, `target_id text NOT NULL`, `metadata jsonb NOT NULL DEFAULT '{}'::jsonb`, `created_at timestamptz NOT NULL DEFAULT now()`
- **Indexes:** `idx_audit_logs_actor (actor_id, created_at DESC)`, `idx_audit_logs_target (target_table, target_id)`
- **Triggers:** `trg_admin_audit_logs_immutable` (`BEFORE UPDATE OR DELETE`, raises `42501`)
- **RLS & Actors:** `SELECT`: `is_admin()`; `INSERT`: `service_role` / `trg_audit_sensitive_role_change`; `UPDATE`/`DELETE`: **DENY ALL** (enforced by both RLS and trigger).

---

## 4. Formal RPC & Trigger Specifications (`SECURITY DEFINER`)

All `SECURITY DEFINER` functions in `public` are owned by `postgres`, declare `SET search_path = ''`, and schema-qualify every object (`public.*`, `auth.*`, `pg_catalog.*`, `extensions.*`).

1. **`public.list_approved_teachers(p_subject text DEFAULT NULL, p_grade_level text DEFAULT NULL, p_city text DEFAULT NULL, p_limit integer DEFAULT 20, p_offset integer DEFAULT 0)`** (`0003`)
   - **Returns:** `TABLE (teacher_id uuid, full_name text, avatar_path text, headline text, bio text, base_city text, service_radius_km integer, hourly_rate_min numeric(10,2), hourly_rate_max numeric(10,2), is_accepting_students boolean, subjects jsonb)`
   - **Authorization:** `auth.uid() IS NOT NULL` (`42501`) and `public.current_user_is_active()` (`42501`). Excludes `email`, `phone`, `rejection_reason`, `verified_by`.
   - **Validation:** `p_limit BETWEEN 1 AND 50` and `p_offset >= 0` (`22023`). Filters `tp.verification_status = 'approved' AND p.status = 'active' AND tp.is_accepting_students = true`.
   - **Grants:** `REVOKE ALL FROM PUBLIC, anon; GRANT EXECUTE ... TO authenticated, service_role;`

2. **`public.is_contact_unlocked(p_match_id uuid)`** (`0005`)
   - **Returns:** `boolean` (`STABLE`).
   - **Authorization & Logic:** Returns `false` if `auth.uid() IS NULL` or `NOT public.current_user_is_active()`; otherwise returns `EXISTS (SELECT 1 FROM public.teacher_unlocks tu JOIN public.matches m ON m.id = tu.match_id WHERE tu.match_id = p_match_id AND (m.teacher_id = auth.uid() OR m.parent_id = auth.uid()))`.
   - **Validation:** Returns `false` if `p_match_id IS NULL`.
   - **Grants:** `REVOKE ALL FROM PUBLIC, anon; GRANT EXECUTE ... TO authenticated, service_role;`

3. **`public.get_unlocked_parent_contact(p_match_id uuid)`** (`0005`)
   - **Returns:** `TABLE (match_id uuid, parent_id uuid, parent_full_name text, parent_phone text, parent_email text, address_line_1 text, address_line_2 text, city text, state text, postal_code text, latitude double precision, longitude double precision)`
   - **Authorization:** `auth.uid() IS NOT NULL` (`42501`), `public.current_user_is_active()` (`42501`), `matches.teacher_id = auth.uid()` (`42501`), and `EXISTS (SELECT 1 FROM public.teacher_unlocks WHERE match_id = p_match_id AND teacher_id = auth.uid())` (`42501`).
   - **Validation:** `p_match_id IS NOT NULL` (`22023`).
   - **Grants:** `REVOKE ALL FROM PUBLIC, anon; GRANT EXECUTE ... TO authenticated, service_role;`

4. **`public.transition_match_status(p_match_id uuid, p_to_status public.match_status, p_reason text DEFAULT NULL)`** (`0004`)
   - **Returns:** `public.matches`
   - **Authorization:** `auth.uid() IS NOT NULL` and `public.current_user_is_active()` (`42501`); locks `public.matches` `FOR UPDATE`; blocks `'contact_unlocked'` for non-`service_role` (`42501`); enforces participant or `has_admin_permission('matching.manage')` rules per `BUSINESS_DECISIONS_PENDING_V1.6.md` §3 (exact initiation workflow pending approval; fails closed to `matching.manage` / verified participant bounds).
   - **Validation & State Machine (`trg_matches_validate_transition`):** Terminal states (`'rejected'`, `'cancelled'`, `'completed'`) cannot transition (`23514`); `'contact_unlocked'` requires existing `teacher_unlocks` row (`23514`).
   - **Grants:** `REVOKE ALL FROM PUBLIC, anon; GRANT EXECUTE ... TO authenticated, service_role;`

5. **Match History Triggers (`0004`):**
   - `public.trg_matches_log_status_history()` (`AFTER INSERT OR UPDATE OF status ON public.matches`): records `(match_id, from_status, to_status, changed_by, reason)` into `public.match_status_history`.
   - `public.trg_match_status_history_immutable()` (`BEFORE UPDATE OR DELETE ON public.match_status_history`): raises `42501`.

6. **Audit & Bootstrap Triggers (`0006`):**
   - `public.trg_audit_sensitive_role_change()` (`AFTER INSERT OR UPDATE OR DELETE` on `user_roles` and `admin_permissions`): writes to `admin_audit_logs` with `actor_id = COALESCE(auth.uid(), NEW.granted_by, OLD.granted_by, NEW.user_id, OLD.user_id)` and `metadata` marking `'system_bootstrap': true` when `auth.uid() IS NULL` (resolves `C-06`).
   - `public.trg_admin_audit_logs_immutable()` (`BEFORE UPDATE OR DELETE` on `admin_audit_logs`): raises `42501`.
