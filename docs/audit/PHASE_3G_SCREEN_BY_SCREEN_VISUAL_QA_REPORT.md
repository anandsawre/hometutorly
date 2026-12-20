# Home Tutorly — Phase 3G Screen-by-Screen Premium UI Polish & Visual QA Report (Final Completion Pass)

**Date:** 2026-12-20  
**Repository:** `F:\Home Tutorly`  
**Application:** `apps/user_app` (Parent + Teacher) & shared Design System (`packages/hometutorly_design_system`)  
**Baseline Commit:** `a7665a1` (Phase 3F)

---

## 1. Executive Summary

The **Phase 3G Final Completion Pass** achieved **100% individual screenshot capture coverage** across all **49 screen files** in `apps/user_app` plus **3 empty/error state captures** (**58 rendered PNGs total**) under `docs/visual-qa/phase-3g/`. Every screenshot uses bundled `Plus Jakarta Sans` (5 weights) and Flutter SDK `MaterialIcons-Regular.otf` rendered via headless Flutter `WidgetTester` (`RepaintBoundary` -> PNG) with controlled in-memory fakes.

- **Zero** modifications were made to SQL migrations (`0001`–`0007`), RLS policies, Edge Functions, frozen V1.6.3 specs, or Production configuration (`eqnktgxxkgdufklpgbth`).
- **Zero** synthetic records were seeded into the Supabase Development database (`dibsufmhzoodhzmrkixu`).
- **Zero** analyzer issues (`--fatal-infos`), **0** formatting diffs, **181 / 181** Flutter tests passing, and **35 passed | 0 failed | 1 ignored** Deno Edge Function tests.

---

## 2. Complete Screen-by-Screen Coverage Matrix (49 / 49 Screens + 3 States)

### A. Parent Screens (13 / 13)

| # | Screen | File | Viewport(s) | Screenshot Path (`docs/visual-qa/phase-3g/`) | QA Result |
| --- | --- | --- | --- | --- | --- |
| 1 | Parent Dashboard | `parent_home_screen.dart` | Mobile, Desktop | `parent/parent_home_mobile.png`, `parent/parent_home_desktop.png` | Pass (inspected; nav label fixed to `Requests`) |
| 2 | Find Teachers | `parent_find_teachers_screen.dart` | Mobile, Desktop | `parent/parent_find_teachers_mobile.png`, `parent/parent_find_teachers_desktop.png` | Pass (redesigned & inspected; rupee/pin icon gap fixed) |
| 3 | My Requirements | `parent_requirements_screen.dart` | Tablet, Mobile (Empty) | `parent/parent_requirements_tablet.png`, `states/parent_requirements_empty_mobile.png` | Pass (redesigned & inspected; critical mobile CTA squeeze fixed) |
| 4 | Requirement Wizard | `parent_requirement_wizard_screen.dart` | Mobile, Desktop | `parent/parent_requirement_wizard_mobile.png`, `parent/parent_requirement_wizard_desktop.png` | Pass (inspected; mobile app-bar truncation fixed to `New Requirement`) |
| 5 | Requirement Details | `parent_requirement_detail_screen.dart` | Tablet | `parent/parent_requirement_detail_tablet.png` | Captured, zero exceptions |
| 6 | Teacher Public Profile | `parent_teacher_detail_screen.dart` | Desktop | `parent/parent_teacher_detail_desktop.png` | Pass (inspected; zero PII exposed) |
| 7 | Matched Teachers | `parent_matches_screen.dart` | Mobile | `parent/parent_matches_mobile.png` | Pass (redesigned & inspected) |
| 8 | Match Details | `parent_match_detail_screen.dart` | Mobile | `parent/parent_match_detail_mobile.png` | Pass (inspected; backticks & ISO timestamp fixed) |
| 9 | Parent Profile | `parent_profile_screen.dart` | Mobile | `parent/parent_profile_mobile.png` | Pass (inspected; raw table names cleaned) |
| 10 | Edit Profile | `parent_edit_profile_screen.dart` | Tablet | `parent/parent_edit_profile_tablet.png` | Captured, zero exceptions |
| 11 | Saved Addresses | `parent_addresses_screen.dart` | Mobile | `parent/parent_addresses_mobile.png` | Captured, zero exceptions |
| 12 | Address Setup | `parent_address_setup_screen.dart` | Mobile | `parent/parent_address_setup_mobile.png` | Captured, zero exceptions |
| 13 | Parent Notifications | `parent_notifications_screen.dart` | Mobile | `parent/parent_notifications_mobile.png` | Captured, zero exceptions |

### B. Teacher Screens (18 / 18)

| # | Screen | File | Viewport(s) | Screenshot Path (`docs/visual-qa/phase-3g/`) | QA Result |
| --- | --- | --- | --- | --- | --- |
| 14 | Teacher Dashboard | `teacher_home_screen.dart` | Mobile, Desktop | `teacher/teacher_home_mobile.png`, `teacher/teacher_home_desktop.png` | Pass (inspected) |
| 15 | Teacher Onboarding Wizard | `teacher_onboarding_wizard_screen.dart` | Mobile, Desktop | `teacher/teacher_onboarding_wizard_mobile.png`, `teacher/teacher_onboarding_wizard_desktop.png` | Pass (inspected; raw table names removed from Step 1 subtitle) |
| 16 | Teacher Profile | `teacher_profile_screen.dart` | Mobile | `teacher/teacher_profile_mobile.png` | Pass (inspected) |
| 17 | Edit Profile | `teacher_edit_profile_screen.dart` | Tablet | `teacher/teacher_edit_profile_tablet.png` | Captured, zero exceptions |
| 18 | Qualifications | `teacher_qualifications_screen.dart` | Mobile | `teacher/teacher_qualifications_mobile.png` | Pass (inspected; mobile app-bar truncation fixed to `Qualifications`) |
| 19 | Teaching Experience | `teacher_experience_screen.dart` | Tablet | `teacher/teacher_experience_tablet.png` | Pass (inspected) |
| 20 | Subjects & Classes | `teacher_subjects_screen.dart` | Mobile | `teacher/teacher_subjects_mobile.png` | Captured, zero exceptions |
| 21 | Service Area & Availability | `teacher_availability_screen.dart` | Tablet | `teacher/teacher_availability_tablet.png` | Pass (redesigned & inspected; backticks removed) |
| 22 | Verification & Documents | `teacher_documents_screen.dart` | Desktop | `teacher/teacher_documents_desktop.png` | Pass (inspected) |
| 23 | Opportunities | `teacher_opportunities_screen.dart` | Desktop | `teacher/teacher_opportunities_desktop.png` | Pass (redesigned & inspected) |
| 24 | Opportunity Details | `teacher_opportunity_detail_screen.dart` | Tablet | `teacher/teacher_opportunity_detail_tablet.png` | Captured, zero exceptions |
| 25 | Teacher Matches | `teacher_matches_screen.dart` | Mobile | `teacher/teacher_matches_mobile.png` | Captured, zero exceptions |
| 26 | Contact Unlock | `teacher_match_unlock_screen.dart` | Mobile | `teacher/teacher_match_unlock_mobile.png` | Pass (inspected; duplicate `Grade Class 10` & snake_case badge fixed) |
| 27 | Payment Dashboard | `teacher_payments_dashboard_screen.dart` | Mobile | `teacher/teacher_payments_dashboard_mobile.png` | Pass (inspected) |
| 28 | Payment History | `teacher_payment_history_screen.dart` | Tablet | `teacher/teacher_payment_history_tablet.png` | Pass (redesigned & inspected) |
| 29 | Payment Details | `teacher_payment_detail_screen.dart` | Tablet | `teacher/teacher_payment_detail_tablet.png` | Pass (inspected; C-01 guarded banner clear) |
| 30 | Payment Processing | `teacher_payment_processing_screen.dart` | Mobile | `teacher/teacher_payment_processing_mobile.png` | Pass (inspected) |
| 31 | Payment Receipt | `teacher_payment_receipt_screen.dart` | Tablet | `teacher/teacher_payment_receipt_tablet.png` | Pass (inspected) |

### C. Shared, Communication, Settings & Auth Screens (18 / 18)

| # | Screen | File | Viewport(s) | Screenshot Path (`docs/visual-qa/phase-3g/`) | QA Result |
| --- | --- | --- | --- | --- | --- |
| 32 | Conversations List | `conversations_list_screen.dart` | Mobile | `shared/conversations_list_mobile.png` | Pass (inspected) |
| 33 | Chat Interface | `conversation_chat_screen.dart` | Mobile | `shared/chat_mobile.png` | Pass (redesigned & inspected) |
| 34 | Notifications Feed | `notifications_feed_screen.dart` | Mobile | `shared/notifications_feed_mobile.png` | Pass (inspected) |
| 35 | Support Tickets | `support_tickets_screen.dart` | Desktop | `shared/support_tickets_desktop.png` | Pass (redesigned & inspected) |
| 36 | Support Ticket Detail | `support_ticket_detail_screen.dart` | Tablet | `shared/support_ticket_detail_tablet.png` | Captured, zero exceptions |
| 37 | Reviews & Moderation | `reviews_screen.dart` | Tablet | `shared/reviews_tablet.png` | Pass (redesigned & inspected) |
| 38 | App Settings | `app_settings_screen.dart` | Mobile | `shared/app_settings_mobile.png` | Pass (inspected) |
| 39 | Privacy Policy | `legal_document_screen.dart` | Mobile | `shared/privacy_policy_mobile.png` | Pass (inspected; backticks removed from bucket list) |
| 40 | Terms of Service | `legal_document_screen.dart` | Tablet | `shared/terms_of_service_tablet.png` | Captured, zero exceptions |
| 41 | Splash | `splash_screen.dart` | Mobile | `shared/splash_mobile.png` | Captured, zero exceptions |
| 42 | Welcome | `welcome_screen.dart` | Mobile | `shared/welcome_mobile.png` | Pass (inspected) |
| 43 | Sign In | `sign_in_screen.dart` | Mobile | `shared/sign_in_mobile.png` | Pass (inspected) |
| 44 | Register | `register_screen.dart` | Tablet | `shared/register_tablet.png` | Captured, zero exceptions |
| 45 | Verification | `verification_screen.dart` | Mobile | `shared/verification_mobile.png` | Captured, zero exceptions |
| 46 | Forgot Password | `forgot_password_screen.dart` | Mobile | `shared/forgot_password_mobile.png` | Captured, zero exceptions |
| 47 | Profile Setup | `profile_setup_screen.dart` | Mobile | `shared/profile_setup_mobile.png` | Captured, zero exceptions |
| 48 | Role Selection | `role_selection_screen.dart` | Mobile | `shared/role_selection_mobile.png` | Captured, zero exceptions |
| 49 | Onboarding Required | `onboarding_required_screen.dart` | Mobile | `shared/onboarding_required_mobile.png` | Captured, zero exceptions |
| 50 | Account Blocked | `account_blocked_screen.dart` | Mobile | `shared/account_blocked_mobile.png` | Captured, zero exceptions |

### D. Empty & Error State Captures (3 / 3)

| State | Screen | Viewport | Screenshot Path | QA Result |
| --- | --- | --- | --- | --- |
| Empty | My Requirements | Mobile (`390×844`) | `states/parent_requirements_empty_mobile.png` | Pass (inspected after hero fix) |
| Empty | Teacher Matches | Mobile (`390×844`) | `states/teacher_matches_empty_mobile.png` | Captured, zero exceptions |
| Error | Find Teachers | Mobile (`390×844`) | `states/parent_find_teachers_error_mobile.png` | Pass (inspected; clear retry CTA) |

---

## 3. All Visual & Copy Defects Found and Fixed (Both Passes)

1. **Mobile hero squeeze on My Requirements (`parent_requirements_screen.dart`):** Moving `New Requirement` button from `AppHeroBanner.trailing` to `footer` fixed the ~50px title column squeeze on `390×844`.
2. **Mobile bottom-nav wrapping (`user_shell_scaffold.dart`):** Shortened `'My Requirements'` nav tab label to `'Requests'` (keeping `'My Requirements'` page titles intact); updated `milestone_3b_parent_test.dart:683`.
3. **App-bar title truncation (`parent_requirement_wizard_screen.dart`, `teacher_qualifications_screen.dart`):** Shortened `'Create Tuition Requirement'` -> `'New Requirement'` (`'Edit Requirement'`) and `'Education & Qualifications'` -> `'Qualifications'` so titles fit cleanly on `390×844`.
4. **Raw database identifiers / markdown backticks in user-facing copy:**
   - `teacher_availability_screen.dart`: Removed ``(`teacher_profiles`)`` from `Service Area Summary`.
   - `teacher_onboarding_wizard_screen.dart`: Removed `Persisted to profiles & teacher_profiles` -> `'Your public educator profile details'`.
   - `parent_match_detail_screen.dart`: Removed ``(`match_status_history`)`` and formatted raw ISO timestamps into readable `'DD Mon YYYY, HH:mm'`.
   - `parent_profile_screen.dart`: Replaced `Stored in parent_profiles & parent_preferences` with `'Your guardian details and learning preferences'`.
   - `legal_document_screen.dart`: Removed literal markdown backticks around Storage bucket names.
5. **Duplicate grade prefix & raw status badge (`teacher_match_unlock_screen.dart`):** Fixed `'Grade Class 10'` -> `'Class 10'` and humanized `'teacher_accepted'` -> `'Teacher Accepted'`.
6. **Icon/text spacing (`parent_find_teachers_screen.dart`):** Added `SizedBox(width: 4)` after `Icons.currency_rupee` and widened location pin gap to `6px`.
7. **Screenshot harness icon font loading (`visual_qa_capture_test.dart`, `visual_qa_remaining_capture_test.dart`):** Registered `MaterialIcons-Regular.otf` alongside `PlusJakartaSans-*.ttf` so all 58 PNGs render real icons and typography.

---

## 4. Verification Results (Actual Executed Commands)

| Check | Command | Result |
| --- | --- | --- |
| **Formatting** | `dart format --output=none --set-exit-if-changed .` | **167 files (0 changed)** |
| **Static Analysis (`--fatal-infos`)** | `flutter analyze --fatal-infos` (all 9 packages) | **9 / 9 packages passed (0 issues)** |
| **Flutter Tests — Shared & Admin** | `melos exec --concurrency=1 --dir-exists="test" -- flutter test` | **38 / 38 passed** (`admin_app`: 6, `hometutorly_auth`: 7, `hometutorly_core`: 3, `hometutorly_design_system`: 10, `hometutorly_models`: 12) |
| **Flutter Tests — `user_app`** | `flutter test --no-pub` | **143 / 143 passed** (85 functional + 16 Pass-1 QA + 42 Final-Pass QA captures) |
| **Deno Type Check** | `deno task check` | **Exit `0`** |
| **Deno Edge Function Tests** | `deno task test` | **35 passed \| 0 failed \| 1 ignored** |

---

## 5. Remaining Limitations

- **Live Device / Browser QA:** Screenshots were rendered via headless Flutter `WidgetTester`. Native Android/iOS device QA is still required for Razorpay Checkout SDK callbacks, file-picker permissions, and live Supabase Development Auth/Storage interactions.
- **Pending Business Decisions:** `C-01` through `C-08` remain strictly fail-closed per frozen V1.6.3 specifications.
- **Not Auto-Committed:** All Phase 3G edits, 58 PNG screenshots, 2 QA capture suites, and this report remain uncommitted awaiting your review and approval.
