# Home Tutorly — Phase 3 Milestone 3A Progress Report

> **Milestone Status:** **MILESTONE 3A COMPLETE & VERIFIED (`0` Analyzer Issues, `100%` Workspace Tests Passing) — STOPPED FOR REVIEW BEFORE MILESTONE 3B**  
> **Completed Scope:** Design System expansion, Theme polish, Authentication & Onboarding screens (Parent & Teacher tracks), Adaptive 5-tab Role Navigation, and strict `GoRouter` RBAC.  
> **Scope Boundaries Maintained:** `0` DB migrations modified, `0` frozen `*V1.6.3*.md` specs modified, `0` synthetic DB records seeded, `0` Production deployments, `0` Razorpay secrets in client code.

---

## 1. Design System & Utilities Implemented

- **Shared Validators:** [input_validators.dart](file:///f:/Home%20Tutorly/packages/hometutorly_utils/lib/src/validators/input_validators.dart) — added reusable `InputValidators.phoneE164(...)` international phone validator.
- **Design System Components (`packages/hometutorly_design_system`):**
  - [app_adaptive_nav_shell.dart](file:///f:/Home%20Tutorly/packages/hometutorly_design_system/lib/src/components/app_adaptive_nav_shell.dart) — `AppAdaptiveNavShell` & `AppNavDestination` adapting automatically between bottom `NavigationBar` (`< 600dp` mobile) and `NavigationRail` (`>= 600dp` tablet/desktop, extended at `>= 1024dp`).
  - [app_skeleton.dart](file:///f:/Home%20Tutorly/packages/hometutorly_design_system/lib/src/components/app_skeleton.dart) — `AppSkeletonBox`, `AppSkeletonCard`, `AppSkeletonList`.
  - [app_feedback.dart](file:///f:/Home%20Tutorly/packages/hometutorly_design_system/lib/src/components/app_feedback.dart) — `AppBrandMark`, `AppStatusBanner`, `AppStepIndicator`.
  - [app_states.dart](file:///f:/Home%20Tutorly/packages/hometutorly_design_system/lib/src/components/app_states.dart) — added `AppSuccessState`.
  - [app_card.dart](file:///f:/Home%20Tutorly/packages/hometutorly_design_system/lib/src/components/app_card.dart) — added optional subtle `elevated` shadow (`AppShadows.sm`).
  - [app_theme.dart](file:///f:/Home%20Tutorly/packages/hometutorly_design_system/lib/src/theme/app_theme.dart) — configured Material 3 `navigationBarTheme`, `navigationRailTheme`, `chipTheme`, and `snackBarTheme` using `#E30B5D`, `#FFF0F5`, `#1E64D8`, and `Plus Jakarta Sans`.
  - [hometutorly_design_system.dart](file:///f:/Home%20Tutorly/packages/hometutorly_design_system/lib/hometutorly_design_system.dart) & [design_system_test.dart](file:///f:/Home%20Tutorly/packages/hometutorly_design_system/test/design_system_test.dart).

---

## 2. Authentication, Onboarding & Role Navigation Implemented

### Auth Repository (`packages/hometutorly_auth`)
- Modified [auth_repository.dart](file:///f:/Home%20Tutorly/packages/hometutorly_auth/lib/src/repositories/auth_repository.dart), [auth_providers.dart](file:///f:/Home%20Tutorly/packages/hometutorly_auth/lib/src/providers/auth_providers.dart), and [auth_repository_test.dart](file:///f:/Home%20Tutorly/packages/hometutorly_auth/test/auth_repository_test.dart):
  - Added `signUpWithEmailPassword` (rejects `admin`/`superAdmin` role escalation; passes non-privileged intent metadata while preserving server-side `handle_new_user()` boundary), `resendEmailVerification`, `sendPasswordResetEmail`, `updateProfileSetup`, and `saveInitialParentAddress` (`parent_profiles` + `parent_addresses`, strictly requiring `UserRole.parent`).

### User App Screens & Shells (`apps/user_app`)
- **Authentication & Onboarding:**
  - [splash_screen.dart](file:///f:/Home%20Tutorly/apps/user_app/lib/features/authentication/presentation/splash_screen.dart) (`/splash`)
  - [welcome_screen.dart](file:///f:/Home%20Tutorly/apps/user_app/lib/features/authentication/presentation/welcome_screen.dart) (`/welcome`)
  - [sign_in_screen.dart](file:///f:/Home%20Tutorly/apps/user_app/lib/features/authentication/presentation/sign_in_screen.dart) (`/sign-in` — Email/Password + Phone OTP + Forgot Password & Parent/Teacher Registration entry)
  - [register_screen.dart](file:///f:/Home%20Tutorly/apps/user_app/lib/features/authentication/presentation/register_screen.dart) (`/register?role=parent|teacher` — shared Parent & Teacher registration)
  - [verification_screen.dart](file:///f:/Home%20Tutorly/apps/user_app/lib/features/authentication/presentation/verification_screen.dart) (`/verify-contact` — email confirmation resend & Phone OTP verify)
  - [forgot_password_screen.dart](file:///f:/Home%20Tutorly/apps/user_app/lib/features/authentication/presentation/forgot_password_screen.dart) (`/forgot-password`)
  - [profile_setup_screen.dart](file:///f:/Home%20Tutorly/apps/user_app/lib/features/authentication/presentation/profile_setup_screen.dart) (`/onboarding/profile-setup`, `/parent/profile-setup`, `/teacher/profile-setup`)
  - [parent_address_setup_screen.dart](file:///f:/Home%20Tutorly/apps/user_app/lib/features/parent/presentation/parent_address_setup_screen.dart) (`/parent/address-setup`)
  - [onboarding_required_screen.dart](file:///f:/Home%20Tutorly/apps/user_app/lib/features/authentication/presentation/onboarding_required_screen.dart) & [auth_scaffold.dart](file:///f:/Home%20Tutorly/apps/user_app/lib/features/authentication/presentation/widgets/auth_scaffold.dart)
- **Adaptive 5-Tab Navigation & RBAC:**
  - [user_router.dart](file:///f:/Home%20Tutorly/apps/user_app/lib/app/router/user_router.dart), [user_shell_scaffold.dart](file:///f:/Home%20Tutorly/apps/user_app/lib/shared/widgets/user_shell_scaffold.dart), [role_module_preview_screen.dart](file:///f:/Home%20Tutorly/apps/user_app/lib/shared/widgets/role_module_preview_screen.dart)
  - Parent Tabs (`Home`, `Find Teachers`, `My Requirements`, `Messages`, `Profile`): [parent_home_screen.dart](file:///f:/Home%20Tutorly/apps/user_app/lib/features/parent/presentation/parent_home_screen.dart), [parent_profile_screen.dart](file:///f:/Home%20Tutorly/apps/user_app/lib/features/parent/presentation/parent_profile_screen.dart)
  - Teacher Tabs (`Home`, `Opportunities`, `Matches`, `Payments`, `Profile`): [teacher_home_screen.dart](file:///f:/Home%20Tutorly/apps/user_app/lib/features/teacher/presentation/teacher_home_screen.dart), [teacher_matches_screen.dart](file:///f:/Home%20Tutorly/apps/user_app/lib/features/teacher/presentation/teacher_matches_screen.dart), [teacher_match_unlock_screen.dart](file:///f:/Home%20Tutorly/apps/user_app/lib/features/teacher/presentation/teacher_match_unlock_screen.dart), [teacher_profile_screen.dart](file:///f:/Home%20Tutorly/apps/user_app/lib/features/teacher/presentation/teacher_profile_screen.dart)
  - Milestone 3A test suite: [milestone_3a_auth_nav_test.dart](file:///f:/Home%20Tutorly/apps/user_app/test/milestone_3a_auth_nav_test.dart)

---

## 3. Milestone 3A Verification Results (Observed Tool Outputs)

- `dart format --output=none --set-exit-if-changed .`: **110 files checked, 0 formatting differences (`EXIT 0`)**.
- `dart pub global run melos run analyze` (`flutter analyze --fatal-infos` across all **9** packages): **No issues found (`SUCCESS`)**.
- `dart pub global run melos run test` (`flutter test` across all **6** tested packages — `0` failed):
  - `packages/hometutorly_core`: **+3: All tests passed!**
  - `packages/hometutorly_auth`: **+3: All tests passed!**
  - `packages/hometutorly_design_system`: **+10: All tests passed!**
  - `packages/hometutorly_models`: **+12: All tests passed!**
  - `apps/admin_app`: **+6: All tests passed!**
  - `apps/user_app`: **+34: All tests passed!** (covers auth/onboarding validation, RBAC guards, mobile `NavigationBar` + desktop `NavigationRail` responsive layout checks, Phase 2F Razorpay unlock controller & widgets, and dual-role routing)

---

## 4. Honest Backend & Incomplete Scope Disclosure

1. **Self-Role Provisioning Boundary:** Under V1.6.3 `0002_identity_and_roles.sql`, `public.handle_new_user()` creates `profiles` with zero `user_roles` rows and `user_roles_insert_policy` requires `super_admin`. Therefore, newly registered users who establish a session without an assigned role are routed cleanly to `OnboardingRequiredScreen` (where they can edit `profiles` and refresh status) rather than silently elevating permissions on the client.
2. **Phone SMS OTP (`C-07`):** Phone OTP UI and verification routes are wired to `signInWithOtp` / `verifyOTP`, while live SMS delivery remains blocked until SMS provider credentials (`C-07`) are configured.
3. **Remaining Incomplete Milestones (Scheduled After Review):**
   - **Milestone 3B:** Parent Dashboard notifications/KPIs, full Parent profile management, and complete Tuition Requirement creation/editing/details/status & Parent Teacher Discovery.
   - **Milestone 3C:** Teacher onboarding steps (Education, Experience, Subjects/Classes, Service Area/Availability, Document Upload, Verification Status) and Opportunities/Matches/Accept-Reject actions (preserving `C-02` bounds).
   - **Milestone 3D:** Dedicated Payment Summary, Processing, History, and Receipt screens expanding Phase 2F unlock flow.
   - **Milestone 3E:** Conversations, Chat, Notifications, Support, Privacy/Terms, Settings, and final `PHASE_3_UI_IMPLEMENTATION_REPORT.md`.

**Stopped after Milestone 3A completion and verification. Waiting for review and explicit approval to begin Milestone 3B.**
