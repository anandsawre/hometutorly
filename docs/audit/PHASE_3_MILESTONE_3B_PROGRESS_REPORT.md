# HOME TUTORLY — PHASE 3 MILESTONE 3B PROGRESS REPORT

**Project:** Home Tutorly Monorepo (`F:\Home Tutorly`)  
**Milestone:** Phase 3 — Milestone 3B (Parent Dashboard, Profile Management, Tuition Requirements & Teacher Discovery)  
**Baseline Preceded By:** Milestone 3A (Commit `6697ae7`)  
**Status:** COMPLETED LOCALLY — Awaiting Review Before Milestone 3C

---

## 1. Executive Summary

Milestone 3B implements the functional Parent Portal screens, domain models, Riverpod state management, Supabase repository queries/RPC integration, GoRouter routes, and automated widget + RBAC test coverage inside `apps/user_app`, while preserving all Milestone 3A authentication/onboarding/RBAC behavior and all Phase 2F Teacher Contact Unlock payment flows.

All pending business decisions (`C-01` through `C-08`), RLS boundaries, and PII privacy safeguards remain strictly preserved:
- Teacher contact PII (phone, email, private certificate storage paths) is never queried or displayed on Parent discovery or match screens.
- Teacher discovery calls `public.list_approved_teachers(...)` plus public non-PII tables (`teacher_qualifications`, `teacher_experience`, `teacher_availability`, and pre-moderated `reviews` with `is_published = true` per `C-05`).
- Assigned Parent matches and `match_status_history` are displayed read-only with fail-closed `C-02` notices; no client transition bypass exists.
- `notifications` client mutations update only `read_at` (`trg_notifications_guard`) or delete owned rows.
- `tuition_requirements` enforces `draft`-only deletes and client/DB validation (`sessions_per_week` `1..14`, `budget_max >= budget_min >= 0`, deduplicated `tuition_subjects`, mandatory linked `address_id`).

---

## 2. Screen Coverage Matrix (Milestone 3B)

| Screen # | Screen Name | Route | Implementation File | Status |
|---|---|---|---|---|
| #9 | Parent Home Dashboard | `/parent` | `apps/user_app/lib/features/parent/presentation/parent_home_screen.dart` | Implemented |
| #10 | Dashboard Notifications | `/parent/notifications` | `apps/user_app/lib/features/parent/presentation/parent_notifications_screen.dart` | Implemented |
| #11 / #37 | Parent Profile Overview | `/parent/profile` | `apps/user_app/lib/features/parent/presentation/parent_profile_screen.dart` | Implemented |
| #12 | Edit Profile & Preferences | `/parent/profile/edit` | `apps/user_app/lib/features/parent/presentation/parent_edit_profile_screen.dart` | Implemented |
| #38 | Saved Addresses | `/parent/addresses` | `apps/user_app/lib/features/parent/presentation/parent_addresses_screen.dart` | Implemented |
| #39 | Notifications Feed | `/parent/notifications` | `apps/user_app/lib/features/parent/presentation/parent_notifications_screen.dart` | Implemented |
| #13–#20 | Create Requirement Multi-Step Wizard (Grade, Subjects, Mode/Schedule, Location, Budget, Review & Success) | `/parent/requirements/new` | `apps/user_app/lib/features/parent/presentation/parent_requirement_wizard_screen.dart` | Implemented |
| #21 | My Requirements (Status Filters) | `/parent/requirements` | `apps/user_app/lib/features/parent/presentation/parent_requirements_screen.dart` | Implemented |
| #22 / #24 | Requirement Details & Status Actions | `/parent/requirements/:reqId` | `apps/user_app/lib/features/parent/presentation/parent_requirement_detail_screen.dart` | Implemented |
| #23 | Edit Requirement Wizard | `/parent/requirements/:reqId/edit` | `apps/user_app/lib/features/parent/presentation/parent_requirement_wizard_screen.dart` | Implemented |
| #25–#27 | Find Teachers, Listing & Filters | `/parent/find-teachers` | `apps/user_app/lib/features/parent/presentation/parent_find_teachers_screen.dart` | Implemented |
| #28–#30 | Teacher Public Profile, Qualifications, Experience, Availability & Reviews | `/parent/find-teachers/:teacherId` | `apps/user_app/lib/features/parent/presentation/parent_teacher_detail_screen.dart` | Implemented |
| #31 | Matched Teachers (Read-Only `C-02`) | `/parent/matches` | `apps/user_app/lib/features/parent/presentation/parent_matches_screen.dart` | Implemented |
| #32–#33 | Match Details & Status History Timeline | `/parent/matches/:matchId` | `apps/user_app/lib/features/parent/presentation/parent_match_detail_screen.dart` | Implemented |

### Explicitly Deferred Beyond Milestone 3B (Not Claimed Complete)
- **Milestone 3C:** Teacher onboarding flow, Teacher qualification document upload UI, Teacher profile editor, availability/subject editors, Teacher Home Dashboard live stats, and Teacher Opportunities (`/teacher/opportunities`).
- **Milestone 3D:** Full Teacher Payment History screen (`/teacher/payments`), manual-review/pending payment breakdown, and expanded checkout polish beyond existing Phase 2F unlock screen.
- **Milestone 3E:** Conversations/Chat (`#34–#35`, `/parent/messages`), Support tickets (`#36`, `#41`), App Settings (`#40`), and Privacy & Terms (`#42`).

---

## 3. Files Created & Modified in Milestone 3B

### Created Files
- `apps/user_app/lib/features/parent/domain/parent_models.dart`
- `apps/user_app/lib/features/parent/data/parent_repository.dart`
- `apps/user_app/lib/features/parent/application/parent_providers.dart`
- `apps/user_app/lib/features/parent/presentation/parent_notifications_screen.dart`
- `apps/user_app/lib/features/parent/presentation/parent_edit_profile_screen.dart`
- `apps/user_app/lib/features/parent/presentation/parent_addresses_screen.dart`
- `apps/user_app/lib/features/parent/presentation/parent_requirements_screen.dart`
- `apps/user_app/lib/features/parent/presentation/parent_requirement_wizard_screen.dart`
- `apps/user_app/lib/features/parent/presentation/parent_requirement_detail_screen.dart`
- `apps/user_app/lib/features/parent/presentation/parent_find_teachers_screen.dart`
- `apps/user_app/lib/features/parent/presentation/parent_teacher_detail_screen.dart`
- `apps/user_app/lib/features/parent/presentation/parent_matches_screen.dart`
- `apps/user_app/lib/features/parent/presentation/parent_match_detail_screen.dart`
- `apps/user_app/test/milestone_3b_parent_test.dart`
- `docs/audit/PHASE_3_MILESTONE_3B_PROGRESS_REPORT.md` (this report)

### Modified Files
- `apps/user_app/lib/features/parent/presentation/parent_home_screen.dart` (live KPI metrics, missing-address warning banner, recent requirements, recent notifications, quick actions)
- `apps/user_app/lib/features/parent/presentation/parent_profile_screen.dart` (live `profiles`/`parent_profiles`/`parent_preferences` summary, saved addresses summary, navigation to edit & addresses, dual-role switching)
- `apps/user_app/lib/app/router/user_router.dart` (added `UserRoutePaths` constants/helpers and routes for all Milestone 3B Parent screens with literal `/parent/requirements/new` registered before `/parent/requirements/:reqId`)
- `apps/user_app/test/milestone_3a_auth_nav_test.dart` (updated `'Find Teachers'` navigation assertion from the retired Milestone 3A `RoleModulePreviewScreen` placeholder to `ParentFindTeachersScreen`'s `'Discover Approved Tutors'`)

---

## 4. Schema, Security & Business Boundaries Preserved

1. **No Modifications to Frozen Docs or Migrations:** All files under `0001`–`0007` SQL migrations, Supabase Edge Functions, and frozen `V1.6.3` specifications remain untouched. No synthetic DB seeding was executed and no Production configuration was changed.
2. **Teacher PII Isolation:** `SupabaseParentRepository.listApprovedTeachers` uses `list_approved_teachers(...)`. `loadTeacherPublicDetail` queries only `teacher_qualifications` (`id, degree, institution, graduation_year` — excluding `certificate_path`), `teacher_experience`, `teacher_availability`, and `reviews` (`is_published = true`), never reading `profiles` or `teacher_documents`.
3. **Notification Guard Compliance:** `markNotificationRead` updates solely `{'read_at': ...}` in `public.notifications`, honoring `trg_notifications_guard`.
4. **Requirement & Address Integrity:** `deleteAddress` catches PostgREST FK error (`23503`) cleanly; `deleteDraftRequirement` prompts confirmation and is exposed only for `RequirementStatus.draft` rows; `tuition_subjects` deduplicates subject names case-insensitively before insert (`uq_tuition_subject`).
5. **Fail-Closed Pending Decisions (`C-01`–`C-08`):**
   - `C-02`: `ParentMatchesScreen` and `ParentMatchDetailScreen` render read-only status & `match_status_history` without exposing participant accept/reject buttons.
   - `C-04`: `parent_preferences` (`preferred_tutor_gender`, `preferred_mode`, `preferred_language`, `max_distance_km`) and `tuition_preferences` remain nullable/optional.
   - `C-05`: Only published reviews (`is_published = true`) appear, with explicit empty-state messaging when none exist.

---

## 5. Verification & Test Results

Executed locally on `f:\Home Tutorly` after final edits:

### A. Formatting (`dart format`)
- `dart format apps\user_app\lib apps\user_app\test` -> exit code `0` (`0 changed` on re-check).
- `dart format --output=none --set-exit-if-changed .` -> `124 files (0 changed)`, exit code `0`.

### B. Static Analysis (`dart pub global run melos run analyze`)
- Executed `flutter analyze --fatal-infos` across all **9 packages** (`admin_app`, `hometutorly_api`, `hometutorly_auth`, `hometutorly_core`, `hometutorly_design_system`, `hometutorly_models`, `hometutorly_routing`, `hometutorly_utils`, `user_app`): **0 errors, 0 warnings, 0 infos (`SUCCESS`, exit code `0`)**.

### C. Workspace Unit & Widget Tests (`dart pub global run melos exec --concurrency=1 --dir-exists="test" -- flutter test`)
*(Sequential execution via `--concurrency=1` avoided Flutter Windows' `update_engine_version.ps1` concurrent write contention on `bin\cache\engine.realm`.)*

| Package | Command Status | Passed Tests |
|---|---|---|
| `admin_app` | `SUCCESS` | 6 passed |
| `hometutorly_auth` | `SUCCESS` | 3 passed |
| `hometutorly_core` | `SUCCESS` | 3 passed |
| `hometutorly_design_system` | `SUCCESS` | 10 passed |
| `hometutorly_models` | `SUCCESS` | 12 passed |
| `user_app` | `SUCCESS` | 41 passed |
| **Total** | **6/6 Tested Packages Passed** | **75 passed, 0 failed** |

`user_app` coverage (41 passing tests across `milestone_3a_auth_nav_test.dart`, `milestone_3b_parent_test.dart`, `teacher_unlock_widget_test.dart`, and `widget_test.dart`) includes:
- Strict RBAC route redirect verification across all new `/parent/...` routes for unauthenticated users, Teacher accounts, and Parent accounts.
- Mobile (`390x844`) and Desktop (`1280x800`) layout checks with zero RenderFlex overflow exceptions (`Wrap` adaptive layouts).
- Live Parent Dashboard KPIs, missing-address warning banner, and Notifications mark-read/dismiss actions.
- Parent Profile edit & preference normalization + Saved Addresses `Set as Primary` and `23503` FK delete protection handling.
- 6-step Requirement Creation Wizard, Edit Requirement hydration/update, status transitions (`Open` -> `Paused`), and `draft`-only confirmation delete.
- Approved Teacher Discovery filtering, public profile qualifications/experience/availability/published reviews without Teacher PII, empty `C-05` reviews state, and read-only `ParentMatchesScreen`/`ParentMatchDetailScreen` (`C-02` notice + `match_status_history`).

### Known Environment & Runtime Verification Notes
- Flutter widget tests in `milestone_3b_parent_test.dart` exercise real screens, Riverpod providers, and GoRouter navigation using in-memory `_FakeParentRepository` and `_TestUserNotifier` overrides rather than a live Supabase Development session.
- End-to-end live queries against the isolated Development Supabase project (`dibsufmhzoodhzmrkixu`) require signing in on a running Flutter device/emulator with synthetic Parent/Teacher test users and approved teacher data in Development.

---

## 6. Next Step

Milestone 3B is complete and verified locally. Work is **STOPPED** here per instructions awaiting user review and explicit authorization before beginning **Milestone 3C (Teacher Onboarding, Profile, Verification, Opportunities & Matches)**.
