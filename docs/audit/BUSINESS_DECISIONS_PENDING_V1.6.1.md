# Home Tutorly — Business Decisions Classification & Pending Approvals (V1.6.1)

> **Purpose:** Preserves Category A approved rules unchanged, documents Category B technical resolutions, and tracks Category C items explicitly as **`PENDING APPROVAL`**.  
> **Sources:** [APPROVED_BUSINESS_DECISIONS_V1.2.md](file:///f:/Home%20Tutorly/docs/audit/APPROVED_BUSINESS_DECISIONS_V1.2.md) | [BUSINESS_DECISIONS_REQUIRED.md](file:///f:/Home%20Tutorly/docs/audit/BUSINESS_DECISIONS_REQUIRED.md) | [BUSINESS_DECISIONS_PENDING_V1.6.md](file:///f:/Home%20Tutorly/docs/audit/BUSINESS_DECISIONS_PENDING_V1.6.md)

---

## 1. Category A — Already Approved (Preserved Unchanged)

| # | Decision Area | Approved Rule | Architectural Enforcement |
|---|---|---|---|
| **A-01** | Parent Registration | **FREE** | No payment order required for Parent onboarding. |
| **A-02** | Teacher Registration & Verification | **FREE** | No payment order required for Teacher onboarding/verification. |
| **A-03** | Contact Unlock Payer | **Teacher pays** | `payment_orders.user_id` and `teacher_unlocks.teacher_id` bound to `matches.teacher_id`. |
| **A-04** | Unlock Pricing Control | **Super Admin configurable** | `system_settings['contact_unlock_pricing']` (`INR`, `amount_minor > 0`), validated by trigger, snapshotted per order. |
| **A-05** | Payment Gateway Architecture | **Razorpay (Proposed Gateway)** | Razorpay order/webhook/refund schema & raw-byte HMAC flow (live credentials pending `C-08`). |

---

## 2. Category B — Technically Resolvable (Recommended Without Altering Business Behavior)

| # | Technical Item | V1.6.1 Recommendation | Rationale & Safety Boundary |
|---|---|---|---|
| **B-01** | `user_devices` FCM Table | **Defer** to post-V1.6.1 `0008_user_devices.sql`. | Preserves the 30-table core schema until FCM integration begins. |
| **B-02** | `supabase/config.toml` Postgres Version | Set `major_version = 17`. | Matches remote Postgres `17.12.0.009`. |
| **B-03** | `admin_audit_logs.actor_id` Bootstrap | Fallback `COALESCE(auth.uid(), NEW.granted_by, OLD.granted_by, NEW.user_id, OLD.user_id)` + `actor_source = 'system_bootstrap'` metadata when `auth.uid() IS NULL`. | Preserves `NOT NULL` FK while enabling fixture seeds & initial `super_admin` setup. |
| **B-04** | Expired / Cancelled Order Status | Transition expired/cancelled orders to `payment_status = 'failed'`. | Releases `uq_payment_orders_active_match` without adding unapproved enum values. |
| **B-05** | Late Capture on `failed`/Expired Order *(V1.6.1 Correction #1)* | Do **NOT** auto-unlock (`teacher_unlocks` not created; `payment_orders.status` remains `'failed'`). Record `payment_transactions` (`late_capture = true`) and return `'late_capture_manual_review'`. | Preserves financial traceability for manual review/refund without silent unlock and without inventing refund eligibility rules (`C-01`). |
| **B-06** | `gateway_payment_id` Conflict Check *(V1.6.1 Correction #2)* | Reject (`23514`) and roll back if `gateway_payment_id` already belongs to a different `order_id`. | Prevents one payment ID from unlocking multiple orders/matches. |
| **B-07** | `admin_permissions.permission_key` Baseline | `CHECK` covering the 7 RLS-referenced keys (`users.manage`, `teachers.verify`, `matching.manage`, `payments.read`, `payments.refund`, `support.manage`, `reviews.moderate`). | Prevents typo privilege deadlocks while allowing expansion under `C-06`. |
| **B-08** | Default Privileges on Future `public` Objects *(V1.6.1 Correction #6)* | `ALTER DEFAULT PRIVILEGES FOR ROLE postgres IN SCHEMA public REVOKE ALL ...` | Prevents future functions/tables from silently inheriting `PUBLIC` `EXECUTE` or DML grants. |

---

## 3. Category C — Pending Business Owner Approval (`PENDING APPROVAL`)

| # | Decision Area | Source | Safe Boundary in V1.6.1 | Blocked Until Stakeholder Approval |
|---|---|---|---|---|
| **C-01** | **Refund Eligibility & Time Window** | `APPROVED_BUSINESS_DECISIONS_V1.2.md` §2.1; `BUSINESS_DECISIONS_REQUIRED.md` #4 | DB enforces captured-only + cap (`trg_refunds_validate_total`); late captures on failed orders hold in `'late_capture_manual_review'` without auto-unlock or auto-refund. | Refund window (N days), eligible reasons, and automated vs. manual handling of late captures in `process-refund`. |
| **C-02** | **Matching Initiation Workflow & Participant Transitions** | `APPROVED_BUSINESS_DECISIONS_V1.2.md` §2.2; `BUSINESS_DECISIONS_REQUIRED.md` #5 | `transition_match_status(...)` **fails closed** (`42501`) for Parent/Teacher transitions until approved; only `matching.manage` / `service_role` transitions are active (`DATABASE_SCHEMA_V1.6.1.md` §4.2). | Hybrid vs. Admin-curated initiation and exact participant transition rules. |
| **C-03** | **Matching Ranking Weights** | `APPROVED_BUSINESS_DECISIONS_V1.2.md` §2.3; `BUSINESS_DECISIONS_REQUIRED.md` #6 | `matches.match_score` column exists; `list_approved_teachers` applies hard safety filters only. | Scoring weights (e.g., 40/25/20/15 proposal). |
| **C-04** | **Parent & Tuition Preference Fields** | `APPROVED_BUSINESS_DECISIONS_V1.2.md` §2.4; `BUSINESS_DECISIONS_REQUIRED.md` #7 | Nullable baseline columns present on `parent_preferences` / `tuition_preferences`. | Mandatory fields, language/gender enumerations, and strict `mode` checks. |
| **C-05** | **Review Eligibility & Moderation** | `APPROVED_BUSINESS_DECISIONS_V1.2.md` §2.5; `BUSINESS_DECISIONS_REQUIRED.md` #8 | `rating 1..5`, `reviewer <> reviewee`, `reviews.moderate` RLS. | `is_published` default (`true` vs `false`) and required match status (`active`/`completed` vs `contact_unlocked`). |
| **C-06** | **Additional Admin Permission Keys** | `BUSINESS_DECISIONS_REQUIRED.md` #9 | 7 baseline RLS keys (`B-07`). | Expansion keys (`roles.manage`, `settings.read`, `audit.read`, etc.). |
| **C-07** | **Phone OTP SMS Provider** | `APPROVED_BUSINESS_DECISIONS_V1.2.md` §2.6; `BUSINESS_DECISIONS_REQUIRED.md` #10 | `profiles` supports nullable `email` + unique `phone`. | Provider (`Twilio` / `MSG91` / `AWS SNS`) and DLT config. |
| **C-08** | **Razorpay Merchant Credentials & Secret** | `APPROVED_BUSINESS_DECISIONS_V1.2.md` §2.7 | Secrets isolated to Edge Function runtime env vars. | Provisioning `RAZORPAY_KEY_ID`, `RAZORPAY_KEY_SECRET`, `RAZORPAY_WEBHOOK_SECRET`. |
