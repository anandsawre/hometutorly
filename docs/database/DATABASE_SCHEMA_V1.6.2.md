# Home Tutorly — Authoritative PostgreSQL Database Schema (V1.6.2)

> **Status:** V1.6.2 Final Pre-Migration Specification — **No SQL Migrations Created or Executed**  
> **PostgreSQL Target vs. Config:** Target Engine is **Supabase PostgreSQL 17** (`17.12.0.009` per [SUPABASE_SETUP_V1.1.md](file:///f:/Home%20Tutorly/docs/development/SUPABASE_SETUP_V1.1.md) §1); [supabase/config.toml](file:///f:/Home%20Tutorly/supabase/config.toml) currently configures `major_version = 15` and **must be updated to `17`** before `supabase start` (**Runtime Version: Unverified**).  
> **Authoritative Public Table Count:** **30 tables** (zero partitioned tables; `user_devices` deferred to post-V1.6.2 `0008`).  
> **Cross-References:** [RLS_SECURITY_MATRIX_V1.6.2.md](file:///f:/Home%20Tutorly/docs/security/RLS_SECURITY_MATRIX_V1.6.2.md) | [RAZORPAY_PAYMENT_FLOW_V1.6.2.md](file:///f:/Home%20Tutorly/docs/payments/RAZORPAY_PAYMENT_FLOW_V1.6.2.md) | [DATABASE_SECURITY_TEST_PLAN_V1.6.2.md](file:///f:/Home%20Tutorly/docs/testing/DATABASE_SECURITY_TEST_PLAN_V1.6.2.md) | [BUSINESS_DECISIONS_PENDING_V1.6.2.md](file:///f:/Home%20Tutorly/docs/audit/BUSINESS_DECISIONS_PENDING_V1.6.2.md) | [FLUTTER_DATABASE_ALIGNMENT_V1.6.2.md](file:///f:/Home%20Tutorly/docs/audit/FLUTTER_DATABASE_ALIGNMENT_V1.6.2.md) | [DATABASE_SPECIFICATION_CHANGELOG_V1.6.2.md](file:///f:/Home%20Tutorly/docs/audit/DATABASE_SPECIFICATION_CHANGELOG_V1.6.2.md)

---

## 1. Authoritative Migration Dependency Order (`0001`–`0007` — Zero Forward References)

Verified in V1.6.2 so every table, constraint, trigger, RPC, and RLS policy references only objects already created in the same or an earlier migration:

1. **`0001_extensions_and_enums.sql`** — `pgcrypto` (`extensions`), `postgis` (`extensions`), `pgtap` (dev/test), and all 8 `public` enums.
2. **`0002_identity_and_roles.sql`** — `public` schema revokes + `ALTER DEFAULT PRIVILEGES`, `profiles`, `user_roles`, `admin_permissions`, `system_settings`, RLS helpers (`current_user_is_active`, `has_role`, `is_admin`, `has_admin_permission`), `handle_new_user()`, `trg_profiles_guard()`, `trg_system_settings_validate_pricing()`.
3. **`0003_parent_and_teacher_domains.sql`** — `parent_profiles`, `parent_addresses`, `parent_preferences`, `teacher_profiles`, `teacher_qualifications`, `teacher_experience`, `teacher_subjects`, `teacher_availability`, `teacher_documents`, `trg_teacher_profiles_guard()`, `list_approved_teachers(...)`.
4. **`0004_requirements_and_matching.sql`** — `tuition_requirements`, `tuition_subjects`, `tuition_preferences`, `matches`, `match_status_history`, `trg_matches_validate_transition()` (terminal-state lock only; unlock check deferred to `0005`), `trg_matches_log_status_history()`, `trg_match_status_history_immutable()`, `transition_match_status(...)`.
5. **`0005_payments_and_unlocks.sql`** — `payment_orders`, `payment_transactions`, `refunds`, `payment_webhooks`, `teacher_unlocks`, `trg_matches_verify_unlock()` (attached to `matches` after `teacher_unlocks` exists), `trg_teacher_unlocks_verify_captured()`, `trg_teacher_unlocks_immutable()`, `trg_refunds_validate_total()`, `process_razorpay_capture_webhook(...)`, `is_contact_unlocked(uuid)`, `get_unlocked_parent_contact(uuid)`.
6. **`0006_communication_and_platform.sql`** — `conversations`, `conversation_participants`, `messages`, `notifications`, `support_tickets`, `reviews`, `admin_audit_logs`, `is_conversation_participant(uuid)`, `trg_conversation_participants_guard()`, `trg_notifications_guard()`, `trg_audit_sensitive_role_change()` (attaches to `0002`), `trg_payment_late_capture_audit()` (attaches to `0005` `payment_transactions` after `admin_audit_logs` exists), `trg_admin_audit_logs_immutable()`.
7. **`0007_storage_buckets_and_policies.sql`** — 4 private buckets (`profile-avatars`, `teacher-documents`, `qualification-certificates`, `support-attachments`) and `storage.objects` RLS policies (subject to PG 17 `owner`/`owner_id` runtime check).

*(Explicit Deferral: `user_devices` FCM token table is deferred to post-V1.6.2 `0008_user_devices.sql` until FCM integration begins, keeping the authoritative core at 30 tables.)*

---

## 2. Extensions & Shared PostgreSQL Enums (`0001`)

- **Extensions:** `pgcrypto` (`extensions`), `postgis` (`extensions`), `pgtap` (dev/test).
- **Enums (`public`):**
  - `public.app_role`: `'parent' | 'teacher' | 'admin' | 'super_admin'`
  - `public.account_status`: `'active' | 'suspended' | 'pending_verification' | 'deactivated'`
  - `public.verification_status`: `'unsubmitted' | 'pending' | 'approved' | 'rejected' | 'resubmission_required'`
  - `public.requirement_status`: `'draft' | 'open' | 'matched' | 'paused' | 'closed'`
  - `public.match_status`: `'proposed' | 'parent_interested' | 'teacher_accepted' | 'contact_unlocked' | 'active' | 'rejected' | 'cancelled' | 'completed'`
  - `public.payment_status`: `'created' | 'pending' | 'authorized' | 'captured' | 'failed' | 'refunded' | 'partially_refunded'`
  - `public.refund_status`: `'requested' | 'processing' | 'succeeded' | 'failed'`
  - `public.ticket_status`: `'open' | 'in_progress' | 'waiting_on_user' | 'resolved' | 'closed'`

---

## 3. Complete Self-Contained 30-Table `public` Specification

### Domain A — Identity, Roles & Settings (`0002`)

1. **`public.profiles`**
   - `id uuid NOT NULL PK FK -> auth.users(id) ON DELETE CASCADE`
   - `email text NULL UNIQUE`, `phone text NULL UNIQUE` (`CHECK (email IS NOT NULL OR phone IS NOT NULL)`)
   - `full_name text NOT NULL DEFAULT ''`, `avatar_path text NULL`
   - `status public.account_status NOT NULL DEFAULT 'active'`
   - `active_user_role public.app_role NULL CHECK (active_user_role IS NULL OR active_user_role IN ('parent','teacher'))`
   - `created_at timestamptz NOT NULL DEFAULT now()`, `updated_at timestamptz NOT NULL DEFAULT now()`
   - Indexes: `idx_profiles_status (status)`, `idx_profiles_phone (phone)`
   - Triggers: `trg_profiles_updated_at`, `trg_profiles_guard`
   - Actors: `SELECT`: owner / `is_admin()`; `INSERT`: `handle_new_user()` / `service_role`; `UPDATE`: owner (guarded) / `users.manage`; `DELETE`: `service_role`.

2. **`public.user_roles`**
   - `id uuid NOT NULL PK DEFAULT gen_random_uuid()`
   - `user_id uuid NOT NULL FK -> public.profiles(id) ON DELETE CASCADE`
   - `role public.app_role NOT NULL`
   - `granted_by uuid NULL FK -> public.profiles(id)`, `granted_at timestamptz NOT NULL DEFAULT now()`, `revoked_at timestamptz NULL`
   - Unique/Indexes: `uq_user_roles_active UNIQUE (user_id, role) WHERE revoked_at IS NULL`, `idx_user_roles_user_id`, `idx_user_roles_role`
   - Trigger (`0006`): `trg_audit_sensitive_role_change`
   - Actors: `SELECT`: owner / `is_admin()`; `INSERT`/`UPDATE`/`DELETE`: `has_role('super_admin')` / `service_role`.

3. **`public.admin_permissions`**
   - `id uuid NOT NULL PK DEFAULT gen_random_uuid()`
   - `user_id uuid NOT NULL FK -> public.profiles(id) ON DELETE CASCADE`
   - `permission_key text NOT NULL CHECK (permission_key IN ('users.manage','teachers.verify','matching.manage','payments.read','payments.refund','support.manage','reviews.moderate'))` *(expansion `PENDING APPROVAL: C-06`)*
   - `granted_by uuid NULL FK -> public.profiles(id)`, `created_at timestamptz NOT NULL DEFAULT now()`
   - Unique/Indexes: `uq_admin_permissions UNIQUE (user_id, permission_key)`, `idx_admin_permissions_user_id`
   - Trigger (`0006`): `trg_audit_sensitive_role_change`
   - Actors: `SELECT`: owner / `has_role('super_admin')`; `INSERT`/`UPDATE`/`DELETE`: `has_role('super_admin')` / `service_role`.

4. **`public.system_settings`** *(in `0002`)*
   - `key text NOT NULL PK`, `value jsonb NOT NULL`, `description text NULL`, `updated_by uuid NULL FK -> public.profiles(id)`, `updated_at timestamptz NOT NULL DEFAULT now()`
   - Trigger: `trg_system_settings_validate_pricing` (`key = 'contact_unlock_pricing'` requires `currency = 'INR'` and positive numeric `amount_minor`, else `23514`)
   - Actors: `SELECT`: `is_admin()`; `INSERT`/`UPDATE`/`DELETE`: `has_role('super_admin')` / `service_role`.

### Domain B — Parent Management (`0003`)

5. **`public.parent_profiles`**
   - `user_id uuid NOT NULL PK FK -> public.profiles(id) ON DELETE CASCADE`, `guardian_relation text NULL`, `emergency_contact_phone text NULL`, `created_at timestamptz NOT NULL DEFAULT now()`, `updated_at timestamptz NOT NULL DEFAULT now()`
   - Actors: `SELECT`: owner / `is_admin()`; `INSERT`: owner + `has_role('parent')`; `UPDATE`: owner + `current_user_is_active()`; `DELETE`: `service_role`.

6. **`public.parent_addresses`**
   - `id uuid NOT NULL PK DEFAULT gen_random_uuid()`, `parent_id uuid NOT NULL FK -> public.parent_profiles(user_id) ON DELETE CASCADE`, `label text NOT NULL DEFAULT 'Home'`, `address_line_1 text NOT NULL`, `address_line_2 text NULL`, `city text NOT NULL`, `state text NOT NULL`, `postal_code text NOT NULL`, `latitude double precision NOT NULL CHECK (latitude BETWEEN -90 AND 90)`, `longitude double precision NOT NULL CHECK (longitude BETWEEN -180 AND 180)`, `location extensions.geography(Point,4326) GENERATED ALWAYS AS (extensions.ST_SetSRID(extensions.ST_MakePoint(longitude, latitude), 4326)::extensions.geography) STORED`, `is_primary boolean NOT NULL DEFAULT false`, `created_at timestamptz NOT NULL DEFAULT now()`
   - Unique/Indexes: `uq_parent_addresses_id_parent UNIQUE (id, parent_id)`, `idx_parent_addresses_parent (parent_id)`, `idx_parent_addresses_geo GIST (location)`
   - Actors: `SELECT`: owner / `is_admin()` (unlocked teachers read via `get_unlocked_parent_contact` only); `INSERT`: owner + `has_role('parent')`; `UPDATE`/`DELETE`: owner.

7. **`public.parent_preferences`** *(`PENDING APPROVAL: C-04`)*
   - `parent_id uuid NOT NULL PK FK -> public.parent_profiles(user_id) ON DELETE CASCADE`, `preferred_tutor_gender text NULL`, `preferred_mode text NULL CHECK (preferred_mode IS NULL OR preferred_mode IN ('home','online','both'))`, `preferred_language text NULL`, `max_distance_km integer NULL CHECK (max_distance_km IS NULL OR max_distance_km > 0)`, `updated_at timestamptz NOT NULL DEFAULT now()`
   - Actors: `SELECT`: owner / `is_admin()`; `INSERT`: owner + `has_role('parent')`; `UPDATE`/`DELETE`: owner.

### Domain C — Teacher Management (`0003`)

8. **`public.teacher_profiles`**
   - `user_id uuid NOT NULL PK FK -> public.profiles(id) ON DELETE CASCADE`, `headline text NULL`, `bio text NULL`, `verification_status public.verification_status NOT NULL DEFAULT 'unsubmitted'`, `verified_at timestamptz NULL`, `verified_by uuid NULL FK -> public.profiles(id)`, `rejection_reason text NULL`, `base_city text NULL`, `base_latitude double precision NULL CHECK (base_latitude IS NULL OR base_latitude BETWEEN -90 AND 90)`, `base_longitude double precision NULL CHECK (base_longitude IS NULL OR base_longitude BETWEEN -180 AND 180)`, `base_location extensions.geography(Point,4326) GENERATED ALWAYS AS (CASE WHEN base_latitude IS NOT NULL AND base_longitude IS NOT NULL THEN extensions.ST_SetSRID(extensions.ST_MakePoint(base_longitude, base_latitude), 4326)::extensions.geography ELSE NULL END) STORED`, `service_radius_km integer NOT NULL DEFAULT 10 CHECK (service_radius_km > 0 AND service_radius_km <= 100)`, `hourly_rate_min numeric(10,2) NULL CHECK (hourly_rate_min IS NULL OR hourly_rate_min >= 0)`, `hourly_rate_max numeric(10,2) NULL CHECK (hourly_rate_max IS NULL OR hourly_rate_min IS NULL OR hourly_rate_max >= hourly_rate_min)`, `is_accepting_students boolean NOT NULL DEFAULT true`, `created_at timestamptz NOT NULL DEFAULT now()`, `updated_at timestamptz NOT NULL DEFAULT now()`
   - Indexes: `idx_teacher_profiles_verification`, `idx_teacher_profiles_city`, `idx_teacher_profiles_geo GIST`
   - Trigger: `trg_teacher_profiles_guard`
   - Actors: `SELECT`: owner / `is_admin()` / (`verification_status='approved'` AND `current_user_is_active()`); `INSERT`: owner + `has_role('teacher')`; `UPDATE`: owner (guarded) / `teachers.verify`; `DELETE`: `service_role`.

9. **`public.teacher_qualifications`**: `id uuid PK DEFAULT gen_random_uuid()`, `teacher_id uuid NOT NULL FK -> teacher_profiles(user_id) ON DELETE CASCADE`, `degree text NOT NULL`, `institution text NOT NULL`, `graduation_year smallint NULL`, `certificate_path text NULL`, `created_at timestamptz NOT NULL DEFAULT now()`. Index: `idx_teacher_qualifications_teacher`.
10. **`public.teacher_experience`**: `id uuid PK DEFAULT gen_random_uuid()`, `teacher_id uuid NOT NULL FK -> teacher_profiles(user_id) ON DELETE CASCADE`, `organization text NOT NULL`, `role_title text NOT NULL`, `start_date date NOT NULL`, `end_date date NULL CHECK (end_date IS NULL OR end_date >= start_date)`, `description text NULL`, `created_at timestamptz NOT NULL DEFAULT now()`. Index: `idx_teacher_experience_teacher`.
11. **`public.teacher_subjects`**: `id uuid PK DEFAULT gen_random_uuid()`, `teacher_id uuid NOT NULL FK -> teacher_profiles(user_id) ON DELETE CASCADE`, `subject_name text NOT NULL`, `grade_level text NOT NULL`, `board text NULL`. Unique/Index: `uq_teacher_subject UNIQUE (teacher_id, lower(subject_name), lower(grade_level), COALESCE(lower(board),''))`, `idx_teacher_subjects_lookup`.
12. **`public.teacher_availability`**: `id uuid PK DEFAULT gen_random_uuid()`, `teacher_id uuid NOT NULL FK -> teacher_profiles(user_id) ON DELETE CASCADE`, `day_of_week smallint NOT NULL CHECK (day_of_week BETWEEN 0 AND 6)`, `start_time time NOT NULL`, `end_time time NOT NULL CHECK (end_time > start_time)`. Index: `idx_teacher_availability_teacher`.
13. **`public.teacher_documents`**: `id uuid PK DEFAULT gen_random_uuid()`, `teacher_id uuid NOT NULL FK -> teacher_profiles(user_id) ON DELETE CASCADE`, `document_type text NOT NULL`, `storage_bucket text NOT NULL CHECK (storage_bucket IN ('teacher-documents','qualification-certificates'))`, `storage_path text NOT NULL UNIQUE`, `status public.verification_status NOT NULL DEFAULT 'pending'`, `reviewed_by uuid NULL FK -> profiles(id)`, `reviewed_at timestamptz NULL`, `review_notes text NULL`, `created_at timestamptz NOT NULL DEFAULT now()`. Indexes: `idx_teacher_documents_teacher`, `idx_teacher_documents_status`.

### Domain D — Tuition Requirements (`0004`)

14. **`public.tuition_requirements`**: `id uuid PK DEFAULT gen_random_uuid()`, `parent_id uuid NOT NULL FK -> parent_profiles(user_id) ON DELETE CASCADE`, `address_id uuid NOT NULL`, `student_grade text NOT NULL`, `board text NULL`, `budget_min numeric(10,2) NULL CHECK (budget_min IS NULL OR budget_min >= 0)`, `budget_max numeric(10,2) NULL CHECK (budget_max IS NULL OR budget_min IS NULL OR budget_max >= budget_min)`, `sessions_per_week smallint NULL CHECK (sessions_per_week IS NULL OR sessions_per_week BETWEEN 1 AND 14)`, `status public.requirement_status NOT NULL DEFAULT 'open'`, `notes text NULL`, `created_at timestamptz NOT NULL DEFAULT now()`, `updated_at timestamptz NOT NULL DEFAULT now()`. Composite `FK (address_id, parent_id) REFERENCES public.parent_addresses(id, parent_id)`; `uq_tuition_req_id_parent UNIQUE (id, parent_id)`. Indexes: `idx_tuition_req_parent`, `idx_tuition_req_status`.
15. **`public.tuition_subjects`**: `id uuid PK DEFAULT gen_random_uuid()`, `requirement_id uuid NOT NULL FK -> tuition_requirements(id) ON DELETE CASCADE`, `subject_name text NOT NULL`. `uq_tuition_subject UNIQUE (requirement_id, lower(subject_name))`.
16. **`public.tuition_preferences`** *(`PENDING APPROVAL: C-04`)*: `requirement_id uuid PK FK -> tuition_requirements(id) ON DELETE CASCADE`, `preferred_gender text NULL`, `preferred_days smallint[] NULL`, `preferred_time_slot text NULL`, `mode text NULL CHECK (mode IS NULL OR mode IN ('home','online','both'))`, `preferred_language text NULL`.

### Domain E — Matching & Unlocks (`0004` & `0005`)

17. **`public.matches`** (`0004`): `id uuid PK DEFAULT gen_random_uuid()`, `requirement_id uuid NOT NULL`, `parent_id uuid NOT NULL FK -> parent_profiles(user_id)`, `teacher_id uuid NOT NULL FK -> teacher_profiles(user_id)`, `status public.match_status NOT NULL DEFAULT 'proposed'`, `match_score numeric(5,2) NULL`, `initiated_by uuid NULL FK -> profiles(id)`, `created_at timestamptz NOT NULL DEFAULT now()`, `updated_at timestamptz NOT NULL DEFAULT now()`. Composite `FK (requirement_id, parent_id) REFERENCES public.tuition_requirements(id, parent_id)`; `CHECK (parent_id <> teacher_id)`; `uq_matches_req_teacher UNIQUE (requirement_id, teacher_id)`; `uq_matches_id_teacher UNIQUE (id, teacher_id)`; `idx_matches_parent`, `idx_matches_teacher`. Triggers: `trg_matches_validate_transition` (`0004`), `trg_matches_log_status_history` (`0004`), `trg_matches_verify_unlock` (`0005`).
18. **`public.match_status_history`** (`0004`): `id uuid PK DEFAULT gen_random_uuid()`, `match_id uuid NOT NULL FK -> matches(id) ON DELETE CASCADE`, `from_status public.match_status NULL`, `to_status public.match_status NOT NULL`, `changed_by uuid NULL FK -> profiles(id)`, `reason text NULL`, `created_at timestamptz NOT NULL DEFAULT now()`. `idx_match_history_match`. Trigger: `trg_match_status_history_immutable` (`42501`).
19. **`public.teacher_unlocks`** (`0005`): `id uuid PK DEFAULT gen_random_uuid()`, `match_id uuid NOT NULL UNIQUE`, `teacher_id uuid NOT NULL`, `payment_order_id uuid NOT NULL UNIQUE`, `purpose text NOT NULL DEFAULT 'contact_unlock' CHECK (purpose='contact_unlock')`, `unlocked_at timestamptz NOT NULL DEFAULT now()`.
    - Composite `FK (match_id, teacher_id) REFERENCES public.matches(id, teacher_id)`.
    - Composite `FK (payment_order_id, teacher_id, purpose) REFERENCES public.payment_orders(id, user_id, purpose)` (and `FOREIGN KEY (payment_order_id, teacher_id, match_id, purpose) REFERENCES public.payment_orders(id, user_id, match_id, purpose)` enforcing structural match binding!).
    - Triggers: `trg_teacher_unlocks_verify_captured` (`23514`), `trg_teacher_unlocks_immutable` (`42501`).

### Domain F — Payments, Webhooks & Refunds (`0005`)

20. **`public.payment_orders`**: `id uuid PK DEFAULT gen_random_uuid()`, `user_id uuid NOT NULL FK -> profiles(id)`, `match_id uuid NOT NULL FK -> matches(id)`, `purpose text NOT NULL CHECK (purpose='contact_unlock')`, `client_idempotency_key text NOT NULL`, `amount_minor bigint NOT NULL CHECK (amount_minor > 0)`, `currency text NOT NULL DEFAULT 'INR' CHECK (currency='INR')`, `gateway text NOT NULL DEFAULT 'razorpay' CHECK (gateway='razorpay')`, `gateway_order_id text UNIQUE NULL`, `status public.payment_status NOT NULL DEFAULT 'created'`, `expires_at timestamptz NOT NULL DEFAULT (now() + interval '30 minutes')`, `created_at timestamptz NOT NULL DEFAULT now()`, `updated_at timestamptz NOT NULL DEFAULT now()`.
    - Unique Constraints & Indexes: `uq_payment_orders_idempotency UNIQUE (user_id, match_id, purpose, client_idempotency_key)`, `uq_payment_orders_id_user_purpose UNIQUE (id, user_id, purpose)`, `uq_payment_orders_id_user_match_purpose UNIQUE (id, user_id, match_id, purpose)`, `uq_payment_orders_active_match UNIQUE (match_id, purpose) WHERE status IN ('created','pending','authorized')`, `uq_payment_orders_captured_match UNIQUE (match_id, purpose) WHERE status='captured'`, `idx_payment_orders_user (user_id, created_at DESC)`.
21. **`public.payment_transactions`**: `id uuid PK DEFAULT gen_random_uuid()`, `order_id uuid NOT NULL FK -> payment_orders(id)`, `gateway_payment_id text UNIQUE NOT NULL`, `amount_minor bigint NOT NULL CHECK (amount_minor > 0)`, `status public.payment_status NOT NULL`, `raw_metadata jsonb NOT NULL DEFAULT '{}'::jsonb`, `created_at timestamptz NOT NULL DEFAULT now()`. Index: `idx_payment_tx_order`. Trigger (`0006`): `trg_payment_late_capture_audit`.
22. **`public.refunds`**: `id uuid PK DEFAULT gen_random_uuid()`, `transaction_id uuid NOT NULL FK -> payment_transactions(id)`, `requested_by uuid NOT NULL FK -> profiles(id)`, `approved_by uuid NULL FK -> profiles(id)`, `amount_minor bigint NOT NULL CHECK (amount_minor > 0)`, `reason text NOT NULL`, `gateway_refund_id text UNIQUE NULL`, `status public.refund_status NOT NULL DEFAULT 'requested'`, `created_at timestamptz NOT NULL DEFAULT now()`, `updated_at timestamptz NOT NULL DEFAULT now()`. Unique: `uq_refunds_active_tx UNIQUE (transaction_id) WHERE status IN ('requested','processing')`. Trigger: `trg_refunds_validate_total`.
23. **`public.payment_webhooks`**: `id uuid PK DEFAULT gen_random_uuid()`, `gateway text NOT NULL DEFAULT 'razorpay'`, `event_id text NOT NULL`, `event_type text NOT NULL`, `payload jsonb NOT NULL`, `status text NOT NULL DEFAULT 'received' CHECK (status IN ('received','processed','failed'))`, `error_message text NULL`, `attempts integer NOT NULL DEFAULT 1 CHECK (attempts >= 1)`, `processed_at timestamptz NULL`, `created_at timestamptz NOT NULL DEFAULT now()`. Unique: `uq_payment_webhook UNIQUE (gateway, event_id)`.

### Domain G — Communication (`0006`)

24. **`public.conversations`**: `id uuid PK DEFAULT gen_random_uuid()`, `match_id uuid UNIQUE NULL FK -> matches(id)`, `created_at timestamptz NOT NULL DEFAULT now()`, `last_message_at timestamptz NULL`.
25. **`public.conversation_participants`**: `conversation_id uuid NOT NULL FK -> conversations(id) ON DELETE CASCADE`, `user_id uuid NOT NULL FK -> profiles(id) ON DELETE CASCADE`, `last_read_at timestamptz NULL`, `joined_at timestamptz NOT NULL DEFAULT now()`. `PK (conversation_id, user_id)`. Trigger: `trg_conversation_participants_guard`.
26. **`public.messages`**: `id uuid PK DEFAULT gen_random_uuid()`, `conversation_id uuid NOT NULL FK -> conversations(id) ON DELETE CASCADE`, `sender_id uuid NOT NULL FK -> profiles(id)`, `body text NOT NULL CHECK (length(trim(body)) > 0)`, `created_at timestamptz NOT NULL DEFAULT now()`. Index: `idx_messages_conv_time`.
27. **`public.notifications`**: `id uuid PK DEFAULT gen_random_uuid()`, `user_id uuid NOT NULL FK -> profiles(id) ON DELETE CASCADE`, `type text NOT NULL`, `title text NOT NULL`, `body text NOT NULL`, `data jsonb NOT NULL DEFAULT '{}'::jsonb`, `read_at timestamptz NULL`, `created_at timestamptz NOT NULL DEFAULT now()`. Index: `idx_notifications_user_unread`. Trigger: `trg_notifications_guard`.

### Domain H — Platform Management (`0006`)

28. **`public.support_tickets`**: `id uuid PK DEFAULT gen_random_uuid()`, `user_id uuid NOT NULL FK -> profiles(id)`, `assigned_admin_id uuid NULL FK -> profiles(id)`, `subject text NOT NULL`, `description text NOT NULL`, `status public.ticket_status NOT NULL DEFAULT 'open'`, `priority text NOT NULL DEFAULT 'normal'`, `created_at timestamptz NOT NULL DEFAULT now()`, `updated_at timestamptz NOT NULL DEFAULT now()`.
29. **`public.reviews`** *(`PENDING APPROVAL: C-05`)*: `id uuid PK DEFAULT gen_random_uuid()`, `match_id uuid NOT NULL UNIQUE FK -> matches(id)`, `reviewer_id uuid NOT NULL FK -> profiles(id)`, `reviewee_id uuid NOT NULL FK -> profiles(id)`, `rating smallint NOT NULL CHECK (rating BETWEEN 1 AND 5)`, `comment text NULL`, `is_published boolean NOT NULL DEFAULT false` *(safe fail-closed default pending `C-05` pre/post-moderation approval)*, `created_at timestamptz NOT NULL DEFAULT now()`. `CHECK (reviewer_id <> reviewee_id)`.
30. **`public.admin_audit_logs`**: `id uuid PK DEFAULT gen_random_uuid()`, `actor_id uuid NOT NULL FK -> profiles(id)`, `action text NOT NULL`, `target_table text NOT NULL`, `target_id text NOT NULL`, `metadata jsonb NOT NULL DEFAULT '{}'::jsonb`, `created_at timestamptz NOT NULL DEFAULT now()`. Indexes: `idx_audit_logs_actor`, `idx_audit_logs_target`. Trigger: `trg_admin_audit_logs_immutable`.

---

## 4. Match State Machine (`0004` + `0005` Split for Zero Forward Refs)

- **Technically Enforced DB Invariants:**
  - `0004` `trg_matches_validate_transition` (`BEFORE UPDATE OF status`): rejects transitions out of terminal statuses (`'rejected'`, `'cancelled'`, `'completed'`) with `23514`.
  - `0004` `transition_match_status(...)`: blocks `'contact_unlocked'` (`42501`), blocks self-transitions (`22023`), and fails closed (`42501`) on Parent/Teacher participant transitions until `C-02` is approved; permits `has_admin_permission('matching.manage')` / `service_role`.
  - `0005` `trg_matches_verify_unlock` (`BEFORE UPDATE OF status` attached in `0005` after `teacher_unlocks` exists): rejects `NEW.status = 'contact_unlocked'` unless `EXISTS (SELECT 1 FROM public.teacher_unlocks tu WHERE tu.match_id = NEW.id)` (`23514`), eliminating forward references in `0004` (`DISC-05`).
  - `0004` `trg_matches_log_status_history` + `trg_match_status_history_immutable`: logs every `INSERT`/`UPDATE OF status` immutably.

*(Full actor/status transition matrix & formal RPC contracts match [DATABASE_SCHEMA_V1.6.1.md](file:///f:/Home%20Tutorly/docs/database/DATABASE_SCHEMA_V1.6.1.md) §4.2 & §5.)*
