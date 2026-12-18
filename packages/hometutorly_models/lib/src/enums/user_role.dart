import 'package:json_annotation/json_annotation.dart';

/// Supported user roles across Home Tutorly applications (`public.app_role`).
@JsonEnum(fieldRename: FieldRename.snake)
enum UserRole {
  /// Parent or guardian looking for a tutor.
  parent,

  /// Tutor or teacher offering home tutoring services.
  teacher,

  /// Platform administrator with scoped permissions.
  admin,

  /// Top-level platform super administrator.
  superAdmin,
}
