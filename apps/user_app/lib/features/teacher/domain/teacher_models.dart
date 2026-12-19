import 'package:flutter/foundation.dart';
import 'package:hometutorly_core/hometutorly_core.dart';
import 'package:hometutorly_models/hometutorly_models.dart';

import 'teacher_unlock_models.dart';

/// Allowed private storage buckets for teacher document uploads matching
/// `0003` CHECK constraint and `0007` bucket definitions.
enum TeacherDocumentBucket {
  /// Identity & verification documents (`teacher-documents`).
  teacherDocuments('teacher-documents', 'Verification Documents'),

  /// Academic & teaching qualification certificates (`qualification-certificates`).
  qualificationCertificates(
    'qualification-certificates',
    'Qualification Certificates',
  );

  const TeacherDocumentBucket(this.bucketId, this.displayLabel);

  /// Exact Supabase Storage bucket identifier.
  final String bucketId;

  /// Human-readable label shown in UI pickers.
  final String displayLabel;

  /// Maximum permitted upload byte size (`5 MB`, matching `0007` SQL limit).
  static const int maxFileSizeBytes = 5242880;

  /// Allowed MIME types matching `0007` SQL `allowed_mime_types`.
  static const Set<String> allowedMimeTypes = <String>{
    'application/pdf',
    'image/jpeg',
    'image/png',
  };

  /// Parses [raw] bucket identifier safely.
  static TeacherDocumentBucket parse(String? raw) {
    return switch (raw?.trim()) {
      'qualification-certificates' =>
        TeacherDocumentBucket.qualificationCertificates,
      _ => TeacherDocumentBucket.teacherDocuments,
    };
  }
}

/// Supported document type labels stored in `public.teacher_documents.document_type`.
enum TeacherDocumentTypeOption {
  /// Government identity document.
  governmentId('government_id', 'Government Photo ID'),

  /// Academic degree or diploma certificate.
  degreeCertificate('degree_certificate', 'Degree / Diploma Certificate'),

  /// Teaching certification or B.Ed credential.
  teachingCertificate(
    'teaching_certificate',
    'Teaching Credential / Certificate',
  ),

  /// Residential address proof.
  addressProof('address_proof', 'Address Proof');

  const TeacherDocumentTypeOption(this.wireValue, this.displayLabel);

  /// Database text value (`document_type`).
  final String wireValue;

  /// User-facing label.
  final String displayLabel;

  /// Suggested private storage bucket for this document category.
  TeacherDocumentBucket get recommendedBucket {
    return switch (this) {
      TeacherDocumentTypeOption.degreeCertificate ||
      TeacherDocumentTypeOption.teachingCertificate =>
        TeacherDocumentBucket.qualificationCertificates,
      TeacherDocumentTypeOption.governmentId ||
      TeacherDocumentTypeOption.addressProof =>
        TeacherDocumentBucket.teacherDocuments,
    };
  }

  /// Resolves display label for a stored wire string cleanly.
  static String labelFor(String raw) {
    return switch (raw.trim()) {
      'government_id' => 'Government Photo ID',
      'degree_certificate' => 'Degree / Diploma Certificate',
      'teaching_certificate' => 'Teaching Credential / Certificate',
      'address_proof' => 'Address Proof',
      _ => raw,
    };
  }
}

/// Combined owner-only view of `public.profiles` + `public.teacher_profiles`.
@immutable
class TeacherProfileDetails {
  /// Creates a [TeacherProfileDetails].
  const TeacherProfileDetails({
    required this.userId,
    required this.fullName,
    this.email,
    this.phone,
    this.avatarPath,
    this.headline,
    this.bio,
    this.verificationStatus = VerificationStatus.unsubmitted,
    this.verifiedAt,
    this.verifiedBy,
    this.rejectionReason,
    this.baseCity,
    this.baseLatitude,
    this.baseLongitude,
    this.serviceRadiusKm = 10,
    this.hourlyRateMin,
    this.hourlyRateMax,
    this.isAcceptingStudents = true,
    this.hasTeacherRow = false,
    this.createdAt,
    this.updatedAt,
  });

  /// Owning profile UUID (`teacher_profiles.user_id`).
  final String userId;

  /// Full display name (`profiles.full_name`).
  final String fullName;

  /// Account email if configured.
  final String? email;

  /// Account phone if configured.
  final String? phone;

  /// Optional private profile avatar path (`profiles.avatar_path`).
  final String? avatarPath;

  /// Public tutor headline (`teacher_profiles.headline`).
  final String? headline;

  /// Public tutor bio (`teacher_profiles.bio`).
  final String? bio;

  /// Admin-controlled verification state (`teacher_profiles.verification_status`).
  final VerificationStatus verificationStatus;

  /// Timestamp set by admin verifier when approved.
  final DateTime? verifiedAt;

  /// Verifier admin UUID if verified.
  final String? verifiedBy;

  /// Optional admin rejection/resubmission explanation.
  final String? rejectionReason;

  /// Base service city (`teacher_profiles.base_city`).
  final String? baseCity;

  /// Base latitude (`-90..90`).
  final double? baseLatitude;

  /// Base longitude (`-180..180`).
  final double? baseLongitude;

  /// Preferred service radius in km (`1..100`, default `10`).
  final int serviceRadiusKm;

  /// Minimum hourly rate in INR (`>= 0`).
  final double? hourlyRateMin;

  /// Maximum hourly rate in INR (`>= hourlyRateMin`).
  final double? hourlyRateMax;

  /// Whether tutor currently appears accepting students in discovery.
  final bool isAcceptingStudents;

  /// Whether a row already exists in `public.teacher_profiles`.
  final bool hasTeacherRow;

  /// Created timestamp.
  final DateTime? createdAt;

  /// Updated timestamp.
  final DateTime? updatedAt;
}

/// Editable fields allowed on `public.profiles` and `public.teacher_profiles`.
///
/// Deliberately excludes admin-guarded verification columns
/// (`verification_status`, `verified_at`, `verified_by`, `rejection_reason`).
@immutable
class TeacherProfileUpdateInput {
  /// Creates a [TeacherProfileUpdateInput].
  const TeacherProfileUpdateInput({
    required this.fullName,
    required this.serviceRadiusKm,
    required this.isAcceptingStudents,
    this.phone,
    this.headline,
    this.bio,
    this.baseCity,
    this.baseLatitude,
    this.baseLongitude,
    this.hourlyRateMin,
    this.hourlyRateMax,
  });

  /// Full name (`profiles.full_name`).
  final String fullName;

  /// Optional phone (`profiles.phone`).
  final String? phone;

  /// Tutor headline.
  final String? headline;

  /// Tutor bio.
  final String? bio;

  /// Base city.
  final String? baseCity;

  /// Optional base latitude (`-90..90`).
  final double? baseLatitude;

  /// Optional base longitude (`-180..180`).
  final double? baseLongitude;

  /// Service radius in km (`1..100`).
  final int serviceRadiusKm;

  /// Optional minimum hourly rate in INR.
  final double? hourlyRateMin;

  /// Optional maximum hourly rate in INR.
  final double? hourlyRateMax;

  /// Whether tutor is accepting students.
  final bool isAcceptingStudents;
}

/// Record mapped 1-to-1 with `public.teacher_qualifications`.
@immutable
class TeacherQualificationRecord {
  /// Creates a [TeacherQualificationRecord].
  const TeacherQualificationRecord({
    required this.id,
    required this.teacherId,
    required this.degree,
    required this.institution,
    this.graduationYear,
    this.certificatePath,
    this.createdAt,
  });

  /// Parses a PostgreSQL `teacher_qualifications` row.
  factory TeacherQualificationRecord.fromJson(Map<String, dynamic> json) {
    return TeacherQualificationRecord(
      id: (json['id'] as String?) ?? '',
      teacherId: (json['teacher_id'] as String?) ?? '',
      degree: (json['degree'] as String?) ?? '',
      institution: (json['institution'] as String?) ?? '',
      graduationYear: _asInt(json['graduation_year']),
      certificatePath: json['certificate_path'] as String?,
      createdAt: _parseDate(json['created_at']),
    );
  }

  /// Qualification UUID.
  final String id;

  /// Owning teacher UUID.
  final String teacherId;

  /// Degree / certification title.
  final String degree;

  /// Awarding university or board.
  final String institution;

  /// Optional graduation year.
  final int? graduationYear;

  /// Optional linked private storage path (`qualification-certificates`).
  final String? certificatePath;

  /// Created timestamp.
  final DateTime? createdAt;
}

/// Input payload for creating or updating `teacher_qualifications`.
@immutable
class TeacherQualificationInput {
  /// Creates a [TeacherQualificationInput].
  const TeacherQualificationInput({
    required this.degree,
    required this.institution,
    this.graduationYear,
    this.certificatePath,
  });

  /// Degree title.
  final String degree;

  /// Issuing institution.
  final String institution;

  /// Optional graduation year.
  final int? graduationYear;

  /// Optional uploaded certificate path.
  final String? certificatePath;
}

/// Record mapped 1-to-1 with `public.teacher_experience`.
@immutable
class TeacherExperienceRecord {
  /// Creates a [TeacherExperienceRecord].
  const TeacherExperienceRecord({
    required this.id,
    required this.teacherId,
    required this.organization,
    required this.roleTitle,
    required this.startDate,
    this.endDate,
    this.description,
    this.createdAt,
  });

  /// Parses a PostgreSQL `teacher_experience` row.
  factory TeacherExperienceRecord.fromJson(Map<String, dynamic> json) {
    return TeacherExperienceRecord(
      id: (json['id'] as String?) ?? '',
      teacherId: (json['teacher_id'] as String?) ?? '',
      organization: (json['organization'] as String?) ?? '',
      roleTitle: (json['role_title'] as String?) ?? '',
      startDate: _parseDate(json['start_date']) ?? DateTime.utc(2020),
      endDate: _parseDate(json['end_date']),
      description: json['description'] as String?,
      createdAt: _parseDate(json['created_at']),
    );
  }

  /// Experience UUID.
  final String id;

  /// Owning teacher UUID.
  final String teacherId;

  /// School / institute / tutoring center name.
  final String organization;

  /// Teaching role title.
  final String roleTitle;

  /// Start date (`date NOT NULL`).
  final DateTime startDate;

  /// Optional end date (`null` for ongoing, `>= startDate`).
  final DateTime? endDate;

  /// Optional summary notes.
  final String? description;

  /// Created timestamp.
  final DateTime? createdAt;
}

/// Input payload for creating or updating `teacher_experience`.
@immutable
class TeacherExperienceInput {
  /// Creates a [TeacherExperienceInput].
  const TeacherExperienceInput({
    required this.organization,
    required this.roleTitle,
    required this.startDate,
    this.endDate,
    this.description,
  });

  /// School or coaching organization.
  final String organization;

  /// Role or position title.
  final String roleTitle;

  /// Start date.
  final DateTime startDate;

  /// Optional end date.
  final DateTime? endDate;

  /// Optional summary notes.
  final String? description;
}

/// Record mapped 1-to-1 with `public.teacher_subjects`.
@immutable
class TeacherSubjectRecord {
  /// Creates a [TeacherSubjectRecord].
  const TeacherSubjectRecord({
    required this.id,
    required this.teacherId,
    required this.subjectName,
    required this.gradeLevel,
    this.board,
  });

  /// Parses a PostgreSQL `teacher_subjects` row.
  factory TeacherSubjectRecord.fromJson(Map<String, dynamic> json) {
    return TeacherSubjectRecord(
      id: (json['id'] as String?) ?? '',
      teacherId: (json['teacher_id'] as String?) ?? '',
      subjectName: (json['subject_name'] as String?) ?? '',
      gradeLevel: (json['grade_level'] as String?) ?? '',
      board: json['board'] as String?,
    );
  }

  /// Subject row UUID.
  final String id;

  /// Owning teacher UUID.
  final String teacherId;

  /// Subject name.
  final String subjectName;

  /// Grade or class bracket taught.
  final String gradeLevel;

  /// Optional curriculum board (`CBSE`, `ICSE`, etc.).
  final String? board;
}

/// Input payload for adding a row to `public.teacher_subjects`.
@immutable
class TeacherSubjectInput {
  /// Creates a [TeacherSubjectInput].
  const TeacherSubjectInput({
    required this.subjectName,
    required this.gradeLevel,
    this.board,
  });

  /// Subject name.
  final String subjectName;

  /// Class or grade level.
  final String gradeLevel;

  /// Optional board.
  final String? board;
}

/// Record mapped 1-to-1 with `public.teacher_availability`.
@immutable
class TeacherAvailabilityRecord {
  /// Creates a [TeacherAvailabilityRecord].
  const TeacherAvailabilityRecord({
    required this.id,
    required this.teacherId,
    required this.dayOfWeek,
    required this.startTime,
    required this.endTime,
  });

  /// Parses a PostgreSQL `teacher_availability` row.
  factory TeacherAvailabilityRecord.fromJson(Map<String, dynamic> json) {
    return TeacherAvailabilityRecord(
      id: (json['id'] as String?) ?? '',
      teacherId: (json['teacher_id'] as String?) ?? '',
      dayOfWeek: _asInt(json['day_of_week']) ?? 1,
      startTime: _normalizeTimeString((json['start_time'] as String?) ?? ''),
      endTime: _normalizeTimeString((json['end_time'] as String?) ?? ''),
    );
  }

  /// Availability slot UUID.
  final String id;

  /// Owning teacher UUID.
  final String teacherId;

  /// Weekday (`0..6`, Sunday–Saturday).
  final int dayOfWeek;

  /// Normalized start time (`HH:mm`).
  final String startTime;

  /// Normalized end time (`HH:mm`, strictly `> startTime`).
  final String endTime;

  /// Readable day label.
  String get dayLabel => teacherWeekdayLabel(dayOfWeek);
}

/// Input payload for creating a `public.teacher_availability` slot.
@immutable
class TeacherAvailabilityInput {
  /// Creates a [TeacherAvailabilityInput].
  const TeacherAvailabilityInput({
    required this.dayOfWeek,
    required this.startTime,
    required this.endTime,
  });

  /// Weekday (`0..6`).
  final int dayOfWeek;

  /// Start time (`HH:mm`).
  final String startTime;

  /// End time (`HH:mm`, must be after [startTime]).
  final String endTime;
}

/// Record mapped 1-to-1 with `public.teacher_documents`.
@immutable
class TeacherDocumentRecord {
  /// Creates a [TeacherDocumentRecord].
  const TeacherDocumentRecord({
    required this.id,
    required this.teacherId,
    required this.documentType,
    required this.storageBucket,
    required this.storagePath,
    required this.status,
    this.reviewedBy,
    this.reviewedAt,
    this.reviewNotes,
    this.createdAt,
  });

  /// Parses a PostgreSQL `teacher_documents` row.
  factory TeacherDocumentRecord.fromJson(Map<String, dynamic> json) {
    return TeacherDocumentRecord(
      id: (json['id'] as String?) ?? '',
      teacherId: (json['teacher_id'] as String?) ?? '',
      documentType: (json['document_type'] as String?) ?? 'government_id',
      storageBucket: TeacherDocumentBucket.parse(
        json['storage_bucket'] as String?,
      ),
      storagePath: (json['storage_path'] as String?) ?? '',
      status: parseVerificationStatus(json['status'] as String?),
      reviewedBy: json['reviewed_by'] as String?,
      reviewedAt: _parseDate(json['reviewed_at']),
      reviewNotes: json['review_notes'] as String?,
      createdAt: _parseDate(json['created_at']),
    );
  }

  /// Document row UUID.
  final String id;

  /// Owning teacher UUID.
  final String teacherId;

  /// Document category key (`government_id`, `degree_certificate`, etc.).
  final String documentType;

  /// Storage bucket (`teacher-documents` or `qualification-certificates`).
  final TeacherDocumentBucket storageBucket;

  /// Object key inside [storageBucket] (`<user_id>/<filename>`).
  final String storagePath;

  /// Verification state controlled by `teachers.verify` admins.
  final VerificationStatus status;

  /// Reviewer profile UUID, if reviewed.
  final String? reviewedBy;

  /// Review timestamp, if reviewed.
  final DateTime? reviewedAt;

  /// Admin review notes, if supplied.
  final String? reviewNotes;

  /// Upload timestamp.
  final DateTime? createdAt;

  /// Matches PostgreSQL `teacher_documents_delete_policy` and `0007` storage
  /// rules: approved documents are permanently locked against owner mutation/delete.
  bool get canOwnerDelete =>
      status == VerificationStatus.pending ||
      status == VerificationStatus.rejected ||
      status == VerificationStatus.resubmissionRequired;

  /// Basename extracted from [storagePath] for clean display.
  String get displayFileName {
    final trimmed = storagePath.trim();
    if (trimmed.isEmpty) return 'Document';
    final idx = trimmed.lastIndexOf('/');
    return idx >= 0 && idx < trimmed.length - 1
        ? trimmed.substring(idx + 1)
        : trimmed;
  }
}

/// Binary file selection payload validated before Supabase Storage upload.
@immutable
class PickedUploadFile {
  /// Creates a [PickedUploadFile].
  const PickedUploadFile({
    required this.fileName,
    required this.bytes,
    required this.mimeType,
  });

  /// Original selected filename.
  final String fileName;

  /// File byte payload.
  final Uint8List bytes;

  /// Validated MIME type (`application/pdf`, `image/jpeg`, `image/png`).
  final String mimeType;

  /// Byte length of [bytes].
  int get sizeBytes => bytes.length;
}

/// Complete hydrated Teacher profile domain snapshot across 6 tables + reviews.
@immutable
class TeacherFullProfile {
  /// Creates a [TeacherFullProfile].
  const TeacherFullProfile({
    required this.profile,
    this.qualifications = const <TeacherQualificationRecord>[],
    this.experience = const <TeacherExperienceRecord>[],
    this.subjects = const <TeacherSubjectRecord>[],
    this.availability = const <TeacherAvailabilityRecord>[],
    this.documents = const <TeacherDocumentRecord>[],
    this.publishedReviewsCount = 0,
    this.averageRating,
  });

  /// Core profile & service-area attributes.
  final TeacherProfileDetails profile;

  /// Academic & teaching qualifications.
  final List<TeacherQualificationRecord> qualifications;

  /// Prior teaching experience entries.
  final List<TeacherExperienceRecord> experience;

  /// Subjects & class levels taught.
  final List<TeacherSubjectRecord> subjects;

  /// Weekly schedule availability slots.
  final List<TeacherAvailabilityRecord> availability;

  /// Uploaded private verification & qualification documents.
  final List<TeacherDocumentRecord> documents;

  /// Count of published reviews (`reviews.is_published = true`).
  final int publishedReviewsCount;

  /// Average rating across published reviews, if any exist.
  final double? averageRating;

  /// Step 1 complete when name, headline, and bio are populated.
  bool get hasProfileBasics =>
      profile.fullName.trim().isNotEmpty &&
      (profile.headline?.trim().isNotEmpty ?? false) &&
      (profile.bio?.trim().isNotEmpty ?? false);

  /// Step 2 complete when base city is saved and radius is valid.
  bool get hasServiceArea =>
      (profile.baseCity?.trim().isNotEmpty ?? false) &&
      profile.serviceRadiusKm >= 1;

  /// Step 3 complete when at least one qualification exists.
  bool get hasQualifications => qualifications.isNotEmpty;

  /// Step 4 complete when experience is recorded (optional helper badge).
  bool get hasExperience => experience.isNotEmpty;

  /// Step 5 complete when at least one subject + grade is added.
  bool get hasSubjects => subjects.isNotEmpty;

  /// Step 6 complete when at least one weekly availability slot exists.
  bool get hasAvailability => availability.isNotEmpty;

  /// Step 7 complete when at least one verification document is uploaded.
  bool get hasDocuments => documents.isNotEmpty;

  /// Mandatory onboarding checklist count (`6` core readiness sections).
  int get completedChecklistCount {
    var count = 0;
    if (hasProfileBasics) count += 1;
    if (hasServiceArea) count += 1;
    if (hasQualifications) count += 1;
    if (hasSubjects) count += 1;
    if (hasAvailability) count += 1;
    if (hasDocuments) count += 1;
    return count;
  }

  /// Total checklist sections evaluated in readiness.
  static const int totalChecklistCount = 6;
}

/// Non-PII projection of an `open` `public.tuition_requirements` record visible
/// to authenticated active Teachers (`tuition_requirements_select_policy`).
///
/// Never exposes Parent contact name, phone, email, street address, or coordinates.
@immutable
class TuitionOpportunity {
  /// Creates a [TuitionOpportunity].
  const TuitionOpportunity({
    required this.id,
    required this.studentGrade,
    this.board,
    this.budgetMin,
    this.budgetMax,
    this.sessionsPerWeek,
    this.notes,
    this.subjects = const <String>[],
    this.preferredGender,
    this.preferredDays = const <int>[],
    this.preferredTimeSlot,
    this.mode,
    this.preferredLanguage,
    this.createdAt,
  });

  /// Requirement UUID.
  final String id;

  /// Student grade / class level.
  final String studentGrade;

  /// Optional education board.
  final String? board;

  /// Optional lower budget bound in INR.
  final double? budgetMin;

  /// Optional upper budget bound in INR.
  final double? budgetMax;

  /// Sessions per week (`1..14`).
  final int? sessionsPerWeek;

  /// Optional learning notes entered by Parent.
  final String? notes;

  /// Linked subjects (`tuition_subjects`).
  final List<String> subjects;

  /// Optional tutor gender preference (`tuition_preferences`).
  final String? preferredGender;

  /// Preferred weekday numbers (`0..6`).
  final List<int> preferredDays;

  /// Optional preferred time slot string.
  final String? preferredTimeSlot;

  /// Tuition delivery mode (`home`, `online`, `both`).
  final String? mode;

  /// Optional preferred teaching language.
  final String? preferredLanguage;

  /// Requirement posting timestamp.
  final DateTime? createdAt;
}

/// Filter parameters for browsing open tuition opportunities.
@immutable
class TeacherOpportunityFilter {
  /// Creates a [TeacherOpportunityFilter].
  const TeacherOpportunityFilter({
    this.subjectQuery,
    this.gradeQuery,
    this.mode,
    this.minBudget,
    this.limit = 20,
    this.offset = 0,
  });

  /// Free-text subject query (`teacher` client/query filter).
  final String? subjectQuery;

  /// Free-text grade/class query.
  final String? gradeQuery;

  /// Mode filter (`home`, `online`, `both`).
  final String? mode;

  /// Minimum budget threshold in INR.
  final double? minBudget;

  /// Page size.
  final int limit;

  /// Pagination offset.
  final int offset;

  /// Whether any non-default filter is currently applied.
  bool get hasActiveFilters =>
      (subjectQuery != null && subjectQuery!.trim().isNotEmpty) ||
      (gradeQuery != null && gradeQuery!.trim().isNotEmpty) ||
      (mode != null && mode!.trim().isNotEmpty) ||
      minBudget != null;

  /// Returns an updated filter copy cleanly.
  TeacherOpportunityFilter copyWith({
    String? subjectQuery,
    String? gradeQuery,
    String? mode,
    double? minBudget,
    int? limit,
    int? offset,
  }) {
    return TeacherOpportunityFilter(
      subjectQuery: subjectQuery ?? this.subjectQuery,
      gradeQuery: gradeQuery ?? this.gradeQuery,
      mode: mode ?? this.mode,
      minBudget: minBudget ?? this.minBudget,
      limit: limit ?? this.limit,
      offset: offset ?? this.offset,
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is TeacherOpportunityFilter &&
            other.subjectQuery == subjectQuery &&
            other.gradeQuery == gradeQuery &&
            other.mode == mode &&
            other.minBudget == minBudget &&
            other.limit == limit &&
            other.offset == offset;
  }

  @override
  int get hashCode =>
      Object.hash(subjectQuery, gradeQuery, mode, minBudget, limit, offset);
}

/// Immutable match status transition entry aligned with `public.match_status_history`.
@immutable
class TeacherMatchHistoryEntry {
  /// Creates a [TeacherMatchHistoryEntry].
  const TeacherMatchHistoryEntry({
    required this.id,
    required this.toStatus,
    this.fromStatus,
    this.reason,
    this.createdAt,
  });

  /// Parses a PostgreSQL `match_status_history` row.
  factory TeacherMatchHistoryEntry.fromJson(Map<String, dynamic> json) {
    return TeacherMatchHistoryEntry(
      id: (json['id'] as String?) ?? '',
      fromStatus: json['from_status'] as String?,
      toStatus: (json['to_status'] as String?) ?? '',
      reason: json['reason'] as String?,
      createdAt: _parseDate(json['created_at']),
    );
  }

  /// Entry UUID.
  final String id;

  /// Previous match status (`null` on initial creation).
  final String? fromStatus;

  /// New match status.
  final String toStatus;

  /// Optional admin/system transition reason.
  final String? reason;

  /// Transition timestamp.
  final DateTime? createdAt;
}

/// Real Supabase-backed statistics & activity slices for Teacher Home Dashboard.
@immutable
class TeacherDashboardStats {
  /// Creates a [TeacherDashboardStats].
  const TeacherDashboardStats({
    required this.fullProfile,
    required this.openOpportunitiesCount,
    required this.assignedMatchesCount,
    required this.unlockedMatchesCount,
    required this.unreadNotificationsCount,
    this.recentOpportunities = const <TuitionOpportunity>[],
    this.recentMatches = const <TeacherMatchSummary>[],
  });

  /// Hydrated teacher profile, documents, subjects, and readiness counts.
  final TeacherFullProfile fullProfile;

  /// Total open requirements visible to this active teacher.
  final int openOpportunitiesCount;

  /// Total assigned `public.matches` rows for this teacher.
  final int assignedMatchesCount;

  /// Total unlocked contacts (`public.teacher_unlocks`) for this teacher.
  final int unlockedMatchesCount;

  /// Count of unread `public.notifications`.
  final int unreadNotificationsCount;

  /// Latest open opportunities slice (non-PII).
  final List<TuitionOpportunity> recentOpportunities;

  /// Latest assigned matches slice (non-PII pre-unlock).
  final List<TeacherMatchSummary> recentMatches;
}

/// Typed exception raised by Teacher domain repositories and storage validators.
class TeacherApiException extends AppException {
  /// Creates a [TeacherApiException].
  const TeacherApiException(
    super.message, {
    required this.code,
    super.cause,
    super.stackTrace,
  });

  /// Machine-readable PostgreSQL / Storage / validation error code.
  final String code;
}

/// Parses wire `public.verification_status` string cleanly.
VerificationStatus parseVerificationStatus(String? raw) {
  return switch (raw?.trim()) {
    'pending' => VerificationStatus.pending,
    'approved' => VerificationStatus.approved,
    'rejected' => VerificationStatus.rejected,
    'resubmission_required' => VerificationStatus.resubmissionRequired,
    _ => VerificationStatus.unsubmitted,
  };
}

/// Returns human-readable display text for [VerificationStatus].
String verificationStatusLabel(VerificationStatus status) {
  return switch (status) {
    VerificationStatus.unsubmitted => 'Unsubmitted',
    VerificationStatus.pending => 'Pending Review',
    VerificationStatus.approved => 'Approved',
    VerificationStatus.rejected => 'Rejected',
    VerificationStatus.resubmissionRequired => 'Resubmission Required',
  };
}

/// Returns a readable weekday name for PostgreSQL `day_of_week` (`0..6`).
String teacherWeekdayLabel(int dayOfWeek) {
  return switch (dayOfWeek) {
    0 => 'Sunday',
    1 => 'Monday',
    2 => 'Tuesday',
    3 => 'Wednesday',
    4 => 'Thursday',
    5 => 'Friday',
    6 => 'Saturday',
    _ => 'Day $dayOfWeek',
  };
}

int? _asInt(Object? value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value);
  return null;
}

DateTime? _parseDate(Object? value) {
  if (value is! String || value.trim().isEmpty) return null;
  return DateTime.tryParse(value)?.toUtc();
}

String _normalizeTimeString(String raw) {
  final trimmed = raw.trim();
  if (trimmed.length >= 5 && trimmed[2] == ':') {
    return trimmed.substring(0, 5);
  }
  return trimmed;
}
