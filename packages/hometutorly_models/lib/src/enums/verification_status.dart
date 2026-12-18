import 'package:json_annotation/json_annotation.dart';

/// Verification states matching PostgreSQL `public.verification_status`.
@JsonEnum(fieldRename: FieldRename.snake)
enum VerificationStatus {
  /// Teacher has not yet submitted documents for review.
  unsubmitted,

  /// Submitted and awaiting administrator review.
  pending,

  /// Verified and approved by an authorized admin.
  approved,

  /// Rejected during verification review.
  rejected,

  /// Resubmission requested by an authorized admin.
  resubmissionRequired,
}
