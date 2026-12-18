# Home Tutorly — Database Specification Changelog (V1.6)

> **Purpose:** Records all specification-level consolidations, conflict resolutions, and additions between V1.5 / V1.5.2 and V1.6.  
> **Baseline Preserved:** Existing V1.5.2 specifications and `pgTAP` tests remain untouched in the repository as historical baselines.

---

## 1. Audit Findings Resolved (`PRE_MIGRATION_AUDIT_V1.0.md` `C-01`–`C-08`)

| Audit ID | Resolution in V1.6 | Target Document(s) |
|---|---|---|
| **`C-01`** | Established one authoritative migration order (`0004` Requirements & Matching before `0005` Payments & Unlocks), formally superseding `SUPABASE_SETUP_V1.1.md` §2. | `DATABASE_SCHEMA_V1.6.md` §1 |
| **`C-02`** | Documented updating `supabase/config.toml` `major_version = 17` to align with remote PostgreSQL `17.12.0.009` prior to `supabase start`. | `DATABASE_SCHEMA_V1.6.md` Header; `BUSINESS_DECISIONS_PENDING_V1.6.md` §2 |
| **`C-03`** | Authored non-breaking Dart model evolution plan for `UserRole` (`superAdmin`), nullable `email`/`phone`, `roles`, `activeUserRole`, `AccountStatus`, `VerificationStatus`, `ParentProfile`, `TeacherProfile`, and `ApprovedTeacherListing`. | `FLUTTER_DATABASE_ALIGNMENT_V1.6.md` |
| **`C-04`** | Standardized Edge Function names (`razorpay-webhook`, `create-payment-order`, `verify-payment`, `process-refund`) and deprecated legacy `payment-webhook` and client-callable `unlock-contact`. | `RAZORPAY_PAYMENT_FLOW_V1.6.md` §1 |
| **`C-05`** | Consolidated full 30-table DDL, all V1.5.2 guard/audit/immutability triggers, and `OLD.id`-excluding `trg_refunds_validate_total` into one schema specification. | `DATABASE_SCHEMA_V1.6.md` §3–§4; `RLS_SECURITY_MATRIX_V1.6.md` §2–§3 |
| **`C-06`** | Specified `trg_audit_sensitive_role_change` `actor_id` bootstrap fallback (`COALESCE(auth.uid(), NEW.granted_by, OLD.granted_by, NEW.user_id, OLD.user_id)`) + `actor_source = 'system_bootstrap'` metadata. | `DATABASE_SCHEMA_V1.6.md` §4.6; `BUSINESS_DECISIONS_PENDING_V1.6.md` §2 |
| **`C-07`** | Flagged `storage.objects` (`owner` vs `owner_id`) column parity as requiring runtime verification via `supabase start` + `supabase test db`. | `RLS_SECURITY_MATRIX_V1.6.md` §4 |
| **`C-08`** | Locked the V1.5.2 `pgTAP` suite (`76` assertions: `29 + 25 + 22`) as the current authored baseline and added full assertion-to-schema mapping + missing test specifications. | `DATABASE_SECURITY_TEST_PLAN_V1.6.md` §1–§2 |

---

## 2. Newly Completed Specifications in V1.6 (Phase 3)

1. **`public.list_approved_teachers(...)`** (`0003`): Exact signature, PII-free return columns, `current_user_is_active()` guard (`42501`), `p_limit`/`p_offset` validation (`22023`), `SET search_path = ''`.
2. **`public.is_contact_unlocked(p_match_id uuid)`** (`0005`): Reconciled parameter naming (`p_match_id`), `STABLE SECURITY DEFINER`, boolean return rules.
3. **`public.get_unlocked_parent_contact(p_match_id uuid)`** (`0005`): Formalized exact return table, 5-step validation/authorization chain (`42501` / `22023`), and grants.
4. **`public.transition_match_status(...)` & Match State Machine** (`0004`): Formalized allowed status transitions (`trg_matches_validate_transition`), terminal-state lock, `'contact_unlocked'` server-only guard, and `match_status_history` append/immutability triggers (`trg_matches_log_status_history`, `trg_match_status_history_immutable`).
5. **`admin_permissions.permission_key` Baseline Allowlist** (`0002`): Mapped the 7 RLS-referenced permission keys + safe `CHECK` recommendation while keeping expansion `PENDING APPROVAL`.
6. **`parent_preferences` & `tuition_preferences` Columns:** Consolidated baseline columns + `preferred_language` / `mode` checks marked `PENDING APPROVAL`.
7. **`user_devices` Decision:** Explicitly deferred to post-V1.6 `0008_user_devices.sql` to preserve the 30-table core schema until FCM integration begins.

---

## 3. Business Decision Classification Added (Phase 4)

- Created [BUSINESS_DECISIONS_PENDING_V1.6.md](file:///f:/Home%20Tutorly/docs/audit/BUSINESS_DECISIONS_PENDING_V1.6.md) separating **Category A** (5 approved rules preserved unchanged), **Category B** (5 safe technical recommendations), and **Category C** (8 items explicitly marked `PENDING APPROVAL` with safe implementation boundaries).
