# Home Tutorly — Flutter & Database Alignment (V1.6.3 Implemented & Verified)

> **Status:** **Implemented in Dart Source & Verified via Workspace Analysis/Tests** (no longer spec-only!)  
> **Updated Packages & Apps:** `hometutorly_models`, `hometutorly_api`, `hometutorly_auth`, `user_app`, `admin_app`  
> **Cross-References:** [DATABASE_SCHEMA_V1.6.3.md](file:///f:/Home%20Tutorly/docs/database/DATABASE_SCHEMA_V1.6.3.md) | [DATABASE_SECURITY_TEST_PLAN_V1.6.3.md](file:///f:/Home%20Tutorly/docs/testing/DATABASE_SECURITY_TEST_PLAN_V1.6.3.md) | [V1.6.3_FINAL_REVIEW_REPORT.md](file:///f:/Home%20Tutorly/docs/audit/V1.6.3_FINAL_REVIEW_REPORT.md)

---

## 1. Implemented Model & Serialization Alignment (`hometutorly_models`)

All Freezed & JSON-serializable code generation was updated and regenerated (`build.yaml` with `field_rename: snake`, `explicit_to_json: true`):

- **[user_role.dart](file:///f:/Home%20Tutorly/packages/hometutorly_models/lib/src/enums/user_role.dart):** `parent`, `teacher`, `admin`, `superAdmin` (`@JsonValue('super_admin')`).
- **[account_status.dart](file:///f:/Home%20Tutorly/packages/hometutorly_models/lib/src/enums/account_status.dart):** `active`, `suspended`, `pendingVerification` (`pending_verification`), `deactivated`.
- **[verification_status.dart](file:///f:/Home%20Tutorly/packages/hometutorly_models/lib/src/enums/verification_status.dart):** `unsubmitted`, `pending`, `approved`, `rejected`, `resubmissionRequired` (`resubmission_required`).
- **[app_user.dart](file:///f:/Home%20Tutorly/packages/hometutorly_models/lib/src/models/app_user.dart):** Supports nullable `email` & `phone`, `avatarPath`, `status`, multi-role `roles`, nullable `activeUserRole`, `hasContactIdentifier`, `userAppRoles`, deterministic `resolveUserAppRole()` (never falls back to `roles.first`; dual-role accounts without valid `activeUserRole` resolve to `UserAppRoleSelectionRequired`; revoked/stale/admin `activeUserRole` resolves fail-closed to `UserAppInvalidActiveRole`), and `resolveAdminRole()` (ignores `activeUserRole` and `roles.first`).
- **[parent_profile.dart](file:///f:/Home%20Tutorly/packages/hometutorly_models/lib/src/models/parent_profile.dart)**, **[teacher_profile.dart](file:///f:/Home%20Tutorly/packages/hometutorly_models/lib/src/models/teacher_profile.dart)**, **[approved_teacher_listing.dart](file:///f:/Home%20Tutorly/packages/hometutorly_models/lib/src/models/approved_teacher_listing.dart):** Match PostgreSQL snake_case columns for `parent_profiles`, `teacher_profiles`, and `list_approved_teachers(...)`.

---

## 2. Implemented Auth & Guarded Router Behavior (`hometutorly_auth`, `user_app`, `admin_app`)

- **[hometutorly_api.dart](file:///f:/Home%20Tutorly/packages/hometutorly_api/lib/hometutorly_api.dart):** Exports `OtpType` cleanly alongside `AuthState`, `GoTrueClient`, `Session`, `Supabase`, `SupabaseClient`, `User`.
- **[auth_repository.dart](file:///f:/Home%20Tutorly/packages/hometutorly_auth/lib/src/repositories/auth_repository.dart) & [auth_providers.dart](file:///f:/Home%20Tutorly/packages/hometutorly_auth/lib/src/providers/auth_providers.dart):**
  - Implements `signInWithPhoneOtp`, `verifyPhoneOtp`, `fetchCurrentAppUser` (fetches `profiles` + `user_roles` filtered by `.isFilter('revoked_at', null)`), and `switchActiveRole(UserRole)` (client-side guard blocks non-`parent`/`teacher` roles before Postgres `trg_profiles_guard` validates role membership).
  - Fail-closed `UninitializedAuthRepository` when Supabase is not initialized; `CurrentAppUserNotifier` keeps UI auth state synchronized with router guards.
- **`apps/user_app` ([user_router.dart](file:///f:/Home%20Tutorly/apps/user_app/lib/app/router/user_router.dart), [sign_in_screen.dart](file:///f:/Home%20Tutorly/apps/user_app/lib/features/authentication/presentation/sign_in_screen.dart), [role_selection_screen.dart](file:///f:/Home%20Tutorly/apps/user_app/lib/features/authentication/presentation/role_selection_screen.dart), [account_blocked_screen.dart](file:///f:/Home%20Tutorly/apps/user_app/lib/features/authentication/presentation/account_blocked_screen.dart), [onboarding_required_screen.dart](file:///f:/Home%20Tutorly/apps/user_app/lib/features/authentication/presentation/onboarding_required_screen.dart), [user_shell_scaffold.dart](file:///f:/Home%20Tutorly/apps/user_app/lib/shared/widgets/user_shell_scaffold.dart)):**
  - Removed unauthenticated `Continue as Parent` / `Continue as Teacher` route bypass buttons from `SignInScreen`; added Email+Password and Phone OTP modes backed by `CurrentAppUserNotifier`.
  - Added reactive `GoRouter` `redirect` via `resolveUserAppRedirect(AppUser?, location)` isolating `/parent`, `/teacher`, `/select-role`, `/onboarding`, `/account-blocked`, and `/sign-in`.
- **`apps/admin_app` ([admin_router.dart](file:///f:/Home%20Tutorly/apps/admin_app/lib/app/router/admin_router.dart), [admin_sign_in_screen.dart](file:///f:/Home%20Tutorly/apps/admin_app/lib/features/authentication/presentation/admin_sign_in_screen.dart), [admin_unauthorized_screen.dart](file:///f:/Home%20Tutorly/apps/admin_app/lib/features/authentication/presentation/admin_unauthorized_screen.dart), [admin_header_shell.dart](file:///f:/Home%20Tutorly/apps/admin_app/lib/shared/widgets/admin_header_shell.dart)):**
  - Added reactive `GoRouter` `redirect` via `resolveAdminAppRedirect(AppUser?, location)` enforcing `resolveAdminRole()`, rejecting unauthenticated users (`/sign-in`) and non-admin or suspended accounts (`/unauthorized`), with header `Sign Out` and dynamic `Admin`/`Super Admin` role badge.
- *(Reminder: Client-side route guards improve UX safety; server-side PostgreSQL RLS & `SECURITY DEFINER` RPCs remain the authoritative security boundary.)*

---

## 3. Dart & Widget Test Coverage (`UT-01`–`UT-08` + Router & Auth Tests)

Executed locally via `flutter test` / `melos run test` in:
- [app_user_test.dart](file:///f:/Home%20Tutorly/packages/hometutorly_models/test/app_user_test.dart) (`UT-01`–`UT-08` + enum & snake_case model serialization: **12 tests**)
- [auth_repository_test.dart](file:///f:/Home%20Tutorly/packages/hometutorly_auth/test/auth_repository_test.dart) (`UninitializedAuthRepository` fail-closed + `switchActiveRole`/`signOut`: **2 tests**)
- [apps/user_app/test/widget_test.dart](file:///f:/Home%20Tutorly/apps/user_app/test/widget_test.dart) (`resolveUserAppRedirect` unit tests + unauthenticated/dual-role/suspended widget tests: **8 tests**)
- [apps/admin_app/test/widget_test.dart](file:///f:/Home%20Tutorly/apps/admin_app/test/widget_test.dart) (`resolveAdminAppRedirect` unit tests + unauthenticated/parent-denied/Super Admin widget tests: **6 tests**)
