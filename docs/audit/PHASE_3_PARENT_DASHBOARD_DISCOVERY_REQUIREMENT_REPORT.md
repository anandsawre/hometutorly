# Home Tutorly — Phase 3: Parent Dashboard, Tutor Discovery & Requirement Flow Report

**Date:** 2026-12-20  
**Scope:** Native Flutter redesign and integration of the 8 Parent reference screens (Refs 09–16) while strictly preserving frozen V1.6.3 database schema (30 public tables), RLS policies, C-02/C-05 boundaries, and contact-unlock privacy.

---

## 1. Existing Screens Inspected & Updated

| # | Screen | Reference | Route | File | Status |
|---|--------|-----------|-------|------|--------|
| 1 | Parent Home Dashboard | Ref 09 | `/parent` | `apps/user_app/lib/features/parent/presentation/parent_home_screen.dart` | Redesigned |
| 2 | Matched Tutors | Ref 10 | `/parent/matches` | `apps/user_app/lib/features/parent/presentation/parent_matches_screen.dart` | Redesigned |
| 3 | Tutor Public Profile | Ref 11 | `/parent/find-teachers/:teacherId` | `apps/user_app/lib/features/parent/presentation/parent_teacher_detail_screen.dart` | Redesigned |
| 4 | Tutor Comparison | Ref 12 | `/parent/compare-tutors` | `apps/user_app/lib/features/parent/presentation/parent_compare_tutors_screen.dart` | Newly Implemented |
| 5 | Saved Tutors | Ref 13 | `/parent/saved-tutors` | `apps/user_app/lib/features/parent/presentation/parent_saved_tutors_screen.dart` | Newly Implemented |
| 6 | Post Tuition Requirement Wizard (6 steps) | Refs 14–16 | `/parent/requirements/new` & `/:reqId/edit` | `apps/user_app/lib/features/parent/presentation/parent_requirement_wizard_screen.dart` | Enhanced (Schedule quick-pick + Location map preview & radius visual) |

### New Shared Providers & Components
- `apps/user_app/lib/features/parent/application/parent_phase3_providers.dart`
  - `compareTutorIdsProvider` (session-scoped, max 3 tutors)
  - `savedTutorIdsProvider` (session-scoped shortlist)
- `apps/user_app/lib/features/parent/presentation/widgets/parent_phase3_components.dart`
  - `Phase3QuickActionTile`, `Phase3ActivityTile`, `Phase3SectionHeading`, `Phase3PillSearchField`, `Phase3TutorAvatar`, `Phase3LocationMapPreview`
- `apps/user_app/lib/app/router/user_router.dart`
  - Added `/parent/compare-tutors` and `/parent/saved-tutors` guarded under Parent RBAC.

---

## 2. Backend Integration & Honest Schema Boundaries

- **Parent Home Dashboard:** Pulls live data exclusively from `parentDashboardProvider`, `parentAddressesProvider`, and `approvedTeachersProvider` (`list_approved_teachers`). Zero hardcoded reference names, ratings, counts, locations, or fees.
- **Matched Tutors:** Sources rows exclusively from `parentMatchesProvider`. Sorting/filtering uses only real fields (match status and city); no invented ranking score or matching algorithm. Preserves the C-02 pending-approval notice.
- **Tutor Public Profile:** Displays `teacherPublicDetailProvider` data with tabbed `Reviews | Qualification | Experience | Documents`. Only moderator-published reviews (`is_published = true`) appear. Private teacher documents and signed URLs are never exposed publicly. `Call` remains locked with an explanatory notice until an authorized contact unlock exists.
- **Tutor Comparison:** Neutral side-by-side `DataTable` with horizontal scroll on mobile and wider columns on tablet/desktop. No automated "Best Match" badge or synthetic scoring formula.
- **Saved Tutors:** The frozen V1.6.3 database schema (30 public tables) does **not** contain a `saved_tutors` or `saved_comparisons` table. Bookmarks are therefore stored safely in memory for the current session via `savedTutorIdsProvider`, with an explicit `"Session Shortlist"` notice explaining that persistent bookmarking requires a future approved schema release.
- **Requirement Wizard:** Preserves all **6 existing steps** (`Grade`, `Subjects`, `Schedule`, `Location`, `Budget`, `Review`), all validation rules, and existing repository submission calls. Added quick-pick time-slot chips on Step 3 and a stylized `Phase3LocationMapPreview` + visual radius chips (`2/5/10/15 km`) on Step 4 without requesting unprompted GPS permissions or adding DB columns.

---

## 3. Security & Business Rules Verified

- Parent and Teacher registration remain **FREE** (zero hardcoded ₹49 or new fees).
- Zero private phone numbers, emails, or document signed URLs exposed in discovery/profile/comparison/saved screens.
- `/parent/compare-tutors` and `/parent/saved-tutors` strictly redirect unauthenticated users to `/sign-in` and Teacher accounts to `/teacher`.
- C-02 (match transitions) and C-05 (published reviews only) preserved verbatim.
- Frozen V1.6.3 docs, SQL migrations (`0001`–`0007`), RLS policies, Edge Functions, and Production config remain untouched.

---

## 4. Verification Results

- **Formatting:** `dart format` run cleanly across all new/modified Phase 3 files.
- **Static Analysis:** `flutter analyze --fatal-infos` on `apps/user_app` — **0 issues found**.
- **Automated Tests:**
  - `test/phase_3_parent_redesign_test.dart` (new) + `test/milestone_3b_parent_test.dart` (updated assertions for redesigned labels/tabs): **15 / 15 passed**.
  - Covers max-3 comparison cap, session bookmark toggle, Parent RBAC on new routes, no hardcoded reference names, C-02 banner, neutral comparison (no `"Best Match"` badge), private Documents tab, and full 6-step requirement wizard submission.

---

## 5. Remaining Limitations & Notes

1. **Persistent Saved Tutors / Saved Comparisons:** Not backed by PostgreSQL because no `saved_tutors` / `saved_comparisons` table exists in the frozen 30-table schema.
2. **Live Maps SDK & Tutor Intro Video:** `Phase3LocationMapPreview` is a lightweight stylized vector preview (no live Maps API key required); intro video player is deferred because no video upload column exists on `teacher_profiles`.
3. **Screenshots:** Not committed to disk per your prior cleanup preference; visual layout was verified via responsive widget tests across narrow and wide layouts.

---

## 6. Status

**Complete and ready for review.** Changes are **not committed** yet per instructions.
