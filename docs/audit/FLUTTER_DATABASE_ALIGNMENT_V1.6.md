# Home Tutorly — Flutter & Database Model Alignment Plan (V1.6)

> **Purpose:** Aligns `packages/hometutorly_models` (and consuming auth/feature packages) with `DATABASE_SCHEMA_V1.6.md` without prematurely breaking existing `user_app` / `admin_app` APIs.  
> **Inspected Code:** [user_role.dart](file:///f:/Home%20Tutorly/packages/hometutorly_models/lib/src/enums/user_role.dart) | [app_user.dart](file:///f:/Home%20Tutorly/packages/hometutorly_models/lib/src/models/app_user.dart) | [auth_repository.dart](file:///f:/Home%20Tutorly/packages/hometutorly_auth/lib/src/repositories/auth_repository.dart) | [widget_test.dart](file:///f:/Home%20Tutorly/apps/user_app/test/widget_test.dart)  
> **Important:** No `.dart` source files were modified during V1.6 specification preparation.

---

## 1. Current Drift Observed in `packages/hometutorly_models`

1. **`UserRole` (`lib/src/enums/user_role.dart`):**
   - Currently has `parent`, `teacher`, `admin`.
   - **Missing:** `superAdmin` (`@JsonValue('super_admin')`) matching `public.app_role`.
2. **`AppUser` (`lib/src/models/app_user.dart`):**
   - Currently defines `required String email` (non-nullable) and `required UserRole role` (single role), plus `avatarUrl` (whereas DB `profiles` stores `avatar_path` in a private bucket!).
   - **Contradictions with `DATABASE_SCHEMA_V1.6.md`:**
     - `profiles.email` is **nullable** (Phone OTP users have `phone` without `email`).
     - `profiles.phone` is missing from `AppUser`.
     - `profiles.status` (`account_status`) and `profiles.active_user_role` (`app_role?`) are missing.
     - Single account can hold multiple rows in `public.user_roles` (`List<UserRole> roles`).
3. **Missing Domain Profile & Verification Models:**
   - No Dart enums/models yet for `AccountStatus`, `VerificationStatus`, `ParentProfile`, or `TeacherProfile`.

---

## 2. Target V1.6 Model Definitions (Non-Breaking Evolution)

### 2.1 Enum Updates
1. **`UserRole`** (`@JsonEnum(fieldRename: FieldRename.snake)`):
   - `parent`, `teacher`, `admin`, `superAdmin` (`'super_admin'`).
   - Preserves `UserRole.values.containsAll([UserRole.parent, UserRole.teacher])` tested in `apps/user_app/test/widget_test.dart`.
2. **`AccountStatus`** (`@JsonEnum(fieldRename: FieldRename.snake)` — matches `public.account_status`):
   - `active`, `suspended`, `pendingVerification` (`'pending_verification'`), `deactivated`.
3. **`VerificationStatus`** (`@JsonEnum(fieldRename: FieldRename.snake)` — matches `public.verification_status`):
   - `unsubmitted`, `pending`, `approved`, `rejected`, `resubmissionRequired` (`'resubmission_required'`).

### 2.2 `AppUser` (`profiles` + `user_roles` Projection)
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
    @Deprecated('Use signed URL resolved from avatarPath') String? avatarUrl,
    @Default(AccountStatus.active) AccountStatus status,
    @Default(<UserRole>[]) List<UserRole> roles,
    UserRole? activeUserRole,
    @Deprecated('Use roles and activeUserRole') UserRole? role,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) = _AppUser;

  /// Backward-compatible effective role accessor:
  /// prefers activeUserRole, then first assigned role.
  UserRole? get effectiveRole =>
      activeUserRole ?? role ?? (roles.isNotEmpty ? roles.first : null);
}
```
- **Backward Compatibility:** Keeping optional `@Deprecated` `role` and `avatarUrl` fields alongside `roles`, `activeUserRole`, `avatarPath`, and `effectiveRole` ensures zero breaking compile errors across existing screens/tests while migrating to multi-role & Phone OTP support.
- **Validation Invariant:** Assert `(email != null && email!.isNotEmpty) || (phone != null && phone!.isNotEmpty)` in repository deserialization helpers, matching `CHECK (email IS NOT NULL OR phone IS NOT NULL)`.

### 2.3 New Profile Models (`hometutorly_models`)
1. **`ParentProfile`** (`public.parent_profiles`):
   - `required String userId`, `String? guardianRelation`, `String? emergencyContactPhone`, `DateTime? createdAt`, `DateTime? updatedAt`.
2. **`TeacherProfile`** (`public.teacher_profiles` — private/owner view):
   - `required String userId`, `String? headline`, `String? bio`, `@Default(VerificationStatus.unsubmitted) VerificationStatus verificationStatus`, `DateTime? verifiedAt`, `String? verifiedBy`, `String? rejectionReason`, `String? baseCity`, `double? baseLatitude`, `double? baseLongitude`, `@Default(10) int serviceRadiusKm`, `double? hourlyRateMin`, `double? hourlyRateMax`, `@Default(true) bool isAcceptingStudents`, `DateTime? createdAt`, `DateTime? updatedAt`.
3. **`ApprovedTeacherListing`** (`public.list_approved_teachers(...)` RPC projection):
   - `required String teacherId`, `required String fullName`, `String? avatarPath`, `String? headline`, `String? bio`, `String? baseCity`, `required int serviceRadiusKm`, `double? hourlyRateMin`, `double? hourlyRateMax`, `required bool isAcceptingStudents`, `@Default(<TeacherSubjectSummary>[]) List<TeacherSubjectSummary> subjects`.
   - Explicitly omits `email`, `phone`, `rejectionReason`, and `verifiedBy`.

---

## 3. Auth Repository & Codegen Plan (Post-Approval)

1. Extend `AuthRepository` (`packages/hometutorly_auth`) with `signInWithPhoneOtp` / `verifyPhoneOtp`, `fetchCurrentAppUser()` (querying `profiles` + `user_roles` via RLS), and `switchActiveRole(UserRole)` (updating `profiles.active_user_role`, validated server-side by `trg_profiles_guard`).
2. Run `melos run build_runner` and `melos run test` after updating `packages/hometutorly_models` so Freezed/JSON generated files (`.freezed.dart`, `.g.dart`) stay synchronized.
