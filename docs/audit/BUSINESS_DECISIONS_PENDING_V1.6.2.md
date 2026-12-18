# Home Tutorly — Business Decisions Classification & Approval Boundaries (V1.6.2)

> **Purpose:** Preserves Category A approved rules, documents Category B technical resolutions, and defines strict implementation boundaries for Category C **`PENDING APPROVAL`** decisions.  
> **Sources:** [APPROVED_BUSINESS_DECISIONS_V1.2.md](file:///f:/Home%20Tutorly/docs/audit/APPROVED_BUSINESS_DECISIONS_V1.2.md) | [BUSINESS_DECISIONS_REQUIRED.md](file:///f:/Home%20Tutorly/docs/audit/BUSINESS_DECISIONS_REQUIRED.md) | [BUSINESS_DECISIONS_PENDING_V1.6.1.md](file:///f:/Home%20Tutorly/docs/audit/BUSINESS_DECISIONS_PENDING_V1.6.1.md)

---

## 1. Category A — Already Approved (Preserved Unchanged)

| # | Approved Business Rule | Verification in V1.6.2 |
|---|---|---|
| **A-01** | Parent registration is **FREE**. | `parent_profiles` / onboarding requires no `payment_orders`. |
| **A-02** | Teacher registration & verification are **FREE**. | `teacher_profiles` / `teacher_documents` require no `payment_orders`. |
| **A-03** | **Teacher pays** to unlock Parent contact details. | Composite FKs bind `payment_orders.user_id` and `teacher_unlocks.teacher_id` to `matches.teacher_id`. |
| **A-04** | **Super Admin** controls unlock price in **INR minor units (paise)**. | `system_settings['contact_unlock_pricing']` guarded by `has_role('super_admin')` and `trg_system_settings_validate_pricing`. |
| **A-05** | **Razorpay** is the proposed payment gateway. | Schema/webhook architecture tailored to Razorpay (`C-08` credentials pending). |

---

## 2. Category B — Technically Resolvable (Does Not Alter Business Behavior)

| # | Item | V1.6.2 Technical Resolution |
|---|---|---|
| **B-01** | `user_devices` FCM table | Explicitly deferred to `0008_user_devices.sql` post-V1.6.2 (preserves 30-table core). |
| **B-02** | `supabase/config.toml` Postgres version | Must update `major_version = 17` before `supabase start` (`DISC-01`). |
| **B-03** | `admin_audit_logs.actor_id` fallback | `trg_audit_sensitive_role_change` and `trg_payment_late_capture_audit` resolve `actor_id` without null-FK failure during bootstrap/webhooks (`C-06` / `DISC-05`). |
| **B-04** | Expired / cancelled orders | Transition to existing `payment_status = 'failed'` to release `uq_payment_orders_active_match`. |
| **B-05** | Late capture on `'failed'` order | Keep order `'failed'`, create `0` unlocks, record `payment_transactions` evidence, return `'late_capture_manual_review'`. |
| **B-06** | `gateway_payment_id` reuse guard | `RETURNING id` + `FOR UPDATE` conflict check rejects cross-order reuse with `23514`. |
| **B-07** | Forward-reference elimination | `trg_matches_verify_unlock` placed in `0005`; `trg_payment_late_capture_audit` placed in `0006` (`DISC-05`). |
| **B-08** | Default & schema privileges | Added `ALTER DEFAULT PRIVILEGES` for both `CURRENT_USER` and `postgres`, plus catalog verification on `auth`/`storage`/`extensions` (`DISC-03`). |

---

## 3. Category C — Pending Business Owner Approval (`PENDING APPROVAL`)

| # | Pending Decision | Current Safe Default | What Is Blocked | Exact Decision Required From Business Owner | Technical Work That CAN Proceed Without Approval |
|---|---|---|---|---|---|
| **C-01** | **Refund Eligibility, Window & Late-Capture Handling** | DB enforces captured-only + cap (`trg_refunds_validate_total`); late captures hold in `'late_capture_manual_review'` (`0` auto-unlocks, `0` auto-refunds). | Finalizing `process-refund` business eligibility checks and automated vs. manual disposition of late-captured orders. | Define eligible refund reasons (e.g., invalid parent phone, duplicate charge, late capture), refund request window (N days), and whether late captures are refunded automatically or manually unlocked by admin. | Author `0005` `refunds` table, `uq_refunds_active_tx`, `trg_refunds_validate_total`, and `pgTAP` cap/immutability tests. |
| **C-02** | **Matching Initiation & Parent/Teacher Transition Rules** | `transition_match_status(...)` **fails closed (`42501`)** for Parent & Teacher actors; only `matching.manage` admin & `service_role` transitions are active. | Enabling direct Parent/Teacher match state transitions in `transition_match_status(...)` and UI match action flows. | Approve matching initiation mode (Hybrid vs. Admin-curated vs. Parent/Teacher-initiated) and exact allowed transitions per role (`parent_interested`, `teacher_accepted`, `rejected`, `cancelled`, `active`, `completed`). | Author `0004` `matches`, `match_status_history`, terminal lock trigger, history triggers, and fail-closed `transition_match_status(...)`; author `0005` `trg_matches_verify_unlock`. |
| **C-03** | **Matching Ranking Weights** | `matches.match_score numeric(5,2)` column exists; `list_approved_teachers` uses hard safety filters only (`approved`, `active`, `is_accepting_students`). | Implementing candidate ranking formula inside matching RPC / Edge Function. | Approve scoring weights (e.g., distance, subject/grade overlap, budget fit, availability overlap) and max candidates per requirement. | Author `0003`/`0004` spatial/subject indexes and `list_approved_teachers(...)` discovery RPC. |
| **C-04** | **Final Parent & Tuition Preference Fields** | `parent_preferences` & `tuition_preferences` contain baseline nullable columns (`preferred_tutor_gender`, `preferred_mode`/`mode`, `preferred_language`, `max_distance_km`, `preferred_days`, `preferred_time_slot`). | Tightening `NOT NULL` / `CHECK` constraints or adding/removing preference columns in Flutter forms & DB. | Confirm final list of preference fields, whether each is required or optional, and allowed values for gender/mode/language. | Author baseline nullable tables in `0003`–`0004` (any extra fields/constraints can be added cleanly via additive migration `0008+`). |
| **C-05** | **Review Eligibility & Moderation Policy** | `reviews.is_published` defaults **`false`** (fail-closed pre-moderated); `INSERT` RLS requires `reviewer_id = auth.uid()`, `reviewer <> reviewee`, and verified match participant; `reviews.moderate` controls publishing. | Switching default to auto-published (`true`) or relaxing/tightening match-status prerequisite (`active`/`completed` vs `contact_unlocked`). | Decide pre-moderation (`default false`) vs. post-moderation (`default true`) and exact required `matches.status` before a review can be submitted. | Author `0006` `reviews` table and fail-closed RLS (`is_published DEFAULT false`); flip default or tighten RLS in additive migration if Option A is chosen. |
| **C-06** | **Additional Admin Permission Keys** | `admin_permissions.permission_key` `CHECK` enforces the 7 RLS-mapped keys (`users.manage`, `teachers.verify`, `matching.manage`, `payments.read`, `payments.refund`, `support.manage`, `reviews.moderate`). | Granting/enforcing additional granular keys (e.g., `roles.manage`, `settings.read`, `audit.read`). | Confirm whether the 7 baseline keys suffice or additional keys must be included in `admin_permissions` `CHECK`. | Author `0002` `admin_permissions` with the 7 baseline keys (expandable safely via additive `ALTER TABLE ... DROP/ADD CONSTRAINT`). |
| **C-07** | **Phone OTP SMS Provider** | `profiles` supports nullable `email` + unique `phone`. | Configuring production Supabase Auth SMS provider & testing live OTP delivery. | Select SMS provider (`Twilio` / `MSG91` / `AWS SNS`) and supply DLT/sender IDs. | Author `0002` `profiles` + `handle_new_user()` and test Phone OTP fixtures locally via SQL/mock GoTrue. |
| **C-08** | **Razorpay Merchant Credentials & Secret** | Razorpay secrets isolated to Edge Function runtime env vars; zero secrets in repo/Flutter. | Running live/sandbox Razorpay checkout & live webhook signature tests against Razorpay API. | Provision test & live `RAZORPAY_KEY_ID`, `RAZORPAY_KEY_SECRET`, and `RAZORPAY_WEBHOOK_SECRET`. | Author `0005` schema/RPCs and run Deno HMAC-SHA256 tests with deterministic local test secrets. |
