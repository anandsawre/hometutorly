# Home Tutorly — Backend Architecture (V1.0)

## 1. Edge Functions Architecture (Deno / TypeScript)

All privileged workflows run inside `supabase/functions/` using the server-side `SUPABASE_SERVICE_ROLE_KEY` (never exposed to Flutter):

| Function | Trigger | Responsibility |
|---|---|---|
| `health-check` | HTTP GET | Liveness check (already scaffolded). |
| `enable-user-role` | Authenticated HTTP POST | Safely grants `parent` or `teacher` role to an existing user and initializes their domain profile. |
| `create-payment-order` | Authenticated HTTP POST | Validates order amount server-side, creates gateway order + `payment_orders` row. *(Pending gateway approval)* |
| `verify-payment` | Authenticated HTTP POST | Verifies gateway signature/status server-side, writes `payment_transactions`, updates `payment_orders`. |
| `payment-webhook` | Gateway Webhook POST | Verifies HMAC signature, logs idempotently to `payment_webhooks`, updates order/unlock state. |
| `process-refund` | Admin Auth POST | Checks `has_admin_permission('payments.refund')`, calls gateway refund API, records `refunds` + `admin_audit_logs`. |
| `unlock-contact` | Authenticated HTTP POST | Verifies match state + payment/entitlement, inserts `teacher_unlocks`, records `match_status_history`, dispatches notification. |
| `admin-actions` | Admin Auth POST | Handles teacher verification approval/rejection, user suspension, and role/permission grants with mandatory `admin_audit_logs`. |
| `dispatch-notification` | Internal / DB Trigger / POST | Inserts `notifications` row and sends FCM push notification to registered user devices. |

> **Payment Rule:** No real payment gateway credentials or SDKs will be implemented until the gateway provider, fee structure, and refund rules are approved.

---

## 2. Realtime & Notifications Architecture

### Use Supabase Realtime (Postgres Changes) For:
- **Chat (`messages`)**: Live message delivery inside an active conversation (`filter: conversation_id=eq.<id>`).
- **In-App Notifications (`notifications`)**: Live unread badge & notification feed (`filter: user_id=eq.<auth.uid()>`).
- **Match Status Updates (`matches`)**: Real-time state updates when a parent/teacher/admin transitions a match.
- **Payment Status Updates (`payment_orders`)**: Live confirmation when a webhook marks a payment `captured` or `failed`.

### Use Standard Queries (REST / RPC) For:
- Teacher discovery & search listings
- Profile, qualification, experience, and subject CRUD
- Admin operational tables, audit logs, and analytics
- Verification document review queues

### Push Notifications (FCM):
- `dispatch-notification` Edge Function writes to `public.notifications` (for in-app history + Realtime) and dispatches via FCM HTTP v1 API to active device tokens (requires a `user_devices` table once FCM integration begins).

---

## 3. Matching Engine Architecture

### Inputs
- **Location / Distance**: `parent_addresses (latitude, longitude)` vs. `teacher_profiles (base_latitude, base_longitude, service_radius_km)`.
- **Subjects**: `tuition_subjects.subject_name` intersecting `teacher_subjects.subject_name`.
- **Class / Grade & Board**: `tuition_requirements (student_grade, board)` matching `teacher_subjects (grade_level, board)`.
- **Availability**: `tuition_preferences.preferred_days / slot` overlapping `teacher_availability (day_of_week, start_time, end_time)`.
- **Parent Requirements**: Budget range (`budget_min..budget_max` vs. `hourly_rate_min..hourly_rate_max`) and preferences.

### Candidate Pipeline
1. **Hard Filters (SQL / RPC)**: `teacher_profiles.verification_status = 'approved'`, `is_accepting_students = true`, `profiles.status = 'active'`, within `service_radius_km`, and matching at least one subject + grade.
2. **Scoring & Ranking**: Weighted score stored in `matches.match_score`.

### Decisions Requiring Business Approval
- Exact scoring weights (distance vs. price vs. rating vs. availability overlap).
- Whether matching is **auto-proposed**, **parent-initiated**, **teacher-applied**, or **admin-curated**.
- Maximum number of active matches/unlocks per requirement.

---

## 4. Database Migrations & Testing Plan

- **Naming Convention**: Timestamped Supabase CLI migrations: `YYYYMMDDHHMMSS_<domain>_<description>.sql`.
- **Initial Migration Sequence (To Be Executed Only After Approval)**:
  1. `0001_extensions_and_enums.sql`
  2. `0002_identity_and_roles.sql` (`profiles`, `user_roles`, `admin_permissions`, RLS helpers)
  3. `0003_parent_and_teacher_domains.sql`
  4. `0004_requirements_and_matching.sql`
  5. `0005_payments_and_unlocks.sql`
  6. `0006_communication_and_platform.sql`
  7. `0007_storage_buckets_and_policies.sql`
- **Local Testing**: `supabase db reset` + pgTAP / SQL RLS verification scripts testing Parent, Teacher, Admin, and Unauthenticated roles.
- **Production Safety**: Never push to production without explicit approval and a reviewed migration PR.
