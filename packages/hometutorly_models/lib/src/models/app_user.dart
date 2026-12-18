import 'package:freezed_annotation/freezed_annotation.dart';

import '../enums/account_status.dart';
import '../enums/user_role.dart';

part 'app_user.freezed.dart';
part 'app_user.g.dart';

/// Deterministic outcome of resolving an authenticated user's active role
/// in the User App (`parent` / `teacher`).
sealed class UserAppRoleResolution {
  /// Base constructor for [UserAppRoleResolution].
  const UserAppRoleResolution();
}

/// Active role is persisted and valid (`parent` or `teacher` present in roles).
final class UserAppRoleResolved extends UserAppRoleResolution {
  /// Creates a [UserAppRoleResolved] with the verified [role].
  const UserAppRoleResolved(this.role);

  /// The verified active role (`parent` or `teacher`).
  final UserRole role;
}

/// User holds exactly one user-app role (`parent` or `teacher`) and no
/// persisted `activeUserRole` yet.
final class UserAppSingleRoleAvailable extends UserAppRoleResolution {
  /// Creates a [UserAppSingleRoleAvailable] with the sole available [role].
  const UserAppSingleRoleAvailable(this.role);

  /// The single user-app role held by the account.
  final UserRole role;
}

/// User holds both `parent` and `teacher` roles without an `activeUserRole`;
/// explicit user selection is required before routing.
final class UserAppRoleSelectionRequired extends UserAppRoleResolution {
  /// Creates a [UserAppRoleSelectionRequired].
  const UserAppRoleSelectionRequired();
}

/// User holds neither `parent` nor `teacher` roles and must onboard.
final class UserAppOnboardingRequired extends UserAppRoleResolution {
  /// Creates a [UserAppOnboardingRequired].
  const UserAppOnboardingRequired();
}

/// Persisted `activeUserRole` is disallowed, stale, or revoked; fail closed.
final class UserAppInvalidActiveRole extends UserAppRoleResolution {
  /// Creates a [UserAppInvalidActiveRole].
  const UserAppInvalidActiveRole();
}

/// Account status is not `active` (e.g. `suspended` or `deactivated`).
final class UserAppAccountBlocked extends UserAppRoleResolution {
  /// Creates a [UserAppAccountBlocked] with the blocking [status].
  const UserAppAccountBlocked(this.status);

  /// The non-active account status blocking access.
  final AccountStatus status;
}

/// Core authenticated user representation aligned with `public.profiles` and
/// active `public.user_roles` rows (`revoked_at IS NULL`).
@freezed
class AppUser with _$AppUser {
  /// Creates an [AppUser].
  ///
  /// Matches `CHECK (email IS NOT NULL OR phone IS NOT NULL)` in PostgreSQL:
  /// Email+Password users may lack [phone], and Phone OTP users may lack [email].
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

  /// Private constructor for custom getters and deterministic role methods.
  const AppUser._();

  /// Deserializes an [AppUser] from JSON.
  factory AppUser.fromJson(Map<String, dynamic> json) =>
      _$AppUserFromJson(json);

  /// Whether at least one contact identifier (`email` or `phone`) is present.
  bool get hasContactIdentifier =>
      (email != null && email!.trim().isNotEmpty) ||
      (phone != null && phone!.trim().isNotEmpty);

  /// Canonical user-app role set (strictly excludes `admin` and `superAdmin`).
  Set<UserRole> get userAppRoles => roles
      .where((role) => role == UserRole.parent || role == UserRole.teacher)
      .toSet();

  /// Deterministically resolves the active role for the User App.
  ///
  /// Never falls back to `roles.first`. Dual-role accounts without a valid
  /// [activeUserRole] resolve to [UserAppRoleSelectionRequired].
  UserAppRoleResolution resolveUserAppRole() {
    if (status != AccountStatus.active) {
      return UserAppAccountBlocked(status);
    }

    final available = userAppRoles;
    if (available.isEmpty) {
      return const UserAppOnboardingRequired();
    }

    if (activeUserRole != null) {
      final isAllowedUserRole = activeUserRole == UserRole.parent ||
          activeUserRole == UserRole.teacher;
      if (isAllowedUserRole && available.contains(activeUserRole)) {
        return UserAppRoleResolved(activeUserRole!);
      }
      return const UserAppInvalidActiveRole();
    }

    if (available.length == 1) {
      return UserAppSingleRoleAvailable(available.single);
    }

    return const UserAppRoleSelectionRequired();
  }

  /// Deterministically resolves the Admin App authorization role.
  ///
  /// Completely ignores [activeUserRole] and `roles.first`. Returns `null`
  /// for suspended/inactive accounts or users without `admin`/`superAdmin`.
  UserRole? resolveAdminRole() {
    if (status != AccountStatus.active) {
      return null;
    }
    if (roles.contains(UserRole.superAdmin)) {
      return UserRole.superAdmin;
    }
    if (roles.contains(UserRole.admin)) {
      return UserRole.admin;
    }
    return null;
  }
}
