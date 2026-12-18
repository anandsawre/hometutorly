# Home Tutorly — Pre-Migration Specification Audit (V1.0)

> **Project:** `f:\Home Tutorly`  
> **Migration Readiness Verdict:** **NOT READY FOR MIGRATION**  
> **Verification Status:** **Unverified at Runtime** (`0` SQL migrations exist in `supabase/migrations/`; `0 / 76` `pgTAP` assertions executed; `0` passed).  
> **Scope & Restrictions Observed:** No SQL migration files created or executed; no existing specification or test files modified; no remote Supabase database accessed; no unapproved business rules invented.

---

## 1. Executive Summary

This pre-migration audit inspected the authoritative Home Tutorly architecture, schema, security, payment, and test specifications—primarily [DATABASE_SCHEMA_V1.3.md](file:///f:/Home%20Tutorly/docs/database/DATABASE_SCHEMA_V1.3.md), [DATABASE_SCHEMA_V1.5.md](file:///f:/Home%20Tutorly/docs/database/DATABASE_SCHEMA_V1.5.md), [RLS_SECURITY_MATRIX_V1.5.2.md](file:///f:/Home%20Tutorly/docs/security/RLS_SECURITY_MATRIX_V1.5.2.md), [DATABASE_SECURITY_TEST_PLAN_V1.5.2.md](file:///f:/Home%20Tutorly/docs/testing/DATABASE_SECURITY_TEST_PLAN_V1.5.2.md), [RAZORPAY_PAYMENT_FLOW_V1.5.2.md](file:///f:/Home%20Tutorly/docs/payments/RAZORPAY_PAYMENT_FLOW_V1.5.2.md), and the historical baselines ([DATABASE_SCHEMA.md](file:///f:/Home%20Tutorly/docs/database/DATABASE_SCHEMA.md), `V1.1`, `V1.2`, `V1.4`)—together with all three `pgTAP` test suites in `supabase/tests/database/`.

### Key Audit Conclusions
1. **Architecture & Security Design Is Strong at the Specification Level:** All **30 `public` tables**, composite ownership foreign keys (`parent_addresses -> tuition_requirements -> matches -> teacher_unlocks`), server-side pricing validation, `SECURITY DEFINER` `SET search_path = ''` hardening, column-level `UPDATE` guards, `admin_audit_logs` immutability, atomic Razorpay webhook capture, and concurrency-safe `FOR UPDATE` refund validation are specified cleanly across `V1.3`–`V1.5.2`.
2. **Test Files Are Complete & Internally Consistent (`76` Assertions):** `01` (`29`), `02` (`25`), and `03` (`22`) match their `SELECT plan(N)` counts with `0` wildcard `NULL` SQLSTATE expectations.
3. **Why Status Is `NOT READY FOR MIGRATION`:**
   - **Zero migration SQL files (`0001`–`0007`) exist** in `supabase/migrations/` (only [README.md](file:///f:/Home%20Tutorly/supabase/migrations/README.md) exists).
   - **Configuration Drift:** [supabase/config.toml](file:///f:/Home%20Tutorly/supabase/config.toml) still specifies `major_version = 15`, conflicting with PostgreSQL 17 required by `DATABASE_SCHEMA_V1.3.md` and `SUPABASE_SETUP_V1.1.md`.
   - **Dart Model Drift:** [user_role.dart](file:///f:/Home%20Tutorly/packages/hometutorly_models/lib/src/enums/user_role.dart) and [app_user.dart](file:///f:/Home%20Tutorly/packages/hometutorly_models/lib/src/models/app_user.dart) lack `super_admin`, nullable `email`, `phone`, `roles`, and `activeUserRole`.
   - **Missing DDL Specifications:** Exact signatures/bodies for `list_approved_teachers(...)`, `is_contact_unlocked(uuid)`, controlled participant match-transition RPCs, `match_status_history` trigger, `admin_permissions.permission_key` allowlist, and final columns for `parent_preferences` / `tuition_preferences` / `user_devices` are missing or awaiting business approval.
   - **All 76 `pgTAP` Assertions, Edge Function HMAC Checks, Storage HTTP Limits, and Multi-Session Lock Tests Remain `Unverified`.**

---

## 2. Complete Database Object Inventory

### 2.1 Extensions & Schemas (`0001`)
*Source: [DATABASE_SCHEMA_V1.3.md](file:///f:/Home%20Tutorly/docs/database/DATABASE_SCHEMA_V1.3.md) §1; [DATABASE_SCHEMA_V1.1.md](file:///f:/Home%20Tutorly/docs/database/DATABASE_SCHEMA_V1.1.md) §1.*
- `pgcrypto` (installed in `extensions` schema)
- `postgis` (installed in `extensions` schema; spatial columns explicitly qualified `extensions.geography(Point, 4326)`)
- `pgtap` (dev/test verification)

### 2.2 Shared PostgreSQL Enums (`0001`)
*Source: [DATABASE_SCHEMA_V1.1.md](file:///f:/Home%20Tutorly/docs/database/DATABASE_SCHEMA_V1.1.md) §1.*
1. `public.app_role`: `'parent' | 'teacher' | 'admin' | 'super_admin'`
2. `public.account_status`: `'active' | 'suspended' | 'pending_verification' | 'deactivated'`
3. `public.verification_status`: `'unsubmitted' | 'pending' | 'approved' | 'rejected' | 'resubmission_required'`
4. `public.requirement_status`: `'draft' | 'open' | 'matched' | 'paused' | 'closed'`
5. `public.match_status`: `'proposed' | 'parent_interested' | 'teacher_accepted' | 'contact_unlocked' | 'active' | 'rejected' | 'cancelled' | 'completed'`
6. `public.payment_status`: `'created' | 'pending' | 'authorized' | 'captured' | 'failed' | 'refunded' | 'partially_refunded'`
7. `public.refund_status`: `'requested' | 'processing' | 'succeeded' | 'failed'`
8. `public.ticket_status`: `'open' | 'in_progress' | 'waiting_on_user' | 'resolved' | 'closed'`

### 2.3 Consolidated 30-Table `public` Inventory (Reconciled Across `V1.0`–`V1.5`)
*Note: [DATABASE_SCHEMA_V1.5.md](file:///f:/Home%20Tutorly/docs/database/DATABASE_SCHEMA_V1.5.md) §1 defines the authoritative 30-table count across Domains A–H; earlier base schemas (`V1.0`–`V1.4`) supply column definitions. No partitioned tables (`relkind = 'p'`) are declared.*

| # | Domain | Table (Mig.) | Consolidated Columns (Effective V1.5) | Key Constraints & Indexes | Source Sections |
|---|---|---|---|---|---|
| 1 | A | `profiles` (`0002`) | `id uuid PK`, `email text UNIQUE NULL`, `phone text UNIQUE NULL`, `full_name text NOT NULL DEFAULT ''`, `avatar_path text NULL`, `status account_status NOT NULL DEFAULT 'active'`, `active_user_role app_role NULL`, `created_at timestamptz NOT NULL DEFAULT now()`, `updated_at timestamptz NOT NULL DEFAULT now()` | `FK(id)->auth.users(id) ON DELETE CASCADE`; `CHECK (email IS NOT NULL OR phone IS NOT NULL)`; `CHECK (active_user_role IS NULL OR active_user_role IN ('parent','teacher'))`; `idx_profiles_status`, `idx_profiles_phone` | `V1.1` §2; `V1.0` §3 |
| 2 | A | `user_roles` (`0002`) | `id uuid PK DEFAULT gen_random_uuid()`, `user_id uuid NOT NULL`, `role app_role NOT NULL`, `granted_by uuid NULL`, `granted_at timestamptz NOT NULL DEFAULT now()`, `revoked_at timestamptz NULL` | `FK(user_id)->profiles(id) ON DELETE CASCADE`; `FK(granted_by)->profiles(id)`; `uq_user_roles_active UNIQUE (user_id, role) WHERE revoked_at IS NULL`; `idx_user_roles_user_id`, `idx_user_roles_role` | `V1.1` §2; `V1.0` §3 |
| 3 | A | `admin_permissions` (`0002`) | `id uuid PK DEFAULT gen_random_uuid()`, `user_id uuid NOT NULL`, `permission_key text NOT NULL`, `granted_by uuid NULL`, `created_at timestamptz NOT NULL DEFAULT now()` | `FK(user_id)->profiles(id) ON DELETE CASCADE`; `FK(granted_by)->profiles(id)`; `uq_admin_permissions UNIQUE (user_id, permission_key)`; `idx_admin_permissions_user_id` | `V1.1` §2; `V1.0` §3 |
| 4 | B | `parent_profiles` (`0003`) | `user_id uuid PK`, `guardian_relation text NULL`, `emergency_contact_phone text NULL`, `created_at timestamptz NOT NULL DEFAULT now()`, `updated_at timestamptz NOT NULL DEFAULT now()` | `FK(user_id)->profiles(id) ON DELETE CASCADE` | `V1.1` §3 |
| 5 | B | `parent_addresses` (`0003`) | `id uuid PK DEFAULT gen_random_uuid()`, `parent_id uuid NOT NULL`, `label text NOT NULL DEFAULT 'Home'`, `address_line_1 text NOT NULL`, `address_line_2 text NULL`, `city text NOT NULL`, `state text NOT NULL`, `postal_code text NOT NULL`, `latitude double precision NOT NULL`, `longitude double precision NOT NULL`, `location extensions.geography(Point,4326) GENERATED ALWAYS ... STORED`, `is_primary boolean NOT NULL DEFAULT false`, `created_at timestamptz NOT NULL DEFAULT now()` | `FK(parent_id)->parent_profiles(user_id) ON DELETE CASCADE`; `CHECK (latitude BETWEEN -90 AND 90)`; `CHECK (longitude BETWEEN -180 AND 180)`; `uq_parent_addresses_id_parent UNIQUE (id, parent_id)`; `idx_parent_addresses_parent`, `idx_parent_addresses_geo GIST` | `V1.1` §3; `V1.2` §3 |
| 6 | B | `parent_preferences` (`0003`) | `parent_id uuid PK`, `preferred_tutor_gender text NULL`, `preferred_mode text NULL`, `max_distance_km integer NULL`, `updated_at timestamptz NOT NULL DEFAULT now()` *(Pending Business Approval)* | `FK(parent_id)->parent_profiles(user_id) ON DELETE CASCADE`; `CHECK (max_distance_km IS NULL OR max_distance_km > 0)` | `V1.1` §3; `BIZ_REQ` #7 |
| 7 | C | `teacher_profiles` (`0003`) | `user_id uuid PK`, `headline text NULL`, `bio text NULL`, `verification_status verification_status NOT NULL DEFAULT 'unsubmitted'`, `verified_at timestamptz NULL`, `verified_by uuid NULL`, `rejection_reason text NULL`, `base_city text NULL`, `base_latitude double precision NULL`, `base_longitude double precision NULL`, `base_location extensions.geography(Point,4326) GENERATED ALWAYS ... STORED`, `service_radius_km integer NOT NULL DEFAULT 10`, `hourly_rate_min numeric(10,2) NULL`, `hourly_rate_max numeric(10,2) NULL`, `is_accepting_students boolean NOT NULL DEFAULT true`, `created_at timestamptz NOT NULL DEFAULT now()`, `updated_at timestamptz NOT NULL DEFAULT now()` | `FK(user_id)->profiles(id) ON DELETE CASCADE`; `FK(verified_by)->profiles(id)`; lat/lon/radius (`1..100`)/rate `CHECK`s; `idx_teacher_profiles_verification`, `idx_teacher_profiles_geo GIST` | `V1.1` §4 |
| 8 | C | `teacher_qualifications` (`0003`) | `id uuid PK DEFAULT gen_random_uuid()`, `teacher_id uuid NOT NULL`, `degree text NOT NULL`, `institution text NOT NULL`, `graduation_year smallint NULL`, `certificate_path text NULL`, `created_at timestamptz NOT NULL DEFAULT now()` | `FK(teacher_id)->teacher_profiles(user_id) ON DELETE CASCADE`; `idx_teacher_qualifications_teacher` | `V1.1` §4; `V1.0` §5 |
| 9 | C | `teacher_experience` (`0003`) | `id uuid PK DEFAULT gen_random_uuid()`, `teacher_id uuid NOT NULL`, `organization text NOT NULL`, `role_title text NOT NULL`, `start_date date NOT NULL`, `end_date date NULL`, `description text NULL`, `created_at timestamptz NOT NULL DEFAULT now()` | `FK(teacher_id)->teacher_profiles(user_id) ON DELETE CASCADE`; `CHECK (end_date IS NULL OR end_date >= start_date)`; `idx_teacher_experience_teacher` | `V1.1` §4; `V1.0` §5 |
| 10 | C | `teacher_subjects` (`0003`) | `id uuid PK DEFAULT gen_random_uuid()`, `teacher_id uuid NOT NULL`, `subject_name text NOT NULL`, `grade_level text NOT NULL`, `board text NULL` | `FK(teacher_id)->teacher_profiles(user_id) ON DELETE CASCADE`; `uq_teacher_subject (teacher_id, lower(subject_name), lower(grade_level), COALESCE(lower(board),''))`; `idx_teacher_subjects_lookup` | `V1.1` §4; `V1.0` §5 |
| 11 | C | `teacher_availability` (`0003`) | `id uuid PK DEFAULT gen_random_uuid()`, `teacher_id uuid NOT NULL`, `day_of_week smallint NOT NULL`, `start_time time NOT NULL`, `end_time time NOT NULL` | `FK(teacher_id)->teacher_profiles(user_id) ON DELETE CASCADE`; `CHECK (day_of_week BETWEEN 0 AND 6)`; `CHECK (end_time > start_time)`; `idx_teacher_availability_teacher` | `V1.1` §4; `V1.0` §5 |
| 12 | C | `teacher_documents` (`0003`) | `id uuid PK DEFAULT gen_random_uuid()`, `teacher_id uuid NOT NULL`, `document_type text NOT NULL`, `storage_bucket text NOT NULL`, `storage_path text NOT NULL UNIQUE`, `status verification_status NOT NULL DEFAULT 'pending'`, `reviewed_by uuid NULL`, `reviewed_at timestamptz NULL`, `review_notes text NULL`, `created_at timestamptz NOT NULL DEFAULT now()` | `FK(teacher_id)->teacher_profiles(user_id) ON DELETE CASCADE`; `FK(reviewed_by)->profiles(id)`; `idx_teacher_documents_teacher`, `idx_teacher_documents_status` | `V1.1` §4; `V1.0` §5 |
| 13 | D | `tuition_requirements` (`0004`) | `id uuid PK DEFAULT gen_random_uuid()`, `parent_id uuid NOT NULL`, `address_id uuid NOT NULL`, `student_grade text NOT NULL`, `board text NULL`, `budget_min numeric(10,2) NULL`, `budget_max numeric(10,2) NULL`, `sessions_per_week smallint NULL`, `status requirement_status NOT NULL DEFAULT 'open'`, `notes text NULL`, `created_at timestamptz NOT NULL DEFAULT now()`, `updated_at timestamptz NOT NULL DEFAULT now()` | `FK(parent_id)->parent_profiles(user_id) ON DELETE CASCADE`; `FK(address_id)->parent_addresses(id)`; **Composite `FK(address_id, parent_id)->parent_addresses(id, parent_id)`**; `uq_tuition_req_id_parent UNIQUE (id, parent_id)`; budget/session `CHECK`s; `idx_tuition_req_parent`, `idx_tuition_req_status` | `V1.1` §5; `V1.2` §3 |
| 14 | D | `tuition_subjects` (`0004`) | `id uuid PK DEFAULT gen_random_uuid()`, `requirement_id uuid NOT NULL`, `subject_name text NOT NULL` | `FK(requirement_id)->tuition_requirements(id) ON DELETE CASCADE`; `uq_tuition_subject (requirement_id, lower(subject_name))` | `V1.1` §5 |
| 15 | D | `tuition_preferences` (`0004`) | `requirement_id uuid PK`, `preferred_gender text NULL`, `preferred_days smallint[] NULL`, `preferred_time_slot text NULL`, `mode text NULL` *(Pending Business Approval)* | `FK(requirement_id)->tuition_requirements(id) ON DELETE CASCADE` | `V1.1` §5; `BIZ_REQ` #7 |
| 16 | E | `matches` (`0004`) | `id uuid PK DEFAULT gen_random_uuid()`, `requirement_id uuid NOT NULL`, `parent_id uuid NOT NULL`, `teacher_id uuid NOT NULL`, `status match_status NOT NULL DEFAULT 'proposed'`, `match_score numeric(5,2) NULL`, `initiated_by uuid NULL`, `created_at timestamptz NOT NULL DEFAULT now()`, `updated_at timestamptz NOT NULL DEFAULT now()` | **Composite `FK(requirement_id, parent_id)->tuition_requirements(id, parent_id)`**; `FK(parent_id)->parent_profiles(user_id)`; `FK(teacher_id)->teacher_profiles(user_id)`; `FK(initiated_by)->profiles(id)`; `CHECK (parent_id <> teacher_id)`; `uq_matches_req_teacher UNIQUE (requirement_id, teacher_id)`; `uq_matches_id_teacher UNIQUE (id, teacher_id)`; `idx_matches_parent`, `idx_matches_teacher` | `V1.1` §6; `V1.2` §3; `V1.3` §1 |
| 17 | E | `match_status_history` (`0004`) | `id uuid PK DEFAULT gen_random_uuid()`, `match_id uuid NOT NULL`, `from_status match_status NULL`, `to_status match_status NOT NULL`, `changed_by uuid NULL`, `reason text NULL`, `created_at timestamptz NOT NULL DEFAULT now()` | `FK(match_id)->matches(id) ON DELETE CASCADE`; `FK(changed_by)->profiles(id)`; `idx_match_history_match` | `V1.1` §6; `V1.0` §7 |
| 18 | E | `teacher_unlocks` (`0005`) | `id uuid PK DEFAULT gen_random_uuid()`, `match_id uuid NOT NULL UNIQUE`, `teacher_id uuid NOT NULL`, `payment_order_id uuid NOT NULL UNIQUE`, `purpose text NOT NULL DEFAULT 'contact_unlock'`, `unlocked_at timestamptz NOT NULL DEFAULT now()` | `CHECK (purpose = 'contact_unlock')`; **Composite `FK(match_id, teacher_id)->matches(id, teacher_id)`**; **Composite `FK(payment_order_id, teacher_id, purpose)->payment_orders(id, user_id, purpose)`** | `V1.2` §3; `V1.3` §1 |
| 19 | F | `payment_orders` (`0005`) | `id uuid PK DEFAULT gen_random_uuid()`, `user_id uuid NOT NULL`, `match_id uuid NOT NULL`, `purpose text NOT NULL`, `client_idempotency_key text NOT NULL`, `amount_minor bigint NOT NULL`, `currency text NOT NULL DEFAULT 'INR'`, `gateway text NOT NULL DEFAULT 'razorpay'`, `gateway_order_id text UNIQUE NULL`, `status payment_status NOT NULL DEFAULT 'created'`, `expires_at timestamptz NOT NULL DEFAULT (now() + interval '30 minutes')`, `created_at timestamptz NOT NULL DEFAULT now()`, `updated_at timestamptz NOT NULL DEFAULT now()` | `FK(user_id)->profiles(id)`; `FK(match_id)->matches(id)`; `CHECK (purpose='contact_unlock')`, `CHECK (amount_minor > 0)`, `CHECK (currency='INR')`, `CHECK (gateway='razorpay')`; `uq_payment_orders_idempotency UNIQUE (user_id, match_id, purpose, client_idempotency_key)`; `uq_payment_orders_active_match UNIQUE (match_id, purpose) WHERE status IN ('created','pending','authorized')`; `uq_payment_orders_captured_match UNIQUE (match_id, purpose) WHERE status='captured'`; `uq_payment_orders_id_user_purpose UNIQUE (id, user_id, purpose)` | `V1.3` §3; `V1.4` §2; `V1.5` §2 |
| 20 | F | `payment_transactions` (`0005`) | `id uuid PK DEFAULT gen_random_uuid()`, `order_id uuid NOT NULL`, `gateway_payment_id text UNIQUE NOT NULL`, `amount_minor bigint NOT NULL`, `status payment_status NOT NULL`, `raw_metadata jsonb NOT NULL DEFAULT '{}'::jsonb`, `created_at timestamptz NOT NULL DEFAULT now()` | `FK(order_id)->payment_orders(id)`; `CHECK (amount_minor > 0)`; `idx_payment_tx_order` | `V1.3` §3; `V1.0` §8 |
| 21 | F | `refunds` (`0005`) | `id uuid PK DEFAULT gen_random_uuid()`, `transaction_id uuid NOT NULL`, `requested_by uuid NOT NULL`, `approved_by uuid NULL`, `amount_minor bigint NOT NULL`, `reason text NOT NULL`, `gateway_refund_id text UNIQUE NULL`, `status refund_status NOT NULL DEFAULT 'requested'`, `created_at timestamptz NOT NULL DEFAULT now()`, `updated_at timestamptz NOT NULL DEFAULT now()` | `FK(transaction_id)->payment_transactions(id)`; `FK(requested_by)->profiles(id)`; `FK(approved_by)->profiles(id)`; `CHECK (amount_minor > 0)`; `uq_refunds_active_tx UNIQUE (transaction_id) WHERE status IN ('requested','processing')` | `V1.3` §3; `V1.5` §2 |
| 22 | F | `payment_webhooks` (`0005`) | `id uuid PK DEFAULT gen_random_uuid()`, `gateway text NOT NULL DEFAULT 'razorpay'`, `event_id text NOT NULL`, `event_type text NOT NULL`, `payload jsonb NOT NULL`, `status text NOT NULL DEFAULT 'received'`, `error_message text NULL`, `attempts integer NOT NULL DEFAULT 1`, `processed_at timestamptz NULL`, `created_at timestamptz NOT NULL DEFAULT now()` | `CHECK (status IN ('received','processed','failed'))`; `uq_payment_webhook UNIQUE (gateway, event_id)` | `V1.3` §3 |
| 23 | G | `conversations` (`0006`) | `id uuid PK`, `match_id uuid UNIQUE NULL`, `created_at timestamptz`, `last_message_at timestamptz NULL` | `FK(match_id)->matches(id)` | `V1.1` §7; `V1.0` §9 |
| 24 | G | `conversation_participants` (`0006`) | `conversation_id uuid NOT NULL`, `user_id uuid NOT NULL`, `last_read_at timestamptz NULL`, `joined_at timestamptz` | `PK (conversation_id, user_id)`; `FK(conversation_id)->conversations(id) ON DELETE CASCADE`; `FK(user_id)->profiles(id) ON DELETE CASCADE` | `V1.1` §7; `V1.0` §9 |
| 25 | G | `messages` (`0006`) | `id uuid PK`, `conversation_id uuid NOT NULL`, `sender_id uuid NOT NULL`, `body text NOT NULL`, `created_at timestamptz NOT NULL DEFAULT now()` | `FK(conversation_id)->conversations(id) ON DELETE CASCADE`; `FK(sender_id)->profiles(id)`; `CHECK (length(trim(body)) > 0)`; `idx_messages_conv_time` | `V1.1` §7; `V1.0` §9 |
| 26 | G | `notifications` (`0006`) | `id uuid PK`, `user_id uuid NOT NULL`, `type text NOT NULL`, `title text NOT NULL`, `body text NOT NULL`, `data jsonb NOT NULL DEFAULT '{}'::jsonb`, `read_at timestamptz NULL`, `created_at timestamptz NOT NULL DEFAULT now()` | `FK(user_id)->profiles(id) ON DELETE CASCADE`; `idx_notifications_user_unread (user_id, created_at DESC) WHERE read_at IS NULL` | `V1.1` §7; `V1.0` §9 |
| 27 | H | `support_tickets` (`0006`) | `id uuid PK`, `user_id uuid NOT NULL`, `assigned_admin_id uuid NULL`, `subject text NOT NULL`, `description text NOT NULL`, `status ticket_status NOT NULL DEFAULT 'open'`, `priority text NOT NULL DEFAULT 'normal'`, `created_at timestamptz`, `updated_at timestamptz` | `FK(user_id)->profiles(id)`; `FK(assigned_admin_id)->profiles(id)` | `V1.1` §7; `V1.0` §10 |
| 28 | H | `reviews` (`0006`) | `id uuid PK`, `match_id uuid NOT NULL UNIQUE`, `reviewer_id uuid NOT NULL`, `reviewee_id uuid NOT NULL`, `rating smallint NOT NULL`, `comment text NULL`, `is_published boolean NOT NULL DEFAULT true`, `created_at timestamptz` *(Moderation & Eligibility Pending Approval)* | `FK(match_id)->matches(id)`; `FK(reviewer_id)->profiles(id)`; `FK(reviewee_id)->profiles(id)`; `CHECK (rating BETWEEN 1 AND 5)`; `CHECK (reviewer_id <> reviewee_id)` | `V1.1` §7; `V1.0` §10 |
| 29 | H | `admin_audit_logs` (`0006`) | `id uuid PK`, `actor_id uuid NOT NULL`, `action text NOT NULL`, `target_table text NOT NULL`, `target_id text NOT NULL`, `metadata jsonb NOT NULL DEFAULT '{}'::jsonb`, `created_at timestamptz NOT NULL DEFAULT now()` | `FK(actor_id)->profiles(id)`; `idx_audit_logs_actor`, `idx_audit_logs_target` | `V1.1` §7; `V1.0` §10 |
| 30 | H | `system_settings` (`0002` in `V1.2+`) | `key text PK`, `value jsonb NOT NULL`, `description text NULL`, `updated_by uuid NULL`, `updated_at timestamptz NOT NULL DEFAULT now()` | `FK(updated_by)->profiles(id)`; pricing trigger `trg_system_settings_validate_pricing` | `V1.3` §1, §2; `V1.0` §10 |

### 2.4 Storage Buckets (`0007`) & `SECURITY DEFINER` Functions
- **4 Private Storage Buckets** (`public = false`): `profile-avatars` (`2 MiB`), `teacher-documents` (`5 MiB`), `qualification-certificates` (`5 MiB`), `support-attachments` (`5 MiB`). *(Source: [RLS_SECURITY_MATRIX_V1.5.2.md](file:///f:/Home%20Tutorly/docs/security/RLS_SECURITY_MATRIX_V1.5.2.md) §4A)*
- **19 `SECURITY DEFINER` Functions:** 8 `authenticated` helpers/RPCs, 1 `service_role`-only webhook RPC, and 10 internal trigger functions. *(Source: [RLS_SECURITY_MATRIX_V1.5.2.md](file:///f:/Home%20Tutorly/docs/security/RLS_SECURITY_MATRIX_V1.5.2.md) §2)*

---

## 3. Table Relationship Analysis

1. **Identity & Role Ownership (1:1 & 1:N):**
   - `auth.users(1)` -> `profiles(1)` (`ON DELETE CASCADE`).
   - `profiles(1)` -> `user_roles(N)` (partial unique index prevents duplicate active roles while preserving revocation history via `revoked_at`).
   - `profiles(1)` -> `admin_permissions(N)` (`UNIQUE (user_id, permission_key)`).
   - `profiles(1)` -> `parent_profiles(0..1)` and `profiles(1)` -> `teacher_profiles(0..1)` (supports single-account dual-role Parents/Teachers; *Source: `AUTHENTICATION_ARCHITECTURE_V1.1.md` §2*).
2. **Composite Ownership Chain (`V1.2`–`V1.5`):**
   - `parent_addresses(id, parent_id)` -> `tuition_requirements(address_id, parent_id)` (`23503` prevents cross-parent address attachment).
   - `tuition_requirements(id, parent_id)` -> `matches(requirement_id, parent_id)` (`23503` binds `matches.parent_id` to requirement owner).
   - `matches(id, teacher_id)` -> `teacher_unlocks(match_id, teacher_id)` (`23503` binds unlock to matched teacher).
   - `payment_orders(id, user_id, purpose)` -> `teacher_unlocks(payment_order_id, teacher_id, purpose)` (`23503` binds payment order owner and `'contact_unlock'` purpose directly to the unlock).
   - *Source: [ARCHITECTURE_AUDIT_V1.2.md](file:///f:/Home%20Tutorly/docs/audit/ARCHITECTURE_AUDIT_V1.2.md) §1; [DATABASE_SCHEMA_V1.2.md](file:///f:/Home%20Tutorly/docs/database/DATABASE_SCHEMA_V1.2.md) §3.*
3. **Migration Dependency Order:**
   - Authoritative order per `DATABASE_SCHEMA_V1.3.md` §1: `0001` (extensions/enums) -> `0002` (`profiles`, `user_roles`, `admin_permissions`, `system_settings`, helpers) -> `0003` (`parent_*`, `teacher_*`) -> `0004` (`tuition_*`, `matches`, `match_status_history`) -> `0005` (`payment_*`, `refunds`, `teacher_unlocks`, RPCs) -> `0006` (`conversations`, `conversation_participants`, `messages`, `notifications`, `support_tickets`, `reviews`, `admin_audit_logs`, audit triggers) -> `0007` (storage buckets/policies).
   - **Cross-Migration Dependency:** `trg_audit_sensitive_role_change` attaches to `user_roles` & `admin_permissions` (`0002`) only inside `0006` after `admin_audit_logs` is created (`RLS_SECURITY_MATRIX_V1.5.2.md` §3B).
   - **Zero-Forward-Reference Check:** Valid in `V1.2`–`V1.5` (`matches` in `0004` precedes `payment_orders` in `0005`), **but conflicts with stale `SUPABASE_SETUP_V1.1.md` §2** (see Section 10).

---

## 4. RLS and Permission Audit

*Source: [RLS_SECURITY_MATRIX_V1.5.2.md](file:///f:/Home%20Tutorly/docs/security/RLS_SECURITY_MATRIX_V1.5.2.md) §1, §3.*

1. **Schema & Default Privilege Hardening:**
   - `REVOKE ALL ON SCHEMA public, ALL TABLES/FUNCTIONS/SEQUENCES FROM PUBLIC, anon;`
   - `REVOKE CREATE ON SCHEMA public FROM PUBLIC, anon, authenticated;` (blocks shadow-object creation).
   - `GRANT USAGE ON SCHEMA public TO authenticated, service_role;`
2. **Table-Level vs. Column-Level Privilege Separation (`authenticated`):**
   - **Financial / Audit / Unlock Tables:** `payment_webhooks` grants **NONE**; `match_status_history`, `teacher_unlocks`, `payment_orders`, `payment_transactions`, `refunds`, `admin_audit_logs`, `conversations` grant **`SELECT` ONLY**.
   - **Column-Scoped `UPDATE` Tables:**
     - `conversation_participants`: `REVOKE UPDATE ...; GRANT UPDATE (last_read_at) ON public.conversation_participants TO authenticated;` + `trg_conversation_participants_guard`.
     - `notifications`: `REVOKE UPDATE ...; GRANT UPDATE (read_at) ON public.notifications TO authenticated;` + `trg_notifications_guard`.
   - **Trigger-Guarded Owner-Editable Tables:**
     - `profiles`: owner `UPDATE` guarded by `trg_profiles_guard` (protects `id`, `status`, `created_at`; validates `active_user_role` against `user_roles`).
     - `teacher_profiles`: owner `UPDATE` guarded by `trg_teacher_profiles_guard` (protects `user_id`, `verification_status`, `verified_at`, `verified_by`, `rejection_reason`, `created_at`).
3. **Role Escalation Prevention & Auditability (`Parent / Teacher / Admin / Super Admin`):**
   - `user_roles` and `admin_permissions` enforce `has_role('super_admin')` across `INSERT`, `UPDATE`, and `DELETE` (`RLS_SECURITY_MATRIX_V1.5.2.md` §3C #2–3).
   - Limited `admin` without specific `admin_permissions` keys (`teachers.verify`, `users.manage`, `payments.read`, `payments.refund`, `support.manage`, `reviews.moderate`, `matching.manage`) cannot mutate protected admin domains (`RLS_SECURITY_MATRIX_V1.5.2.md` §3C).
   - `trg_audit_sensitive_role_change` logs all `user_roles` / `admin_permissions` changes to `admin_audit_logs`; `trg_admin_audit_logs_immutable` rejects `UPDATE` / `DELETE` even by `service_role`.
4. **Audit Status:** All RLS policies and grants are **Unverified** at runtime until `0001`–`0007` are written and `pgTAP` suites execute.

---

## 5. RPC and `SECURITY DEFINER` Audit

*Source: [RLS_SECURITY_MATRIX_V1.5.2.md](file:///f:/Home%20Tutorly/docs/security/RLS_SECURITY_MATRIX_V1.5.2.md) §2; [DATABASE_SCHEMA_V1.3.md](file:///f:/Home%20Tutorly/docs/database/DATABASE_SCHEMA_V1.3.md) §4.*

1. **`search_path` & Ownership Standard (`V1.5.2`):**
   - Every `SECURITY DEFINER` function (8 user-callable helpers/RPCs, 1 `service_role` RPC, 10 trigger functions) must be owned by `postgres`, declare `SET search_path = ''`, and fully schema-qualify all objects (`public.*`, `auth.uid()`, `pg_catalog.*`, `extensions.*`).
2. **`EXECUTE` Privilege Segregation:**
   - `PUBLIC` and `anon` hold **zero** `EXECUTE` grants on all 19 `SECURITY DEFINER` functions.
   - `authenticated` holds `EXECUTE` only on: `current_user_is_active()`, `has_role(public.app_role)`, `is_admin()`, `has_admin_permission(text)`, `is_conversation_participant(uuid)`, `is_contact_unlocked(uuid)`, `get_unlocked_parent_contact(uuid)`, and `list_approved_teachers(...)`.
   - `process_razorpay_capture_webhook(...)` is granted **exclusively to `service_role`**.
   - All 10 trigger functions revoke `EXECUTE` from `PUBLIC`, `anon`, and `authenticated`.
3. **Contact Protection RPC (`get_unlocked_parent_contact(p_match_id uuid)`):**
   - Documented checks (`DATABASE_SCHEMA_V1.3.md` §4): (1) `auth.uid() IS NOT NULL`, (2) `public.current_user_is_active()`, (3) `matches.teacher_id = auth.uid()`, (4) `EXISTS (SELECT 1 FROM public.teacher_unlocks WHERE match_id = p_match_id AND teacher_id = auth.uid())`; raises `42501` otherwise (`DATABASE_SECURITY_TEST_PLAN_V1.5.2.md` §3). Returns allowlisted parent name, phone, email, and matched service address only.
4. **Audit Status:** Because no `.sql` definitions exist in `supabase/migrations/`, function bodies, exact parameter lists (`list_approved_teachers`, `is_contact_unlocked`), and actual `proconfig` / `proowner` catalog states remain **Unverified**.

---

## 6. Payment and Refund Audit

*Source: [RAZORPAY_PAYMENT_FLOW_V1.5.2.md](file:///f:/Home%20Tutorly/docs/payments/RAZORPAY_PAYMENT_FLOW_V1.5.2.md) §1–§3; [DATABASE_SCHEMA_V1.5.md](file:///f:/Home%20Tutorly/docs/database/DATABASE_SCHEMA_V1.5.md) §2.*

1. **Order Creation & Idempotency (`create-payment-order`):**
   - Teacher-pays model (`APPROVED_BUSINESS_DECISIONS_V1.2.md` §1 #3); server reads `system_settings['contact_unlock_pricing']` (`currency = 'INR'`, `amount_minor > 0`; fails closed with `422`).
   - `uq_payment_orders_idempotency` + `uq_payment_orders_active_match` deduplicate both client retries and parallel multi-key taps, returning the existing non-expired active order without creating a second Razorpay order.
   - Expired (`expires_at <= now()`), payment-failed, and cancelled checkout intents transition to `status = 'failed'`, releasing `uq_payment_orders_active_match` so a new checkout intent with a new UUIDv4 `client_idempotency_key` can proceed.
2. **Webhook Security & Atomic Unlock (`razorpay-webhook` + `process_razorpay_capture_webhook`):**
   - Raw-byte `Uint8Array` HMAC-SHA256 verification against `X-Razorpay-Signature` with constant-time XOR comparison; rejects invalid signatures with HTTP `401` before any DB write.
   - `process_razorpay_capture_webhook` locks `payment_webhooks` and `payment_orders` `FOR UPDATE`, validates `event_type IN ('payment.captured', 'order.paid')`, `currency = 'INR'`, and `amount_minor = v_order.amount_minor`, handles out-of-order `order.paid` (`'already_captured'`), ignores processed duplicates (`'duplicate_ignored'`), supports failed-run replay (`processed_at IS NULL`), and atomically writes `payment_transactions`, `payment_orders` (`'captured'`), `teacher_unlocks`, `matches` (`'contact_unlocked'`), and `match_status_history`.
3. **Unlock & Refund Safety:**
   - `trg_teacher_unlocks_verify_captured` blocks unlocks on unpaid orders (`23514`); `trg_teacher_unlocks_immutable` blocks `UPDATE`/`DELETE` (`42501`).
   - `trg_refunds_validate_total` enforces `refunds.transaction_id` immutability (`23514`), locks `payment_transactions` `FOR UPDATE`, rejects non-captured transactions (`23514`), and sums `status IN ('requested', 'processing', 'succeeded')` excluding `OLD.id` on `UPDATE` (`AND (TG_OP = 'INSERT' OR r.id <> OLD.id)`). `uq_refunds_active_tx` prevents parallel in-flight duplicate refund requests.
4. **Audit Status:** All Edge Function code (`create-payment-order`, `razorpay-webhook`, `process-refund`) and SQL triggers are **Unverified** (not yet authored or executed).

---

## 7. Storage Security Audit

*Source: [RLS_SECURITY_MATRIX_V1.5.2.md](file:///f:/Home%20Tutorly/docs/security/RLS_SECURITY_MATRIX_V1.5.2.md) §4; [STORAGE_ARCHITECTURE.md](file:///f:/Home%20Tutorly/docs/database/STORAGE_ARCHITECTURE.md) §1–§3.*

1. **Bucket Configuration:** All 4 buckets are private (`public = false`): `profile-avatars` (`2 MiB`, JPEG/PNG/WebP), `teacher-documents` (`5 MiB`, PDF/JPEG/PNG), `qualification-certificates` (`5 MiB`, PDF/JPEG/PNG), `support-attachments` (`5 MiB`, JPEG/PNG/WebP/PDF).
2. **Ownership & Document Immutability Policies:**
   - `INSERT`: folder `[1] = auth.uid()::text` (plus `has_role('teacher')` for `teacher-documents` & `qualification-certificates`).
   - `SELECT`: owner folder OR authorized admin (`teachers.verify` / `support.manage` / `is_admin()`). Cross-user `profile-avatars` access uses short-lived signed URLs minted by a `service_role` Edge Function, never relaxing `storage.objects` `SELECT` RLS.
   - `UPDATE` (`USING` & `WITH CHECK` on folder `[1]`) & `DELETE`: owner only, **blocked** for `teacher-documents` and `qualification-certificates` once `public.teacher_documents.status = 'approved'`, and **blocked** for `support-attachments` once the ticket is `'resolved'` or `'closed'`.
3. **Audit Status:** Bucket creation (`0007`), `storage.objects` policy behavior, and Storage HTTP API MIME/size enforcement remain **Unverified**.

---

## 8. Test Coverage Mapping (All 76 `pgTAP` Assertions)

> **Runtime Execution Status:** **All 76 assertions are `Unverified`** (`0 Executed / 0 Passed` — pending `0001`–`0007` migrations and `supabase test db`).

### 8.1 Suite 01 — [01_rls_coverage_and_ownership.test.sql](file:///f:/Home%20Tutorly/supabase/tests/database/01_rls_coverage_and_ownership.test.sql) (`plan(29)`)

| # | Assertion Summary | Expected Result / SQLSTATE | Schema / Security Requirement | Source Document & Section | Runtime Status |
|---|---|---|---|---|---|
| 01.1 | Count of intended `public` tables (`r`/`p`, non-partition, non-ext) = 30 | `is(..., 30)` | 30-table inventory completeness | `DATABASE_SCHEMA_V1.5.md` §1 | Unverified |
| 01.2 | Count of intended `public` tables with `relrowsecurity = false` = 0 | `is(..., 0)` | RLS enabled on all 30 tables | `RLS_SECURITY_MATRIX_V1.5.2.md` §3C | Unverified |
| 01.3 | Parent A insert `tuition_requirements` with Parent B `address_id` | `throws_ok('23503')` | Composite `FK (address_id, parent_id)` | `DATABASE_SCHEMA_V1.2.md` §3 | Unverified |
| 01.4 | Insert `matches` with wrong `parent_id` vs requirement owner | `throws_ok('23503')` | Composite `FK (requirement_id, parent_id)` | `DATABASE_SCHEMA_V1.2.md` §3 | Unverified |
| 01.5 | Insert `matches` where `parent_id = teacher_id` | `throws_ok('23514')` | `CHECK (parent_id <> teacher_id)` | `DATABASE_SCHEMA_V1.2.md` §3 | Unverified |
| 01.6 | Insert zero-amount `contact_unlock_pricing` in `system_settings` | `throws_ok('23514')` | `trg_system_settings_validate_pricing` | `DATABASE_SCHEMA_V1.3.md` §2 | Unverified |
| 01.7 | Parent B `SELECT` Parent A `parent_addresses` | `is_empty` | `parent_addresses` `SELECT` RLS | `RLS_SECURITY_MATRIX_V1.5.2.md` §3C #5 | Unverified |
| 01.8 | Parent B `UPDATE` Parent A `tuition_requirements` | `is_empty` | `tuition_requirements` `UPDATE` RLS | `RLS_SECURITY_MATRIX_V1.5.2.md` §3C #13 | Unverified |
| 01.9 | Teacher B (non-participant) `SELECT` `messages` | `is_empty` | `messages` `SELECT` RLS + `is_conversation_participant` | `RLS_SECURITY_MATRIX_V1.5.2.md` §3C #25 | Unverified |
| 01.10 | Teacher B (non-participant) `INSERT` into `messages` | `throws_ok('42501')` | `messages` `INSERT` RLS | `RLS_SECURITY_MATRIX_V1.5.2.md` §3C #25 | Unverified |
| 01.11 | Parent A `UPDATE conversation_participants.last_read_at` | `lives_ok` | `GRANT UPDATE (last_read_at)` + RLS | `RLS_SECURITY_MATRIX_V1.5.2.md` §3A, §3C #24 | Unverified |
| 01.12 | Parent A `UPDATE conversation_participants.user_id` | `throws_ok('42501')` | Column grant revocation + `trg_conversation_participants_guard` | `RLS_SECURITY_MATRIX_V1.5.2.md` §3A–3B; `DATABASE_SCHEMA_V1.5.md` §2 | Unverified |
| 01.13 | Parent A `UPDATE notifications.read_at` | `lives_ok` | `GRANT UPDATE (read_at)` + RLS | `RLS_SECURITY_MATRIX_V1.5.2.md` §3A, §3C #26 | Unverified |
| 01.14 | Parent A `UPDATE notifications.title` | `throws_ok('42501')` | Column grant revocation + `trg_notifications_guard` | `RLS_SECURITY_MATRIX_V1.5.2.md` §3A–3B; `DATABASE_SCHEMA_V1.5.md` §2 | Unverified |
| 01.15 | Teacher A upload into own `teacher-documents` folder | `lives_ok` | `storage.objects` `INSERT` policy + bucket | `RLS_SECURITY_MATRIX_V1.5.2.md` §4A–4B | Unverified |
| 01.16 | Teacher B upload into Teacher A `teacher-documents` folder | `throws_ok('42501')` | `storage.objects` folder ownership `INSERT` policy | `RLS_SECURITY_MATRIX_V1.5.2.md` §4B | Unverified |
| 01.17 | Teacher B `DELETE` Teacher A existing object in `storage.objects` | `is_empty` | `storage.objects` `DELETE` owner isolation | `RLS_SECURITY_MATRIX_V1.5.2.md` §4B | Unverified |
| 01.18 | Teacher A `DELETE` own approved doc in `storage.objects` | `is_empty` | Approved verification doc lock on `DELETE` | `RLS_SECURITY_MATRIX_V1.5.2.md` §4B | Unverified |
| 01.19 | Teacher A `UPDATE` metadata on approved doc in `storage.objects` | `is_empty` | Approved verification doc lock on `UPDATE` | `RLS_SECURITY_MATRIX_V1.5.2.md` §4B | Unverified |
| 01.20 | Teacher A `UPDATE` `name` (path) on approved doc in `storage.objects` | `is_empty` | Approved verification doc path-rename lock | `RLS_SECURITY_MATRIX_V1.5.2.md` §4B | Unverified |
| 01.21 | Teacher A `UPDATE teacher_documents.storage_path` | `is_empty` | `teacher_documents` `UPDATE` requires `teachers.verify` | `RLS_SECURITY_MATRIX_V1.5.2.md` §3C #12 | Unverified |
| 01.22 | Teacher B `SELECT` Teacher A private `storage.objects` row | `is_empty` | `storage.objects` `SELECT` policy | `RLS_SECURITY_MATRIX_V1.5.2.md` §4B | Unverified |
| 01.23 | Teacher B `SELECT` Teacher A private `teacher_documents` row | `is_empty` | `teacher_documents` `SELECT` RLS | `RLS_SECURITY_MATRIX_V1.5.2.md` §3C #12 | Unverified |
| 01.24 | Limited admin without `teachers.verify` `SELECT` `storage.objects` | `is_empty` | `storage.objects` `SELECT` requires `teachers.verify` | `RLS_SECURITY_MATRIX_V1.5.2.md` §4B | Unverified |
| 01.25 | Verification admin with `teachers.verify` `SELECT` `storage.objects` | `is(..., 1)` | Authorized admin doc read (`storage.objects`) | `RLS_SECURITY_MATRIX_V1.5.2.md` §4B | Unverified |
| 01.26 | Verification admin with `teachers.verify` `SELECT` `teacher_documents` | `is(..., 1)` | Authorized admin doc read (`teacher_documents`) | `RLS_SECURITY_MATRIX_V1.5.2.md` §3C #12 | Unverified |
| 01.27 | `anon` and `authenticated` lack `CREATE` on `public` | `is(..., true)` | Schema anti-shadowing privilege control | `RLS_SECURITY_MATRIX_V1.5.2.md` §1 | Unverified |
| 01.28 | All `public` `SECURITY DEFINER` functions owned by `postgres` with `search_path=''` | `is(..., 0)` | `SECURITY DEFINER` `search_path` & ownership hardening | `RLS_SECURITY_MATRIX_V1.5.2.md` §2 | Unverified |
| 01.29 | `anon` lacks `EXECUTE` on all `SECURITY DEFINER` fns; `authenticated` lacks webhook RPC | `is(..., 0)` | `EXECUTE` least-privilege grants | `RLS_SECURITY_MATRIX_V1.5.2.md` §2 | Unverified |

### 8.2 Suite 02 — [02_auth_rpc_and_admin_escalation.test.sql](file:///f:/Home%20Tutorly/supabase/tests/database/02_auth_rpc_and_admin_escalation.test.sql) (`plan(25)`)

| # | Assertion Summary | Expected Result / SQLSTATE | Schema / Security Requirement | Source Document & Section | Runtime Status |
|---|---|---|---|---|---|
| 02.1 | `anon` executes `get_unlocked_parent_contact` | `throws_ok('42501')` | `REVOKE EXECUTE` from `PUBLIC`/`anon` | `DATABASE_SCHEMA_V1.3.md` §4; `RLS_SECURITY_MATRIX_V1.5.2.md` §2 | Unverified |
| 02.2 | Teacher A calls `get_unlocked_parent_contact` before unlock | `throws_ok('42501')` | `EXISTS (... teacher_unlocks ...)` check | `DATABASE_SCHEMA_V1.3.md` §4; `TEST_PLAN_V1.5.2.md` §3 | Unverified |
| 02.3 | Teacher A calls `get_unlocked_parent_contact` after valid unlock | `is(..., 1)` | Authorized unlocked contact projection | `DATABASE_SCHEMA_V1.3.md` §4 | Unverified |
| 02.4 | Non-matching Teacher B calls `get_unlocked_parent_contact` | `throws_ok('42501')` | `matches.teacher_id = auth.uid()` check | `DATABASE_SCHEMA_V1.3.md` §4; `TEST_PLAN_V1.5.2.md` §3 | Unverified |
| 02.5 | Suspended user calls `get_unlocked_parent_contact` on own unlocked match | `throws_ok('42501')` | `current_user_is_active()` check | `DATABASE_SCHEMA_V1.3.md` §4; `TEST_PLAN_V1.5.2.md` §3 | Unverified |
| 02.6 | Non-admin updates own `profiles.status` to `'active'` | `throws_ok('42501')` | `trg_profiles_guard` | `DATABASE_SCHEMA_V1.1.md` §2; `RLS_SECURITY_MATRIX_V1.5.2.md` §3B | Unverified |
| 02.7 | Normal user `INSERT`s `'admin'` into `user_roles` | `throws_ok('42501')` | `user_roles` `INSERT` RLS (`has_role('super_admin')`) | `RLS_SECURITY_MATRIX_V1.5.2.md` §3C #2 | Unverified |
| 02.8 | Normal user `UPDATE`s own `user_roles` row to `'super_admin'` | `is_empty` | `user_roles` `UPDATE` RLS (`has_role('super_admin')`) | `RLS_SECURITY_MATRIX_V1.5.2.md` §3C #2 | Unverified |
| 02.9 | Teacher updates own `teacher_profiles.verification_status` | `throws_ok('42501')` | `trg_teacher_profiles_guard` | `DATABASE_SCHEMA_V1.1.md` §4; `RLS_SECURITY_MATRIX_V1.5.2.md` §3B | Unverified |
| 02.10 | Limited admin `INSERT`s `'super_admin'` into `user_roles` | `throws_ok('42501')` | `user_roles` `INSERT` RLS (`has_role('super_admin')`) | `RLS_SECURITY_MATRIX_V1.5.2.md` §3C #2 | Unverified |
| 02.11 | Limited admin `UPDATE`s own `user_roles` to `'super_admin'` | `is_empty` | `user_roles` `UPDATE` RLS (`has_role('super_admin')`) | `RLS_SECURITY_MATRIX_V1.5.2.md` §3C #2 | Unverified |
| 02.12 | Limited admin self-grants `'teachers.verify'` in `admin_permissions` | `throws_ok('42501')` | `admin_permissions` `INSERT` RLS (`has_role('super_admin')`) | `RLS_SECURITY_MATRIX_V1.5.2.md` §3C #3 | Unverified |
| 02.13 | Limited admin without `teachers.verify` approves `teacher_documents` | `is_empty` | `teacher_documents` `UPDATE` RLS (`has_admin_permission('teachers.verify')`) | `RLS_SECURITY_MATRIX_V1.5.2.md` §3C #12 | Unverified |
| 02.14 | `teacher_documents.status` remains `'pending'` after denied update | `is(..., 'pending')` | Row integrity verification | `RLS_SECURITY_MATRIX_V1.5.2.md` §3C #12 | Unverified |
| 02.15 | Super admin grants permission in `admin_permissions` -> audit row logged | `is(..., 1)` | `trg_audit_sensitive_role_change` (`INSERT`) | `RLS_SECURITY_MATRIX_V1.5.2.md` §2, §3B | Unverified |
| 02.16 | Super admin revokes permission in `admin_permissions` -> audit row logged | `is(..., 2)` | `trg_audit_sensitive_role_change` (`DELETE`) | `RLS_SECURITY_MATRIX_V1.5.2.md` §2, §3B | Unverified |
| 02.17 | Super admin assigns role in `user_roles` -> audit row logged | `is(..., 1)` | `trg_audit_sensitive_role_change` (`INSERT`) | `RLS_SECURITY_MATRIX_V1.5.2.md` §2, §3B | Unverified |
| 02.18 | Super admin revokes role via `user_roles.revoked_at` -> audit row logged | `is(..., 2)` | `trg_audit_sensitive_role_change` (`UPDATE`) | `RLS_SECURITY_MATRIX_V1.5.2.md` §2, §3B | Unverified |
| 02.19 | Limited admin `INSERT` into `admin_audit_logs` | `throws_ok('42501')` | `admin_audit_logs` `INSERT` revoked/denied | `RLS_SECURITY_MATRIX_V1.5.2.md` §3C #29 | Unverified |
| 02.20 | Limited admin `UPDATE` existing `admin_audit_logs` | `throws_ok('42501')` | `admin_audit_logs` `UPDATE` revoked/denied | `RLS_SECURITY_MATRIX_V1.5.2.md` §3C #29 | Unverified |
| 02.21 | Limited admin `DELETE` existing `admin_audit_logs` | `throws_ok('42501')` | `admin_audit_logs` `DELETE` revoked/denied | `RLS_SECURITY_MATRIX_V1.5.2.md` §3C #29 | Unverified |
| 02.22 | Super admin `UPDATE` existing `admin_audit_logs` | `throws_ok('42501')` | `admin_audit_logs` `UPDATE` revoked/denied | `RLS_SECURITY_MATRIX_V1.5.2.md` §3C #29 | Unverified |
| 02.23 | Super admin `DELETE` existing `admin_audit_logs` | `throws_ok('42501')` | `admin_audit_logs` `DELETE` revoked/denied | `RLS_SECURITY_MATRIX_V1.5.2.md` §3C #29 | Unverified |
| 02.24 | `service_role` `UPDATE` existing `admin_audit_logs` | `throws_ok('42501')` | `trg_admin_audit_logs_immutable` | `RLS_SECURITY_MATRIX_V1.5.2.md` §2, §3B | Unverified |
| 02.25 | `service_role` `DELETE` existing `admin_audit_logs` | `throws_ok('42501')` | `trg_admin_audit_logs_immutable` | `RLS_SECURITY_MATRIX_V1.5.2.md` §2, §3B | Unverified |

### 8.3 Suite 03 — [03_payments_webhooks_and_refunds.test.sql](file:///f:/Home%20Tutorly/supabase/tests/database/03_payments_webhooks_and_refunds.test.sql) (`plan(22)`)

| # | Assertion Summary | Expected Result / SQLSTATE | Schema / Security Requirement | Source Document & Section | Runtime Status |
|---|---|---|---|---|---|
| 03.1 | Duplicate `(user_id, match_id, purpose, client_idempotency_key)` | `throws_ok('23505')` | `uq_payment_orders_idempotency` | `DATABASE_SCHEMA_V1.5.md` §2 | Unverified |
| 03.2 | Second active order on same `(match_id, purpose)` with new key | `throws_ok('23505')` | `uq_payment_orders_active_match` | `DATABASE_SCHEMA_V1.5.md` §2 | Unverified |
| 03.3 | Insert `teacher_unlocks` linked to `created` (unpaid) `payment_orders` | `throws_ok('23514')` | `trg_teacher_unlocks_verify_captured` | `DATABASE_SCHEMA_V1.2.md` §3 | Unverified |
| 03.4 | `anon` executes `process_razorpay_capture_webhook` | `throws_ok('42501')` | `REVOKE EXECUTE` from `anon` | `RLS_SECURITY_MATRIX_V1.5.2.md` §2 | Unverified |
| 03.5 | `authenticated` executes `process_razorpay_capture_webhook` | `throws_ok('42501')` | `EXECUTE` restricted to `service_role` | `RLS_SECURITY_MATRIX_V1.5.2.md` §2 | Unverified |
| 03.6 | Webhook with mismatched `amount_minor` | `throws_ok('23514')` | `process_razorpay_capture_webhook` amount check | `RAZORPAY_PAYMENT_FLOW_V1.5.2.md` §2.2.5 | Unverified |
| 03.7 | Webhook with non-INR `currency` | `throws_ok('23514')` | `process_razorpay_capture_webhook` currency check | `RAZORPAY_PAYMENT_FLOW_V1.5.2.md` §2.2.3 | Unverified |
| 03.8 | Valid `payment.captured` webhook captures `order_rzp_1` | `is(..., 'processed')` | Atomic capture + transaction + unlock + match update | `RAZORPAY_PAYMENT_FLOW_V1.5.2.md` §2.2.7 | Unverified |
| 03.9 | Replay identical `(gateway, event_id)` | `is(..., 'duplicate_ignored')` | `payment_webhooks` `processed_at IS NOT NULL` check | `RAZORPAY_PAYMENT_FLOW_V1.5.2.md` §2.2.2 | Unverified |
| 03.10 | Out-of-order `order.paid` on captured `order_rzp_1` | `is(..., 'already_captured')` | `v_order.status = 'captured'` out-of-order guard | `RAZORPAY_PAYMENT_FLOW_V1.5.2.md` §2.2.6 | Unverified |
| 03.11 | Combined transaction + unlock count for `order_rzp_1` = 2 | `is(..., 2)` | No duplicate transaction or unlock created | `RAZORPAY_PAYMENT_FLOW_V1.5.2.md` §2.2.6–7 | Unverified |
| 03.12 | Replay interrupted webhook (`status='failed', processed_at IS NULL`) | `is(..., 'processed')` | Webhook recovery & reconciliation | `RAZORPAY_PAYMENT_FLOW_V1.5.2.md` §2.3 | Unverified |
| 03.13 | `DELETE` from `teacher_unlocks` | `throws_ok('42501')` | `trg_teacher_unlocks_immutable` | `DATABASE_SCHEMA_V1.2.md` §3; `RLS_SECURITY_MATRIX_V1.5.2.md` §2 | Unverified |
| 03.14 | Insert `refunds` against non-captured (`'failed'`) transaction | `throws_ok('23514')` | `trg_refunds_validate_total` (`v_tx.status = 'captured'`) | `RAZORPAY_PAYMENT_FLOW_V1.5.2.md` §3.2 | Unverified |
| 03.15 | Insert `refunds` exceeding remaining captured balance (`15000 > 14900`) | `throws_ok('23514')` | `trg_refunds_validate_total` balance cap | `RAZORPAY_PAYMENT_FLOW_V1.5.2.md` §3.3 | Unverified |
| 03.16 | `UPDATE refunds.amount_minor = 14900` (`5000 + 14900 = 19900`) | `lives_ok` | `OLD.id` exclusion (`r.id <> OLD.id`) on `UPDATE` | `RAZORPAY_PAYMENT_FLOW_V1.5.2.md` §3.3 | Unverified |
| 03.17 | `UPDATE refunds.amount_minor = 14901` (`5000 + 14901 > 19900`) | `throws_ok('23514')` | `trg_refunds_validate_total` `UPDATE` cap | `RAZORPAY_PAYMENT_FLOW_V1.5.2.md` §3.3 | Unverified |
| 03.18 | `UPDATE refunds.transaction_id` to another existing captured tx | `throws_ok('23514')` | `refunds.transaction_id` immutability | `DATABASE_SCHEMA_V1.5.md` §2; `RAZORPAY_PAYMENT_FLOW_V1.5.2.md` §3.1 | Unverified |
| 03.19 | Reuse old `client_idempotency_key` after prior `'failed'` order | `throws_ok('23505')` | `uq_payment_orders_idempotency` | `RAZORPAY_PAYMENT_FLOW_V1.5.2.md` §1.3–4 | Unverified |
| 03.20 | New checkout intent with fresh `client_idempotency_key` after `'failed'` | `lives_ok` | Partial index `uq_payment_orders_active_match` excludes `'failed'` | `RAZORPAY_PAYMENT_FLOW_V1.5.2.md` §1.4 | Unverified |
| 03.21 | Expired active-status order still blocks duplicate active order | `throws_ok('23505')` | `uq_payment_orders_active_match` prior to expiry turnover | `RAZORPAY_PAYMENT_FLOW_V1.5.2.md` §1.3b | Unverified |
| 03.22 | Transitioning expired order to `'failed'` allows new checkout intent | `lives_ok` | Expired order cleanup + fresh intent flow | `RAZORPAY_PAYMENT_FLOW_V1.5.2.md` §1.3b–4 | Unverified |

---

## 9. Missing Requirements

1. **SQL Migration Files (`0001`–`0007`) Are Completely Missing:** `supabase/migrations/` contains only [README.md](file:///f:/Home%20Tutorly/supabase/migrations/README.md).
2. **Edge Functions Are Missing:** Only [health-check/index.ts](file:///f:/Home%20Tutorly/supabase/functions/health-check/index.ts) exists (`create-payment-order`, `razorpay-webhook`, `verify-payment`, `process-refund`, `enable-user-role`, `admin-actions`, `dispatch-notification` do not exist).
3. **Unspecified RPC Signatures & Return Types:**
   - `list_approved_teachers(...)` parameters, filters, pagination, and exact returned columns are never defined in `DATABASE_SCHEMA_V1.1.md`–`V1.5.md` or `RLS_SECURITY_MATRIX_V1.5.2.md`.
   - `is_contact_unlocked(uuid)` parameter semantics (`p_match_id` vs `target_user_id`) differ between `RLS_SECURITY_MATRIX_V1.2.md` and `V1.3+` and lack a formal SQL body specification.
   - Controlled participant RPCs referenced in `RLS_SECURITY_MATRIX_V1.3.md` §3 #17 (`participants via controlled RPCs` for `matches` transitions) have no names, signatures, or authorization rules documented anywhere.
4. **Unspecified Triggers & Constraints:**
   - No `match_status` state-machine validation trigger or `AFTER INSERT OR UPDATE OF status ON matches` trigger for `match_status_history` is formally specified.
   - `admin_permissions.permission_key` has no formal `CHECK` constraint or enum locking the allowed keys (`BUSINESS_DECISIONS_REQUIRED.md` #9 remains unapproved).
   - `user_devices` (referenced in `DATABASE_SCHEMA.md` §1 and `BACKEND_ARCHITECTURE.md` §2 for FCM push tokens) is absent from the 30-table inventory.
5. **Unresolved Business Approvals (`APPROVED_BUSINESS_DECISIONS_V1.2.md` §2 & `BUSINESS_DECISIONS_REQUIRED.md`):**
   - Refund eligibility criteria & time window (#4 / §2.1).
   - Matching initiation workflow & status transition rules (#5 / §2.2).
   - Matching ranking weights (#6 / §2.3).
   - Final `parent_preferences` and `tuition_preferences` fields (#7 / §2.4).
   - Review eligibility (`active`/`completed` match required?) and pre- vs. post-moderation (`is_published` default) (#8 / §2.5).
   - Phone OTP SMS provider (#10 / §2.6).
   - Razorpay merchant credentials & webhook secret (§2.7).

---

## 10. Conflicts and Corrections Required

| # | Conflict / Issue | Source References | Required Correction |
|---|---|---|---|
| **C-01** | **Migration Ordering Conflict (`0004` vs `0005`)** | [SUPABASE_SETUP_V1.1.md](file:///f:/Home%20Tutorly/docs/development/SUPABASE_SETUP_V1.1.md) §2 & [CRITICAL_ISSUES.md](file:///f:/Home%20Tutorly/docs/audit/CRITICAL_ISSUES.md) `CRIT-02` place `payment_orders` in `0004` and `matches` in `0005`; `DATABASE_SCHEMA_V1.2.md` §1, `DATABASE_SCHEMA_V1.3.md` §1, and `DATABASE_SECURITY_TEST_PLAN_V1.5.2.md` §5 place `matches` in `0004` and `payment_orders` in `0005`. | Follow `V1.2`–`V1.5` (`matches` in `0004` before `payment_orders` in `0005` because `payment_orders.match_id -> matches(id)`); mark `SUPABASE_SETUP_V1.1.md` §2 superseded. |
| **C-02** | **PostgreSQL Major Version Mismatch (`15` vs `17`)** | [supabase/config.toml](file:///f:/Home%20Tutorly/supabase/config.toml) line 16 has `major_version = 15`; `DATABASE_SCHEMA_V1.3.md` header and `SUPABASE_SETUP_V1.1.md` §1 specify PostgreSQL `17`. | Update `major_version = 17` in `supabase/config.toml` (`CRIT-09`) before local `supabase start`. |
| **C-03** | **Dart Models Out of Sync with DB Schema** | `packages/hometutorly_models`: `UserRole` omits `super_admin`; `AppUser` requires non-null `email` and single `role`, contradicting `profiles` (`email NULL`) and `user_roles` (`AUTHENTICATION_ARCHITECTURE_V1.1.md` §3; `CRIT-06`). | Update `hometutorly_models` alongside DB implementation. |
| **C-04** | **Edge Function Naming & Deprecated `unlock-contact`** | `BACKEND_ARCHITECTURE.md` §1 lists `payment-webhook` and client-called `unlock-contact`; `RAZORPAY_PAYMENT_FLOW_V1.5.2.md` §1–§2 replaces them with `razorpay-webhook` and server-side atomic unlock inside `process_razorpay_capture_webhook`. | Align `BACKEND_ARCHITECTURE.md` to `razorpay-webhook` and remove client-callable `unlock-contact`. |
| **C-05** | **`DATABASE_SCHEMA_V1.5.md` Lacks `V1.5.2` Trigger & DDL Consolidation** | `DATABASE_SCHEMA_V1.5.md` §2 uses `id <> NEW.id` in `trg_refunds_validate_total` and omits `trg_admin_audit_logs_immutable`, while `RAZORPAY_PAYMENT_FLOW_V1.5.2.md` §3 uses `(TG_OP = 'INSERT' OR r.id <> OLD.id)` and `RLS_SECURITY_MATRIX_V1.5.2.md` adds `trg_admin_audit_logs_immutable`. | Consolidate full 30-table DDL and `V1.5.2` triggers into one authoritative schema spec before authoring `0001`–`0007`. |
| **C-06** | **Audit Trigger `actor_id NOT NULL` vs. Superuser Fixture Seeding** | `DATABASE_SCHEMA.md` §10 requires `admin_audit_logs.actor_id NOT NULL FK -> profiles(id)`; `RLS_SECURITY_MATRIX_V1.5.2.md` §3B notes fallback `COALESCE(auth.uid(), NEW.granted_by, OLD.granted_by, NEW.user_id, OLD.user_id)`. | Ensure `0006` implements that exact fallback (or nullable system actor) so bootstrap seeds and `pgTAP` fixtures do not fail with `23502`. |
| **C-07** | **`storage.objects` `owner` / `owner_id` Column Parity** | All three `pgTAP` suites insert `(bucket_id, name, owner)` into `storage.objects`; Supabase Postgres 17 Storage schema (`owner` vs `owner_id`) is `Unverified` without `supabase start`. | Verify `storage.objects` column defaults/nullability on local Supabase Postgres 17 during first `supabase test db` run. |
| **C-08** | **Stale Historical Test Counts (`34` vs `76`)** | `PRE_MIGRATION_AUDIT_V1.5.md` and `DATABASE_SECURITY_TEST_PLAN_V1.5.md` still cite `34` assertions; active `V1.5.2` files contain `76` assertions. | Treat `DATABASE_SECURITY_TEST_PLAN_V1.5.2.md` as authoritative. |

---

## 11. Final Migration Readiness Status

### Verdict: **NOT READY FOR MIGRATION**

**Blocking Gates Required Before Writing/Running `0001`–`0007`:**
1. Resolve open business approvals (`refund eligibility/window`, `match workflow transitions`, `preference fields`, `review moderation`, `allowed admin permission_keys`, `OTP provider`, `Razorpay credentials`).
2. Reconcile `C-01`–`C-05` across specifications (especially `major_version = 17` in `supabase/config.toml`, full consolidated column DDL for all 30 tables, and formal SQL signatures for `list_approved_teachers`, `is_contact_unlocked`, and match-transition RPCs).
3. Author `0001`–`0007` SQL migrations in `supabase/migrations/` and required Edge Functions (`create-payment-order`, `razorpay-webhook`, `process-refund`, `enable-user-role`).
4. Execute `supabase start`, `supabase db reset`, `supabase test db` (**all 76 `pgTAP` assertions passing**), Deno Edge Function HMAC tests, and multi-session `FOR UPDATE` concurrency tests locally.
