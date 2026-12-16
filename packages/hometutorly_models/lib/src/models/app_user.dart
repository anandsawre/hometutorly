import 'package:freezed_annotation/freezed_annotation.dart';

import '../enums/user_role.dart';

part 'app_user.freezed.dart';
part 'app_user.g.dart';

/// Core authenticated user representation shared across Home Tutorly apps.
@freezed
class AppUser with _$AppUser {
  /// Creates an [AppUser].
  const factory AppUser({
    required String id,
    required String email,
    required UserRole role,
    String? fullName,
    String? avatarUrl,
    DateTime? createdAt,
  }) = _AppUser;

  /// Deserializes an [AppUser] from JSON.
  factory AppUser.fromJson(Map<String, dynamic> json) =>
      _$AppUserFromJson(json);
}
