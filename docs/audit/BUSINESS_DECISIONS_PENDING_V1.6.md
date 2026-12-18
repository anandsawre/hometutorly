# Home Tutorly — Business Decisions Classification & Pending Approvals (V1.6)

> **Purpose:** Resolves Phase 4 of the V1.6 Pre-Migration Specification by classifying all business rules into **(A) Approved**, **(B) Technically Resolvable**, and **(C) Pending Business Owner Approval** without inventing rules or credentials.  
> **Sources:** [APPROVED_BUSINESS_DECISIONS_V1.2.md](file:///f:/Home%20Tutorly/docs/audit/APPROVED_BUSINESS_DECISIONS_V1.2.md) | [BUSINESS_DECISIONS_REQUIRED.md](file:///f:/Home%20Tutorly/docs/audit/BUSINESS_DECISIONS_REQUIRED.md) | [PRE_MIGRATION_AUDIT_V1.0.md](file:///f:/Home%20Tutorly/docs/audit/PRE_MIGRATION_AUDIT_V1.0.md)

---

## 1. Category A — Already Approved (Preserved Unchanged)

| # | Decision Area | Approved Rule | Schema / Flow Implementation |
|---|---|---|---|
| **A-01** | Parent Registration | **FREE** | No payment order required for Parent onboarding (`parent_profiles`). |
| **A-02** | Teacher Registration & Verification | **FREE** | No payment order required for Teacher onboarding (`teacher_profiles`, `teacher_documents`). |
| **A-03** | Contact Unlock Payer | **Teacher pays** | `payment_orders.user_id` and `teacher_unlocks.teacher_id` bind to `matches.teacher_id` via composite FKs. |
| **A-04** | Unlock Pricing Control | **Configurable by Super Admin** | Stored in `system_settings['contact_unlock_pricing']` (`INR`, `amount_minor > 0`), validated by `trg_system_settings_validate_pricing`, snapshotted onto `payment_orders.amount_minor`. |
| **A-05** | Payment Gateway Architecture | **Razorpay (Proposed Gateway)** | `payment_orders` / `payment_transactions` / `payment_webhooks` schema & HMAC webhook flow tailored to Razorpay (live credentials pending C-08). |

---

## 2. Category B — Technically Resolvable (Recommended & Safe Without Altering Business Behavior)

| # | Technical Item | Recommendation Applied in V1.6 | Rationale & Safety Boundary |
|---|---|---|---|
| **B-01** | `user_devices` FCM Table | **Defer** to `0008_user_devices.sql` post-V1.6. | Preserves the authoritative **30-table** inventory (`0001`–`0007`) and `01.1`–`01.2` pgTAP assertions until FCM push provider/token schema is designed. |
| **B-02** | `supabase/config.toml` Postgres Version | Update `major_version = 17` before `supabase start`. | Matches remote Supabase `17.12.0.009` and `DATABASE_SCHEMA_V1.6.md` (`CRIT-09` / `C-02`). |
| **B-03** | `admin_audit_logs.actor_id` Bootstrap | Fallback `COALESCE(auth.uid(), NEW.granted_by, OLD.granted_by, NEW.user_id, OLD.user_id)` with `actor_source = 'system_bootstrap'` metadata when `auth.uid() IS NULL`. | Preserves `actor_id NOT NULL FK -> profiles(id)` while allowing test fixture seeding and initial `super_admin` bootstrap (`C-06`). |
| **B-04** | Expired / Cancelled Order Status | Transition expired/cancelled checkout orders to `payment_status = 'failed'`. | Avoids modifying the approved 7-value `payment_status` enum while releasing `uq_payment_orders_active_match`. |
| **B-05** | `admin_permissions.permission_key` Baseline | Enforce baseline `CHECK` over the **7 keys** actively referenced by V1.6 RLS (`users.manage`, `teachers.verify`, `matching.manage`, `payments.read`, `payments.refund`, `support.manage`, `reviews.moderate`). | Prevents typo-based privilege deadlocks while allowing additive expansion if `C-06` approves extra keys. |

---

## 3. Category C — Pending Business Owner Approval (`PENDING APPROVAL`)

> **Strict Rule:** None of the items below may be assumed approved or fabricated in production migrations or Edge Functions until explicit stakeholder sign-off.

| # | Decision Area | Source Reference | Current Safe Boundary in V1.6 | What Cannot Be Finalized Until Approval |
|---|---|---|---|---|
| **C-01** | **Refund Eligibility & Time Window** | `APPROVED_BUSINESS_DECISIONS_V1.2.md` §2.1; `BUSINESS_DECISIONS_REQUIRED.md` #4 | DB enforces captured-only + `amount_minor` cap (`trg_refunds_validate_total`); Edge Function `process-refund` gated behind `payments.refund`. | Automatic vs. admin-manual refund rules, dispute time window (N days), and non-refundable vs. invalid-contact eligibility inside `process-refund`. |
| **C-02** | **Matching Initiation Workflow & Participant Transitions** | `APPROVED_BUSINESS_DECISIONS_V1.2.md` §2.2; `BUSINESS_DECISIONS_REQUIRED.md` #5 | Direct `matches` `INSERT`/`UPDATE` restricted to `matching.manage` / `service_role`; `transition_match_status(...)` blocks `'contact_unlocked'` and terminal transitions (`23514`). | Whether matching is Hybrid (system-proposed + Parent/Teacher actions) or Admin-curated only, and exact participant state transitions allowed in `transition_match_status(...)`. |
| **C-03** | **Matching Ranking Weights** | `APPROVED_BUSINESS_DECISIONS_V1.2.md` §2.3; `BUSINESS_DECISIONS_REQUIRED.md` #6 | `matches.match_score numeric(5,2)` column exists and `list_approved_teachers` applies hard safety filters (`approved`, `active`, `is_accepting_students`). | Final ranking formula weights (e.g., proposed 40% distance / 25% subject / 20% budget / 15% availability) in the matching RPC/Edge Function. |
| **C-04** | **Parent & Tuition Preference Fields** | `APPROVED_BUSINESS_DECISIONS_V1.2.md` §2.4; `BUSINESS_DECISIONS_REQUIRED.md` #7; `DATABASE_SCHEMA_V1.1.md` §3, §5 | `parent_preferences` and `tuition_preferences` include baseline nullable columns (`preferred_tutor_gender`, `preferred_mode`/`mode`, `preferred_language`, `max_distance_km`, `preferred_days`, `preferred_time_slot`). | Mandatory vs. optional fields, enum/check values for `preferred_tutor_gender` / `preferred_language`, and whether `mode` requires strict `'home' | 'online' | 'both'` check. |
| **C-05** | **Review Eligibility & Moderation Mode** | `APPROVED_BUSINESS_DECISIONS_V1.2.md` §2.5; `BUSINESS_DECISIONS_REQUIRED.md` #8 | `reviews` enforces `rating BETWEEN 1 AND 5`, `reviewer_id <> reviewee_id`, `reviews.moderate` update RLS, and `super_admin` delete RLS. | `is_published` default (`true` post-moderated vs `false` pre-moderated) and whether `INSERT` RLS requires `matches.status IN ('active', 'completed')` vs `'contact_unlocked'`. |
| **C-06** | **Additional Admin Permission Keys** | `BUSINESS_DECISIONS_REQUIRED.md` #9 | 7 keys mapped to RLS policies (`B-05`); `super_admin` alone governs `user_roles` & `admin_permissions`. | Whether additional keys (e.g., `roles.manage`, `settings.read`, `audit.read`) are needed in `admin_permissions.permission_key` `CHECK` constraint. |
| **C-07** | **Phone OTP SMS Provider** | `APPROVED_BUSINESS_DECISIONS_V1.2.md` §2.6; `BUSINESS_DECISIONS_REQUIRED.md` #10 | `profiles` supports nullable `email` + unique `phone` (`CHECK (email IS NOT NULL OR phone IS NOT NULL)`). | Supabase Auth SMS provider selection (`Twilio` vs `MSG91` / `AWS SNS`) and DLT/template configuration. |
| **C-08** | **Razorpay Merchant Credentials & Webhook Secret** | `APPROVED_BUSINESS_DECISIONS_V1.2.md` §2.7 | Architecture & schema isolate secrets to Deno Edge Function environment variables only. | Live/Test `RAZORPAY_KEY_ID`, `RAZORPAY_KEY_SECRET`, and `RAZORPAY_WEBHOOK_SECRET` provisioning. |
