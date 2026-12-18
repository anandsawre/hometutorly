# Home Tutorly — Business Decisions Classification & Approval Boundaries (V1.6.3)

> **Purpose:** Preserves Category A approved rules, documents Category B V1.6.3 technical resolutions, and strictly separates Category C **`PENDING APPROVAL`** items (including unlocked contact PII exposure scope).  
> **Cross-References:** [DATABASE_SCHEMA_V1.6.3.md](file:///f:/Home%20Tutorly/docs/database/DATABASE_SCHEMA_V1.6.3.md) | [RAZORPAY_PAYMENT_FLOW_V1.6.3.md](file:///f:/Home%20Tutorly/docs/payments/RAZORPAY_PAYMENT_FLOW_V1.6.3.md) | [V1.6.3_FINAL_REVIEW_REPORT.md](file:///f:/Home%20Tutorly/docs/audit/V1.6.3_FINAL_REVIEW_REPORT.md)

---

## 1. Category A — Already Approved (Preserved Unchanged)

| # | Approved Business Rule | Verification in V1.6.3 |
|---|---|---|
| **A-01** | Parent registration is **FREE**. | `parent_profiles` / onboarding requires zero payment orders. |
| **A-02** | Teacher registration & verification are **FREE**. | `teacher_profiles` / `teacher_documents` require zero payment orders. |
| **A-03** | **Teacher pays** to unlock Parent contact details. | 3-column/4-column composite FKs bind `payment_orders.user_id` & `teacher_unlocks` to `matches.teacher_id`. |
| **A-04** | **Super Admin** controls unlock price in **INR paise**. | `system_settings['contact_unlock_pricing']` guarded by `has_role('super_admin')` and `trg_system_settings_validate_pricing`. |
| **A-05** | **Razorpay** is the proposed payment gateway. | Schema, HMAC check, and RPCs target Razorpay (`C-08` credentials pending). |

---

## 2. Category B — Technically Resolvable (Applied Without Altering Business Behavior)

| # | Item | V1.6.3 Resolution |
|---|---|---|
| **B-01** | `user_devices` FCM table | Explicitly deferred to `0008_user_devices.sql` (30-table core preserved). |
| **B-02** | `supabase/config.toml` Postgres version | Updated locally to `major_version = 17` (`supabase/config.toml:16`). Runtime still unverified (Docker missing). |
| **B-03** | `admin_audit_logs.actor_id` bootstrap & webhook alerts | `trg_audit_sensitive_role_change` and `trg_payment_exception_audit` resolve valid non-null `actor_id` reliably. |
| **B-04** | Expired / cancelled orders | Transition to `'failed'` to release `uq_payment_orders_active_match`. |
| **B-05** | Late capture on `'failed'` order | Preserves `'failed'`, records `payment_transactions` (`reconciliation_flag = 'late_capture'`), writes audit alert, creates `0` unlocks, returns `'late_capture_manual_review'`. |
| **B-06** | **V1.6.3 `A1`:** Second distinct `gateway_payment_id` on captured order | Distinguished cleanly from `'already_captured'`; sets `reconciliation_flag = 'second_charge'`, logs audit alert, creates `0` unlocks, returns `'second_charge_manual_review'`. |
| **B-07** | **V1.6.3 `A3`:** Second order captured for already-unlocked match | Marks extra order `'failed'`, sets `reconciliation_flag = 'duplicate_match_charge'`, logs audit alert, creates `0` unlocks, returns `'duplicate_match_charge_manual_review'`. |
| **B-08** | Forward-reference elimination & privileges | `trg_matches_verify_unlock` in `0005`; `trg_payment_exception_audit` in `0006`; `ALTER DEFAULT PRIVILEGES` for both `CURRENT_USER` & `postgres`; narrowed `is_admin()` table policies; minimal fail-closed `get_unlocked_parent_contact` requiring `verification_status = 'approved'`. |

---

## 3. Category C — Pending Business Owner Approval (`PENDING APPROVAL`)

| # | Pending Decision | Current Safe Fail-Closed Default | What Is Blocked / Disabled | Exact Business Approval Required | Work Proceeding Safely Without Approval |
|---|---|---|---|---|---|
| **C-01** | **Refund Eligibility, Window & Late/Second-Charge Disposition** | `trg_refunds_validate_total` caps total refunds <= captured amount; late captures (`'late_capture_manual_review'`), second charges (`'second_charge_manual_review'`), and duplicate match captures (`'duplicate_match_charge_manual_review'`) preserve gateway evidence with **0 auto-unlocks and 0 auto-refunds**. | Automated `process-refund` eligibility checks and automatic refund/manual-unlock workflows. | Approve eligible refund scenarios, request time window (`N` days), and disposition rules for late captures & double charges. | `0005` `refunds` + `trg_refunds_validate_total` + `pgTAP` concurrency/cap tests (`03`, `04`). |
| **C-02** | **Matching Initiation & Participant Transitions** | `transition_match_status(...)` **fails closed (`42501`)** for Parent & Teacher actors; only `matching.manage` admin & `service_role` transitions execute. | Parent/Teacher self-service match buttons (`parent_interested`, `teacher_accepted`, cancel/complete). | Approve initiation mode (Hybrid / Admin-curated / Participant-initiated) and exact allowed role state transitions. | `0004` `matches`, `match_status_history`, immutable audit triggers, fail-closed `transition_match_status`. |
| **C-03** | **Matching Ranking Weights** | `list_approved_teachers` applies strict safety filters only (`active`, `approved`, `is_accepting_students`). | Ranked candidate scoring algorithm. | Approve weighting for distance, subject/grade overlap, budget, and availability. | Spatial/subject indexes (`0003`–`0004`) and `list_approved_teachers`. |
| **C-04** | **Preferences & Unlocked Contact PII Scope** | Preference columns (`parent_preferences`, `tuition_preferences`) remain nullable. **`get_unlocked_parent_contact` omits `parent_email`, full `address_line_1`/`address_line_2`/`postal_code`, and GPS `latitude`/`longitude`** (returns only `match_id`, `parent_id`, `parent_full_name`, `parent_phone`, `city`, `state`) until privacy scope is approved! | Enforcing required preference fields and displaying full parent street address/GPS/email after unlock. | (1) Finalize preference columns/required rules; (2) Explicitly confirm which contact & home-visit address fields may be revealed to unlocked teachers (`phone` only vs email vs full home address/coordinates for home tuition). | `0003`–`0005` nullable preference tables and minimal privacy-safe `get_unlocked_parent_contact` RPC. |
| **C-05** | **Review Eligibility & Moderation Policy** | `reviews.is_published` defaults **`false`** (fail-closed pre-moderated); `INSERT` requires match participant. | Auto-publishing reviews (`true`) or restricting submission to `completed`-only matches. | Choose pre-moderation vs post-moderation and required `matches.status` before review submission. | `0006` `reviews` table + pre-moderated RLS. |
| **C-06** | **Additional Admin Permission Keys** | Locked to 7 RLS-mapped keys (`users.manage`, `teachers.verify`, `matching.manage`, `payments.read`, `payments.refund`, `support.manage`, `reviews.moderate`). | Any extra keys (e.g., `roles.manage`, `audit.read`, `settings.read`). | Confirm whether 7 baseline keys suffice or authorize additional keys. | `0002` `admin_permissions` table + `CHECK` constraint + narrow RLS. |
| **C-07** | **Phone OTP SMS Provider** | `profiles` supports nullable `email` + unique `phone`; Phone OTP UI + auth methods implemented in Flutter (`hometutorly_auth`, `user_app`). | Production SMS OTP delivery (`[auth.sms]` unconfigured in `supabase/config.toml`). | Select SMS vendor (`Twilio` / `MSG91` / `AWS SNS`) and provide sender/DLT config. | `0002` schema & Dart Phone OTP client/tests. |
| **C-08** | **Razorpay Merchant Credentials & Secret** | Gateway keys/secrets isolated to Edge Function runtime env vars; zero secrets in repo. | Sandbox/production Razorpay order creation, webhook delivery verification, and live checkout. | Provision `RAZORPAY_KEY_ID`, `RAZORPAY_KEY_SECRET`, and `RAZORPAY_WEBHOOK_SECRET`. | `0005` DB schema + deterministic `pgTAP` webhook tests (`03`, `04`). |
