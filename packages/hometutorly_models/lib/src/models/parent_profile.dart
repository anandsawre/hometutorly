import 'package:freezed_annotation/freezed_annotation.dart';

part 'parent_profile.freezed.dart';
part 'parent_profile.g.dart';

/// Parent-specific domain profile aligned with `public.parent_profiles`.
@freezed
class ParentProfile with _$ParentProfile {
  /// Creates a [ParentProfile].
  const factory ParentProfile({
    required String userId,
    String? guardianRelation,
    String? emergencyContactPhone,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) = _ParentProfile;

  /// Deserializes a [ParentProfile] from JSON.
  factory ParentProfile.fromJson(Map<String, dynamic> json) =>
      _$ParentProfileFromJson(json);
}
