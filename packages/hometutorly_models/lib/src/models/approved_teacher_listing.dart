import 'package:freezed_annotation/freezed_annotation.dart';

part 'approved_teacher_listing.freezed.dart';
part 'approved_teacher_listing.g.dart';

/// Subject entry projected inside [ApprovedTeacherListing].
@freezed
class TeacherSubjectSummary with _$TeacherSubjectSummary {
  /// Creates a [TeacherSubjectSummary].
  const factory TeacherSubjectSummary({
    required String subjectName,
    required String gradeLevel,
    String? board,
  }) = _TeacherSubjectSummary;

  /// Deserializes a [TeacherSubjectSummary] from JSON.
  factory TeacherSubjectSummary.fromJson(Map<String, dynamic> json) =>
      _$TeacherSubjectSummaryFromJson(json);
}

/// Public/Parent-safe teacher discovery projection returned by
/// `public.list_approved_teachers(...)`.
///
/// Explicitly excludes PII (`email`, `phone`, `rejection_reason`, `verified_by`).
@freezed
class ApprovedTeacherListing with _$ApprovedTeacherListing {
  /// Creates an [ApprovedTeacherListing].
  const factory ApprovedTeacherListing({
    required String teacherId,
    required String fullName,
    String? avatarPath,
    String? headline,
    String? bio,
    String? baseCity,
    @Default(10) int serviceRadiusKm,
    double? hourlyRateMin,
    double? hourlyRateMax,
    @Default(true) bool isAcceptingStudents,
    @Default(<TeacherSubjectSummary>[]) List<TeacherSubjectSummary> subjects,
  }) = _ApprovedTeacherListing;

  /// Deserializes an [ApprovedTeacherListing] from JSON.
  factory ApprovedTeacherListing.fromJson(Map<String, dynamic> json) =>
      _$ApprovedTeacherListingFromJson(json);
}
