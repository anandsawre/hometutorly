# Home Tutorly — Phase 3I: Parent Account, Child Management & Tuition Operations Report

**Date:** 2026-12-20  
**Scope:** Implementation and integration of the 8 Phase 3I reference screens (Refs 25–32) strictly honoring the frozen V1.6.3 30-table schema, FREE Parent/Teacher registration, C-01/C-02 pending boundaries, and child-privacy rules.

---

## 1. Screens Inspected, Refined & Implemented

| # | Screen | Reference | Route | File | Status |
|---|--------|-----------|-------|------|--------|
| 1 | Attendance | Ref 25 | `/parent/attendance` | `apps/user_app/lib/features/parent/presentation/parent_tuition_ops_screens.dart` | Newly Implemented (honest unavailable state; zero fake percentages) |
| 2 | Schedule | Ref 26 | `/parent/schedule` | `apps/user_app/lib/features/parent/presentation/parent_tuition_ops_screens.dart` | Newly Implemented (honest C-02 pending notice; zero fake classes) |
| 3 | Payments & Fee History | Ref 27 | `/parent/fee-history` | `apps/user_app/lib/features/parent/presentation/parent_tuition_ops_screens.dart` | Newly Implemented (FREE registration, zero fake invoices/auto-pay, C-01 refunds fail-closed) |
| 4 | Learning Progress | Ref 28 | `/parent/learning-progress` | `apps/user_app/lib/features/parent/presentation/parent_tuition_ops_screens.dart` | Newly Implemented (honest unavailable state; zero fake scores/charts) |
| 5 | Notifications | Ref 29 | `/parent/notifications` | `apps/user_app/lib/features/parent/presentation/parent_notifications_screen.dart` | Existing Phase 3E preserved untouched (real Supabase notifications & RLS) |
| 6 | My Profile | Ref 30 | `/parent/profile` | `apps/user_app/lib/features/parent/presentation/parent_profile_screen.dart` | Refined (added `Children & Tuition Operations` navigation card) |
| 7 | My Children | Ref 31 | `/parent/children` | `apps/user_app/lib/features/parent/presentation/parent_children_screen.dart` | Newly Implemented (real requirement count + honest schema disclosure; zero fake children) |
| 8 | Add Child (3 steps) | Ref 32 | `/parent/children/add` | `apps/user_app/lib/features/parent/presentation/parent_add_child_screen.dart` | Newly Implemented (3-step validation + preserved fields; `Save Child` fail-closed pending schema) |

### Router Updates
- `apps/user_app/lib/app/router/user_router.dart`: added `/parent/attendance`, `/parent/schedule`, `/parent/fee-history`, `/parent/learning-progress`, `/parent/children`, and `/parent/children/add` — all strictly guarded under Parent RBAC.

---

## 2. Features Unavailable Due to Frozen V1.6.3 Schema

1. **Attendance Tracking (Ref 25):** No `attendance` table exists in the 30-table schema. Parents cannot mark attendance on a tutor's behalf.
2. **Class Schedule / Rescheduling / Holidays (Ref 26):** No `class_schedules` or `holidays` table exists; schedule transitions remain gated under **C-02**.
3. **Recurring Tuition Payments / Auto-Pay / Invoices (Ref 27):** Existing Razorpay integration is scoped exclusively to authorized Teacher contact unlock. Parent/Teacher registration remains FREE. Refunds remain fail-closed pending **C-01**.
4. **Learning Progress / Assessments / Remarks (Ref 28):** No `assessments`, `learning_goals`, or `learning_progress` tables exist. No fake charts or scores are rendered.
5. **Standalone Child Profiles (Refs 31–32):** No `children` table exists in V1.6.3 (student grade and subjects live per `tuition_requirements`). `Save Child` remains disabled; sensitive fields (DOB, gender, child photos) are intentionally omitted until an approved child-privacy policy and schema are finalized.

---

## 3. Validation Results

- **Formatting:** `dart format` clean across all modified/new Phase 3I files.
- **Static Analysis:** `flutter analyze --fatal-infos` on `apps/user_app` — **0 issues found**.
- **Automated Tests:** `test/phase_3i_account_ops_test.dart` — **7 / 7 passed** (RBAC on all 6 new routes, zero fake `85%`/`78%`/`₹2,800`/`₹16,800` data, honest schema notices, 3-step `Add Child` validation & fail-closed `Save Child`).
- **Frozen V1.6.3 specs, SQL migrations (`0001`–`0007`), RLS policies, Edge Functions, and Production config:** Untouched.

---

## 4. Status

**Complete and ready for review.** Changes are **not committed** yet per instructions.
