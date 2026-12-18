import 'package:freezed_annotation/freezed_annotation.dart';

import '../enums/verification_status.dart';

part 'teacher_profile.freezed.dart';
part 'teacher_profile.g.dart';

/// Teacher profile aligned with `public.teacher_profiles` (owner/admin view).
@freezed
class TeacherProfile with _$TeacherProfile {
  /// Creates a [TeacherProfile].
  const factory TeacherProfile({
    required String userId,
    String? headline,
    String? bio,
    @Default(VerificationStatus.unsubmitted)
    VerificationStatus verificationStatus,
    DateTime? verifiedAt,
    String? verifiedBy,
    String? rejectionReason,
    String? baseCity,
    double? baseLatitude,
    double? baseLongitude,
    @Default(10) int serviceRadiusKm,
    double? hourlyRateMin,
    double? hourlyRateMax,
    @Default(true) bool isAcceptingStudents,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) = _TeacherProfile;

  /// Deserializes a [TeacherProfile] from JSON.
  factory TeacherProfile.fromJson(Map<String, dynamic> json) =>
      _$TeacherProfileFromJson(json);
}
