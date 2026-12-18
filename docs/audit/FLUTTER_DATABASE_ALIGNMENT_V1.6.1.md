# Home Tutorly — Flutter & Database Model Alignment Plan (V1.6.1)

> **Purpose:** Aligns `packages/hometutorly_models` and `packages/hometutorly_auth` with `DATABASE_SCHEMA_V1.6.1.md` using **deterministic, unambiguous role resolution** (V1.6.1 Correction #7).  
> **Inspected Code:** [user_role.dart](file:///f:/Home%20Tutorly/packages/hometutorly_models/lib/src/enums/user_role.dart) | [app_user.dart](file:///f:/Home%20Tutorly/packages/hometutorly_models/lib/src/models/app_user.dart) | [auth_repository.dart](file:///f:/Home%20Tutorly/packages/hometutorly_auth/lib/src/repositories/auth_repository.dart) | [widget_test.dart](file:///f:/Home%20Tutorly/apps/user_app/test/widget_test.dart)  
> **Important:** No `.dart` source files were modified in V1.6.1 specification preparation.

---

## 1. Current Drift & V1.6 Role-Resolution Defect Fixed

1. **`packages/hometutorly_models` Drift:** `UserRole` omits `superAdmin`; `AppUser` assumes non-null `email`, single `UserRole role`, and lacks `phone`, `status`, `roles`, `activeUserRole`, and `avatarPath`.
2. **V1.6 `roles.first` Ambiguity Removed (V1.6.1 Correction #7):**
   - `FLUTTER_DATABASE_ALIGNMENT_V1.6.md` §2.2 used `activeUserRole ?? role ?? (roles.isNotEmpty ? roles.first : null)`.
   - **Why Unsafe:** `roles` from `public.user_roles` may contain multiple roles (e.g., `['parent', 'teacher']` or `['parent', 'admin']`) in arbitrary order. Falling back to `roles.first` performs an **implicit, non-deterministic authorization/routing choice** and could surface an Admin role inside `user_app` or bypass explicit Parent/Teacher mode selection.

---

## 2. Target V1.6.1 Dart Enums & Models

### 2.1 Enums (`@JsonEnum(fieldRename: FieldRename.snake)`)
- `UserRole`: `parent`, `teacher`, `admin`, `superAdmin` (`'super_admin'`).
- `AccountStatus`: `active`, `suspended`, `pendingVerification` (`'pending_verification'`), `deactivated`.
- `VerificationStatus`: `unsubmitted`, `pending`, `approved`, `rejected`, `resubmissionRequired` (`'resubmission_required'`).

### 2.2 Deterministic Role Resolution on `AppUser`

```dart
enum UserAppRoleResolutionStatus {
  /// User holds an explicit, valid activeUserRole ('parent' or 'teacher') present in roles.
  resolved,

  /// User holds exactly one user-app role ('parent' OR 'teacher') and no activeUserRole persisted yet.
  singleUserRoleAvailable,

  /// User holds both 'parent' and 'teacher' roles; explicit UI selection required before routing.
  selectionRequired,

  /// Account has neither 'parent' nor 'teacher' role -> route to onboarding (enable-user-role).
  onboardingRequired,

  /// activeUserRole was set to a disallowed/revoked role -> fail closed and prompt re-selection.
  invalidActiveRole,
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

  /// Canonical user-app role set (strictly excludes admin / superAdmin).
  Set<UserRole> get userAppRoles => roles
      .where((r) => r == UserRole.parent || r == UserRole.teacher)
      .toSet();

  /// Deterministic User App resolution: NEVER falls back to roles.first.
  UserAppRoleResolution resolveUserAppRole() {
    final available = userAppRoles;
    if (available.isEmpty) {
      return const UserAppRoleResolution.onboardingRequired();
    }

    if (activeUserRole != null) {
      final isValidUserRole = activeUserRole == UserRole.parent ||
          activeUserRole == UserRole.teacher;
      if (isValidUserRole && available.contains(activeUserRole)) {
        return UserAppRoleResolution.resolved(activeUserRole!);
      }
      // Fail closed if activeUserRole is stale, revoked, or an admin role.
      return const UserAppRoleResolution.invalidActiveRole();
    }

    if (available.length == 1) {
      return UserAppRoleResolution.singleUserRoleAvailable(available.single);
    }

    // Dual-role ('parent' + 'teacher') with activeUserRole == null: require explicit user choice.
    return const UserAppRoleResolution.selectionRequired();
  }

  /// Deterministic Admin App authorization: checks explicit role membership, never activeUserRole or roles.first.
  UserRole? resolveAdminRole() {
    if (roles.contains(UserRole.superAdmin)) return UserRole.superAdmin;
    if (roles.contains(UserRole.admin)) return UserRole.admin;
    return null;
  }
}
```

### 2.3 Safe Backward Compatibility
- Existing tests (`UserRole.values.containsAll([UserRole.parent, UserRole.teacher])` in `apps/user_app/test/widget_test.dart`) continue passing unchanged.
- `AppUser` currently has **zero** external callers in `apps/` or `packages/` outside `hometutorly_models` (verified by full workspace `.dart` scan), so removing the ambiguous `role` / `roles.first` fallback is safe and introduces no breaking surface. If an external JSON adapter requires legacy single-role deserialization during transition, a dedicated `AppUserLegacyAdapter.fromLegacyJson(...)` factory can map `json['role']` into `roles: [parsedRole]` explicitly without exposing an ambiguous `effectiveRole` getter.

### 2.4 Domain Profile Models
- **`ParentProfile`** (`public.parent_profiles`), **`TeacherProfile`** (`public.teacher_profiles`), and **`ApprovedTeacherListing`** (`public.list_approved_teachers(...)` projection excluding `email`, `phone`, `rejection_reason`, `verified_by`) follow [FLUTTER_DATABASE_ALIGNMENT_V1.6.md](file:///f:/Home%20Tutorly/docs/audit/FLUTTER_DATABASE_ALIGNMENT_V1.6.md) §2.3.

---

## 3. Verification Method (Post-Approval Implementation Phase)
- Unit tests in `packages/hometutorly_models/test/` covering:
  1. Single-role (`parent` only / `teacher` only) -> `singleUserRoleAvailable` / `resolved`.
  2. Dual-role (`['parent', 'teacher']`) with `activeUserRole == null` -> `selectionRequired` (never picks `roles.first`).
  3. Revoked or `'admin'` in `activeUserRole` -> `invalidActiveRole` (fails closed).
  4. Admin app resolution with `['parent', 'admin']` -> `UserRole.admin`; with `['admin', 'super_admin']` -> `UserRole.superAdmin`; with `['parent']` -> `null`.
  5. Phone OTP user deserialization (`email: null, phone: '+91...'`).
