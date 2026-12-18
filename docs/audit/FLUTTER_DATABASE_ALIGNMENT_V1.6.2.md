# Home Tutorly — Flutter & Database Model Alignment Plan (V1.6.2)

> **Status:** Specification & Test Plan Only — **No `.dart` source files were modified.**  
> **Inspected Files:** [user_role.dart](file:///f:/Home%20Tutorly/packages/hometutorly_models/lib/src/enums/user_role.dart) | [app_user.dart](file:///f:/Home%20Tutorly/packages/hometutorly_models/lib/src/models/app_user.dart) | [auth_repository.dart](file:///f:/Home%20Tutorly/packages/hometutorly_auth/lib/src/repositories/auth_repository.dart) | [user_router.dart](file:///f:/Home%20Tutorly/apps/user_app/lib/app/router/user_router.dart) | [admin_router.dart](file:///f:/Home%20Tutorly/apps/admin_app/lib/app/router/admin_router.dart) | [sign_in_screen.dart](file:///f:/Home%20Tutorly/apps/user_app/lib/features/authentication/presentation/sign_in_screen.dart) | [widget_test.dart](file:///f:/Home%20Tutorly/apps/user_app/test/widget_test.dart)  
> **Cross-References:** [DATABASE_SCHEMA_V1.6.2.md](file:///f:/Home%20Tutorly/docs/database/DATABASE_SCHEMA_V1.6.2.md) | [RLS_SECURITY_MATRIX_V1.6.2.md](file:///f:/Home%20Tutorly/docs/security/RLS_SECURITY_MATRIX_V1.6.2.md)

---

## 1. Current Repository Gaps Inspected

1. **`packages/hometutorly_models`:**
   - `UserRole` only contains `parent`, `teacher`, `admin` (missing `superAdmin` -> `'super_admin'`).
   - `AppUser` requires `required String email` (fails for Phone OTP users with `email = null`) and `required UserRole role` (single role), and lacks `phone`, `status`, `roles`, `activeUserRole`, and `avatarPath`.
   - `AccountStatus`, `VerificationStatus`, `ParentProfile`, `TeacherProfile`, and `ApprovedTeacherListing` do not exist yet.
2. **`packages/hometutorly_auth`:**
   - `AuthRepository` only defines `signInWithEmailPassword` and `signOut`; lacks Phone OTP sign-in/verification, `fetchCurrentAppUser()` (`profiles` + active `user_roles`), and `switchActiveRole(UserRole)` (updating `profiles.active_user_role`).
3. **`apps/user_app` & `apps/admin_app` Routing (`DISC-10`):**
   - `user_router.dart` has **no `redirect` guard** verifying `AccountStatus.active` or `resolveUserAppRole()`; `SignInScreen` currently navigates directly to `/parent` or `/teacher` via scaffold buttons.
   - `admin_router.dart` defaults to `AdminRoutePaths.dashboard` with **no authentication or `resolveAdminRole()` route guard**.

---

## 2. Target V1.6.2 Dart Models & Deterministic Role Resolution

### 2.1 Enums (`@JsonEnum(fieldRename: FieldRename.snake)`)
- `UserRole`: `parent`, `teacher`, `admin`, `superAdmin` (`@JsonValue('super_admin')`).
- `AccountStatus`: `active`, `suspended`, `pendingVerification` (`'pending_verification'`), `deactivated`.
- `VerificationStatus`: `unsubmitted`, `pending`, `approved`, `rejected`, `resubmissionRequired` (`'resubmission_required'`).

### 2.2 `AppUser` & Deterministic Resolution (Zero `roles.first` Fallback)
```dart
@freezed
sealed class UserAppRoleResolution with _$UserAppRoleResolution {
  const factory UserAppRoleResolution.resolved(UserRole role) = _Resolved;
  const factory UserAppRoleResolution.singleUserRoleAvailable(UserRole role) =
      _SingleUserRoleAvailable;
  const factory UserAppRoleResolution.selectionRequired() = _SelectionRequired;
  const factory UserAppRoleResolution.onboardingRequired() =
      _OnboardingRequired;
  const factory UserAppRoleResolution.invalidActiveRole() = _InvalidActiveRole;
  const factory UserAppRoleResolution.accountBlocked(AccountStatus status) =
      _AccountBlocked;
}
```
```dart
@freezed
class AppUser with _$AppUser {
  const AppUser._();

  const factory AppUser({
    required String id,
    String? email,
    String? phone,
    @Default('') String fullName,
    String? avatarPath,
    @Default(AccountStatus.active) AccountStatus status,
    @Default(<UserRole>[]) List<UserRole> roles,
    UserRole? activeUserRole,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) = _AppUser;

  /// Only non-admin user-app roles; strictly excludes admin & superAdmin.
  Set<UserRole> get userAppRoles => roles
      .where((r) => r == UserRole.parent || r == UserRole.teacher)
      .toSet();

  /// Deterministic User App routing resolution. NEVER uses roles.first.
  UserAppRoleResolution resolveUserAppRole() {
    if (status != AccountStatus.active) {
      return UserAppRoleResolution.accountBlocked(status);
    }

    final available = userAppRoles;
    if (available.isEmpty) {
      return const UserAppRoleResolution.onboardingRequired();
    }

    if (activeUserRole != null) {
      final isAllowedUserRole = activeUserRole == UserRole.parent ||
          activeUserRole == UserRole.teacher;
      if (isAllowedUserRole && available.contains(activeUserRole)) {
        return UserAppRoleResolution.resolved(activeUserRole!);
      }
      // Revoked, stale, or admin role in activeUserRole -> fail closed.
      return const UserAppRoleResolution.invalidActiveRole();
    }

    if (available.length == 1) {
      return UserAppRoleResolution.singleUserRoleAvailable(available.single);
    }

    // Dual-role ('parent' + 'teacher') with missing activeUserRole -> require explicit choice.
    return const UserAppRoleResolution.selectionRequired();
  }

  /// Deterministic Admin App authorization. Completely ignores activeUserRole and roles.first.
  UserRole? resolveAdminRole() {
    if (status != AccountStatus.active) return null;
    if (roles.contains(UserRole.superAdmin)) return UserRole.superAdmin;
    if (roles.contains(UserRole.admin)) return UserRole.admin;
    return null;
  }
}
```
- **Safe Backward Compatibility:** `UserRole.values.containsAll([UserRole.parent, UserRole.teacher])` remains true (`widget_test.dart`). Because `AppUser` currently has zero external callers in `apps/` or `packages/`, removing `effectiveRole` / `roles.first` introduces zero breaking changes.
- **Revoked/Suspended Handling:** `AuthRepository.fetchCurrentAppUser()` queries only `revoked_at IS NULL` rows from `public.user_roles`, and `resolveUserAppRole()` / `resolveAdminRole()` check `status == AccountStatus.active` first so suspended/deactivated users cannot authorize UI navigation (paired with DB `current_user_is_active()` enforcement).

### 2.3 Domain Profile Models (`hometutorly_models`)
- `ParentProfile`, `TeacherProfile`, and `ApprovedTeacherListing` (`list_approved_teachers` PII-free projection) follow [FLUTTER_DATABASE_ALIGNMENT_V1.6.1.md](file:///f:/Home%20Tutorly/docs/audit/FLUTTER_DATABASE_ALIGNMENT_V1.6.1.md) §2.4.

---

## 3. Required `AuthRepository`, Router & Dart Unit Test Specifications

1. **`AuthRepository` Extensions (`packages/hometutorly_auth`):**
   - `signInWithPhoneOtp(String phone)` & `verifyPhoneOtp({required String phone, required String token})`.
   - `fetchCurrentAppUser()`: reads `public.profiles` + `public.user_roles` (`revoked_at IS NULL`); validates `(email != null && email.isNotEmpty) || (phone != null && phone.isNotEmpty)`.
   - `switchActiveRole(UserRole role)`: rejects non-`{parent, teacher}` locally and updates `public.profiles.active_user_role` (server-enforced by `trg_profiles_guard`).
2. **Router Redirect Guards (`user_router.dart` & `admin_router.dart`):**
   - `user_router.dart`: routes `accountBlocked` -> suspended/deactivated screen; `onboardingRequired` -> role onboarding; `selectionRequired` / `invalidActiveRole` -> explicit role picker; `singleUserRoleAvailable` / `resolved` -> `/parent` or `/teacher`.
   - `admin_router.dart`: redirects unauthenticated or `resolveAdminRole() == null` users to Admin Sign-In / Unauthorized screen (final data access always enforced by Supabase RLS).
3. **Dart Unit Test Specifications (`packages/hometutorly_models/test/app_user_test.dart`):**
   - `UT-01`: `UserRole` JSON round-trips `'parent'`, `'teacher'`, `'admin'`, `'super_admin'`.
   - `UT-02`: Phone OTP user deserializes cleanly with `email: null, phone: '+919800000001'`.
   - `UT-03`: Suspended/deactivated `AppUser` resolves to `accountBlocked(status)` for `user_app` and `null` for `resolveAdminRole()`.
   - `UT-04`: Single-role `['teacher']` with `activeUserRole: null` resolves to `singleUserRoleAvailable(UserRole.teacher)`.
   - `UT-05`: Dual-role `['parent', 'teacher']` with `activeUserRole: null` resolves to `selectionRequired` (never picks `roles.first`).
   - `UT-06`: Dual-role with `activeUserRole: UserRole.teacher` resolves to `resolved(UserRole.teacher)`.
   - `UT-07`: Revoked or invalid `activeUserRole` (e.g., `roles: ['parent']`, `activeUserRole: UserRole.teacher` or `UserRole.admin`) resolves to `invalidActiveRole`.
   - `UT-08`: Admin resolution with `['parent', 'admin']` -> `UserRole.admin`; with `['admin', 'super_admin']` -> `UserRole.superAdmin`; with `['parent', 'teacher']` -> `null`.
