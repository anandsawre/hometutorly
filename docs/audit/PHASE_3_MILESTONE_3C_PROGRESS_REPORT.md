# HOME TUTORLY — PHASE 3 MILESTONE 3C PROGRESS REPORT

**Project:** Home Tutorly Monorepo (`F:\Home Tutorly`)  
**Milestone:** Phase 3 — Milestone 3C (Complete Teacher Application UI/UX)  
**Baseline Preceded By:** Milestone 3B (Commit `370d84c`)  
**Status:** COMPLETED LOCALLY — Awaiting Review Before Milestone 3D

---

## 1. Executive Summary

Milestone 3C implements the complete Teacher application experience inside `apps/user_app` while preserving all Milestone 3A auth/onboarding/RBAC behavior, all Milestone 3B Parent features, and the Phase 2F Razorpay Teacher Contact Unlock flow.

All database security guards, Storage bucket policies, PII isolation rules, and pending business decisions (`C-01` through `C-08`) remain strictly intact:
- `trg_teacher_profiles_guard` is respected: client profile saves never touch `verification_status`, `verified_at`, `verified_by`, or `rejection_reason`.
- Verification document uploads enforce private-bucket isolation (`teacher-documents` and `qualification-certificates`), 5 MB size cap, strict MIME allowlist (`application/pdf`, `image/jpeg`, `image/png`), path-traversal rejection (`..`), `<user_id>/<timestamp>_<filename>` paths, 60-second signed preview URLs, and permanent owner lock on `approved` documents (`canOwnerDelete = false`).
- Teacher Opportunities query only `status = 'open'` requirements with `tuition_subjects` and `tuition_preferences`, never selecting Parent identity, phone, email, or `parent_addresses` coordinates.
- Teacher Matches preserve Phase 2F `Unlock Contact` / `View Parent Contact` (`get_unlocked_parent_contact`) while explicitly enforcing fail-closed `C-02` rules (no client Accept/Reject bypasses) and exposing immutable `match_status_history`.

---

## 2. Scope & Screen Coverage Matrix

| Teacher Feature / Screen # | Capability | Route | Implementation File | Status |
|---|---|---|---|---|
| #1–#10 (Wizard) | 6-Step Teacher Onboarding Wizard (Personal/Bio/Rates, Service Area & Availability, Qualifications, Experience, Subjects, Document Upload & Completion) | `/teacher/onboarding` | `apps/user_app/lib/features/teacher/presentation/teacher_onboarding_wizard_screen.dart` | Implemented |
| #2 | Education & Qualifications Management (`teacher_qualifications` CRUD + optional linked cert) | `/teacher/qualifications` | `apps/user_app/lib/features/teacher/presentation/teacher_qualifications_screen.dart` | Implemented |
| #3 | Experience Details (`teacher_experience` CRUD with `end_date >= start_date`) | `/teacher/experience` | `apps/user_app/lib/features/teacher/presentation/teacher_experience_screen.dart` | Implemented |
| #4 | Subjects & Classes Management (`teacher_subjects` CRUD + `23505` duplicate handling) | `/teacher/subjects` | `apps/user_app/lib/features/teacher/presentation/teacher_subjects_screen.dart` | Implemented |
| #5 | Service Area & Availability Management (`base_city`, `service_radius_km`, `teacher_availability` CRUD) | `/teacher/availability` | `apps/user_app/lib/features/teacher/presentation/teacher_availability_screen.dart` | Implemented |
| #6–#7, #11–#12, #32 | Verification Status (`unsubmitted`, `pending`, `approved`, `rejected`, `resubmission_required`) & Secure Document Upload (`teacher_documents` + Storage) | `/teacher/documents` | `apps/user_app/lib/features/teacher/presentation/teacher_documents_screen.dart`, `apps/user_app/lib/features/teacher/presentation/widgets/teacher_verification_components.dart` | Implemented |
| #8, #30–#31 | Teacher Profile Overview Hub & Complete Profile Editor | `/teacher/profile`, `/teacher/profile/edit` | `apps/user_app/lib/features/teacher/presentation/teacher_profile_screen.dart`, `apps/user_app/lib/features/teacher/presentation/teacher_edit_profile_screen.dart` | Implemented |
| #13–#14 | Teacher Home Dashboard (Live Supabase Stats, Verification Banner, Readiness, Recent Tuitions/Matches) | `/teacher` | `apps/user_app/lib/features/teacher/presentation/teacher_home_screen.dart` | Implemented |
| #15–#16 | Open Tuition Opportunities List, Filters (Subject, Grade, Mode, Min Budget), & PII-Safe Detail | `/teacher/opportunities`, `/teacher/opportunities/:reqId` | `apps/user_app/lib/features/teacher/presentation/teacher_opportunities_screen.dart`, `apps/user_app/lib/features/teacher/presentation/teacher_opportunity_detail_screen.dart` | Implemented |
| #17–#19 | Teacher Matches, Status Filters, History Dialog (`match_status_history`), Fail-Closed `C-02` Policy, & Phase 2F Contact Unlock | `/teacher/matches`, `/teacher/matches/:matchId` | `apps/user_app/lib/features/teacher/presentation/teacher_matches_screen.dart`, `apps/user_app/lib/features/teacher/presentation/teacher_match_unlock_screen.dart` | Implemented |

### Explicitly Deferred Beyond Milestone 3C
- **Milestone 3D:** Full Razorpay Payment History tab (`/teacher/payments`), detailed Payment Summary / Processing / Receipt / Pending / Manual Review sub-views extending existing Phase 2F screens.
- **Milestone 3E:** Teacher & Parent Messaging/Chat (`/parent/messages`, teacher chat views), standalone Teacher Notifications feed, Support tickets (`/support`), App Settings, and dedicated Reviews moderation/listing views.

---

## 3. Files Created & Modified

### Created Files
- `apps/user_app/lib/features/teacher/domain/teacher_models.dart`
- `apps/user_app/lib/features/teacher/data/teacher_file_picker.dart`
- `apps/user_app/lib/features/teacher/data/teacher_repository.dart`
- `apps/user_app/lib/features/teacher/application/teacher_providers.dart`
- `apps/user_app/lib/features/teacher/presentation/widgets/teacher_verification_components.dart`
- `apps/user_app/lib/features/teacher/presentation/teacher_onboarding_wizard_screen.dart`
- `apps/user_app/lib/features/teacher/presentation/teacher_documents_screen.dart`
- `apps/user_app/lib/features/teacher/presentation/teacher_edit_profile_screen.dart`
- `apps/user_app/lib/features/teacher/presentation/teacher_qualifications_screen.dart`
- `apps/user_app/lib/features/teacher/presentation/teacher_experience_screen.dart`
- `apps/user_app/lib/features/teacher/presentation/teacher_subjects_screen.dart`
- `apps/user_app/lib/features/teacher/presentation/teacher_availability_screen.dart`
- `apps/user_app/lib/features/teacher/presentation/teacher_opportunities_screen.dart`
- `apps/user_app/lib/features/teacher/presentation/teacher_opportunity_detail_screen.dart`
- `apps/user_app/test/milestone_3c_teacher_test.dart`
- `docs/audit/PHASE_3_MILESTONE_3C_PROGRESS_REPORT.md` (this report)

### Modified Files
- `packages/hometutorly_api/lib/hometutorly_api.dart` (re-exported `FileOptions` and `StorageException` cleanly)
- `apps/user_app/pubspec.yaml` & root `pubspec.lock` (added `file_picker: ^13.6.3` without altering Android manifests or Gradle build config)
- `apps/user_app/lib/app/router/user_router.dart` (registered all Milestone 3C Teacher `UserRoutePaths` & `GoRoute` destinations under existing RBAC guards)
- `apps/user_app/lib/features/teacher/presentation/teacher_home_screen.dart` (live stats, verification banner, readiness metrics, recent opportunities & matches)
- `apps/user_app/lib/features/teacher/presentation/teacher_profile_screen.dart` (verification badge/banner, rate/city/accepting summary, credentials navigation hub)
- `apps/user_app/lib/features/teacher/presentation/teacher_matches_screen.dart` (status filter chips, `C-02` notice, `match_status_history` dialog, mobile-safe `Wrap` header)
- `apps/user_app/test/milestone_3a_auth_nav_test.dart` (updated retired Milestone 3C preview expectation to `Filter Open Tuition Requirements`)

---

## 4. Security & Architectural Compliance

1. **Verification Immutability (`0003`):** `SupabaseTeacherRepository.upsertTeacherProfile` writes only owner-editable columns on `profiles` and `teacher_profiles` (`headline`, `bio`, `base_city`, `base_latitude`, `base_longitude`, `service_radius_km`, `hourly_rate_min`, `hourly_rate_max`, `is_accepting_students`). Admin-guarded `verification_status`, `verified_at`, `verified_by`, and `rejection_reason` are read-only in the UI.
2. **Private Storage Security (`0007`):** Uploads validate bytes (`1 .. 5,242,880`), MIME type (`application/pdf`, `image/jpeg`, `image/png`), reject `..` path traversal, prefix paths strictly with `<auth.uid()>/`, use `uploadBinary`, clean up orphaned objects if metadata insertion fails, generate 60-second signed URLs for owner previews, and disable deleting `approved` documents.
3. **Parent Privacy & Pending Decisions (`C-02` / `0004`):** Open requirement views exclude Parent contact columns and residential addresses. Participant `Accept` / `Reject` match mutation buttons are intentionally absent while `C-02` remains pending (`transition_match_status` raises `42501` for non-admin users).
4. **No Untouched Boundary Violations:** Zero modifications to frozen `V1.6.3` documents, SQL migrations `0001`–`0007`, Edge Functions, Android native configs, or Production settings; zero synthetic records seeded.

---

## 5. Verification & Test Results

Executed locally on `F:\Home Tutorly` after all edits:

### A. Formatting
- `dart format --output=none --set-exit-if-changed .`: **139 files checked, 0 changes (`exit code 0`)**.

### B. Static Analysis (`dart pub global run melos run analyze`)
- `flutter analyze --fatal-infos` across all **9 workspace packages**: **0 errors, 0 warnings, 0 infos (`SUCCESS`, exit code `0`)**.

### C. Workspace Unit & Widget Tests (`dart pub global run melos exec --concurrency=1 --dir-exists="test" -- flutter test`)
*(Sequential execution avoided Flutter Windows' `update_engine_version.ps1` concurrent write lock on `bin\cache\engine.realm`.)*

| Package | Status | Passed Tests |
|---|---|---|
| `admin_app` | `SUCCESS` | 6 passed |
| `hometutorly_auth` | `SUCCESS` | 3 passed |
| `hometutorly_core` | `SUCCESS` | 3 passed |
| `hometutorly_design_system` | `SUCCESS` | 10 passed |
| `hometutorly_models` | `SUCCESS` | 12 passed |
| `user_app` | `SUCCESS` | 50 passed |
| **Total** | **6/6 Tested Packages Passed** | **84 passed, 0 failed** |

Coverage added in `milestone_3c_teacher_test.dart`:
- Storage validation unit tests (`buildSafeStoragePath`: empty file, >5 MB, invalid MIME, `..` traversal, valid sanitization; `TeacherDocumentRecord.canOwnerDelete` lock on `approved`).
- Strict RBAC redirect checks across all new `/teacher/...` routes (`unauthenticated`, `parent`, `teacher`).
- Mobile (`390x844`), Tablet (`800x1024`), and Desktop (`1280x800`) layout checks with zero RenderFlex overflow exceptions across Dashboard, Onboarding Wizard, Verification Documents (upload + signed preview + approved lock + pending removal confirmation), Profile Editor, Subjects (`23505` duplicate handling), Qualifications, Experience, Service Area & Availability, Open Opportunities filtering without PII, and Matches `C-02` + Status History dialog.

### Runtime Environment Note
- Widget tests run against fake in-memory repository/file-picker overrides (`_FakeTeacherRepository`, `_FakeTeacherFilePicker`, `_FakeTeacherUnlockRepo`) rather than a live Supabase Development project (`dibsufmhzoodhzmrkixu`); live Storage uploads, post-migration RLS verification from device UI, and mobile `file_picker` interaction require executing the app on an Android/Desktop runtime signed into Development.

---

## 6. Next Step

Milestone 3C is complete locally and verified. **Stopped here awaiting explicit review and approval before starting Milestone 3D.**
