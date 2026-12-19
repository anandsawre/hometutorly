import 'package:flutter/foundation.dart';
import 'package:hometutorly_core/hometutorly_core.dart';
import 'package:hometutorly_models/hometutorly_models.dart';

/// Lifecycle state matching PostgreSQL `public.requirement_status`.
enum RequirementStatus {
  /// Saved locally/server-side by parent before publishing.
  draft('draft', 'Draft'),

  /// Published and eligible for matching.
  open('open', 'Open'),

  /// Paired with one or more teachers.
  matched('matched', 'Matched'),

  /// Temporarily paused by parent.
  paused('paused', 'Paused'),

  /// Permanently closed by parent.
  closed('closed', 'Closed');

  const RequirementStatus(this.wireValue, this.displayLabel);

  /// SQL enum value.
  final String wireValue;

  /// Human-readable UI label.
  final String displayLabel;

  /// Parses [raw] SQL enum value safely.
  static RequirementStatus parse(String? raw) {
    return switch (raw?.trim()) {
      'draft' => RequirementStatus.draft,
      'open' => RequirementStatus.open,
      'matched' => RequirementStatus.matched,
      'paused' => RequirementStatus.paused,
      'closed' => RequirementStatus.closed,
      _ => RequirementStatus.open,
    };
  }
}

/// Parent profile, preferences, and base account view aligned with `profiles`,
/// `parent_profiles`, and `parent_preferences`.
@immutable
class ParentProfileBundle {
  /// Creates a [ParentProfileBundle].
  const ParentProfileBundle({
    required this.userId,
    required this.fullName,
    this.email,
    this.phone,
    this.guardianRelation,
    this.emergencyContactPhone,
    this.preferredTutorGender,
    this.preferredMode,
    this.preferredLanguage,
    this.maxDistanceKm,
  });

  /// Profile UUID (`profiles.id`).
  final String userId;

  /// Parent full name (`profiles.full_name`).
  final String fullName;

  /// Account email if present.
  final String? email;

  /// Account phone if present.
  final String? phone;

  /// Relation to student (`parent_profiles.guardian_relation`).
  final String? guardianRelation;

  /// Emergency phone (`parent_profiles.emergency_contact_phone`).
  final String? emergencyContactPhone;

  /// Optional preferred tutor gender (`parent_preferences.preferred_tutor_gender`).
  final String? preferredTutorGender;

  /// Optional mode (`home`, `online`, `both`).
  final String? preferredMode;

  /// Optional preferred language.
  final String? preferredLanguage;

  /// Optional max search distance in km.
  final int? maxDistanceKm;
}

/// Saved address row aligned with `public.parent_addresses`.
@immutable
class ParentAddress {
  /// Creates a [ParentAddress].
  const ParentAddress({
    required this.id,
    required this.parentId,
    required this.label,
    required this.addressLine1,
    required this.city,
    required this.state,
    required this.postalCode,
    required this.latitude,
    required this.longitude,
    required this.isPrimary,
    this.addressLine2,
    this.createdAt,
  });

  /// Parses a PostgreSQL row into [ParentAddress].
  factory ParentAddress.fromJson(Map<String, dynamic> json) {
    return ParentAddress(
      id: (json['id'] as String?) ?? '',
      parentId: (json['parent_id'] as String?) ?? '',
      label: (json['label'] as String?) ?? 'Home',
      addressLine1: (json['address_line_1'] as String?) ?? '',
      addressLine2: json['address_line_2'] as String?,
      city: (json['city'] as String?) ?? '',
      state: (json['state'] as String?) ?? '',
      postalCode: (json['postal_code'] as String?) ?? '',
      latitude: _toDouble(json['latitude']) ?? 0,
      longitude: _toDouble(json['longitude']) ?? 0,
      isPrimary: json['is_primary'] == true,
      createdAt: json['created_at'] is String
          ? DateTime.tryParse(json['created_at'] as String)?.toUtc()
          : null,
    );
  }

  /// Address UUID.
  final String id;

  /// Owning parent UUID.
  final String parentId;

  /// Short label (e.g. Home).
  final String label;

  /// Street address line 1.
  final String addressLine1;

  /// Optional street address line 2.
  final String? addressLine2;

  /// City name.
  final String city;

  /// State or union territory name.
  final String state;

  /// Postal PIN code.
  final String postalCode;

  /// Latitude in degrees.
  final double latitude;

  /// Longitude in degrees.
  final double longitude;

  /// Whether this is marked primary.
  final bool isPrimary;

  /// Creation timestamp.
  final DateTime? createdAt;

  /// Single-line formatted summary for cards and pickers.
  String get shortSummary =>
      '$label — $addressLine1, $city, $state $postalCode';
}

/// Optional tuition preference details aligned with `public.tuition_preferences`.
@immutable
class TuitionPreferences {
  /// Creates [TuitionPreferences].
  const TuitionPreferences({
    this.preferredGender,
    this.preferredDays = const <int>[],
    this.preferredTimeSlot,
    this.mode,
    this.preferredLanguage,
  });

  /// Parses a PostgreSQL `tuition_preferences` row.
  factory TuitionPreferences.fromJson(Map<String, dynamic> json) {
    final daysRaw = json['preferred_days'];
    final days = <int>[];
    if (daysRaw is List<Object?>) {
      for (final item in daysRaw) {
        final parsed =
            item is int ? item : int.tryParse(item?.toString() ?? '');
        if (parsed != null) days.add(parsed);
      }
    }
    return TuitionPreferences(
      preferredGender: json['preferred_gender'] as String?,
      preferredDays: days,
      preferredTimeSlot: json['preferred_time_slot'] as String?,
      mode: json['mode'] as String?,
      preferredLanguage: json['preferred_language'] as String?,
    );
  }

  /// Optional preferred tutor gender (`male`, `female`, `any`).
  final String? preferredGender;

  /// Preferred weekday numbers (`0`..`6` Sun–Sat).
  final List<int> preferredDays;

  /// Free-form preferred time slot (e.g. `4:00 PM - 6:00 PM`).
  final String? preferredTimeSlot;

  /// Tuition mode (`home`, `online`, `both`).
  final String? mode;

  /// Preferred teaching language.
  final String? preferredLanguage;
}

/// Full tuition requirement projected with subjects, preferences, and address label.
@immutable
class TuitionRequirement {
  /// Creates a [TuitionRequirement].
  const TuitionRequirement({
    required this.id,
    required this.parentId,
    required this.addressId,
    required this.studentGrade,
    required this.status,
    this.board,
    this.budgetMin,
    this.budgetMax,
    this.sessionsPerWeek,
    this.notes,
    this.subjects = const <String>[],
    this.preferences,
    this.addressSummary,
    this.createdAt,
    this.updatedAt,
  });

  /// Requirement UUID.
  final String id;

  /// Owning parent UUID.
  final String parentId;

  /// Linked `parent_addresses.id`.
  final String addressId;

  /// Student class or grade.
  final String studentGrade;

  /// Current lifecycle status.
  final RequirementStatus status;

  /// Optional board (CBSE, ICSE, State, IB, etc.).
  final String? board;

  /// Optional monthly/hourly budget lower bound in INR.
  final double? budgetMin;

  /// Optional budget upper bound in INR.
  final double? budgetMax;

  /// Sessions per week (`1..14`).
  final int? sessionsPerWeek;

  /// Optional parent notes.
  final String? notes;

  /// Linked subject names (`tuition_subjects`).
  final List<String> subjects;

  /// Optional preferences (`tuition_preferences`).
  final TuitionPreferences? preferences;

  /// Optional address display summary.
  final String? addressSummary;

  /// Created timestamp.
  final DateTime? createdAt;

  /// Updated timestamp.
  final DateTime? updatedAt;
}

/// Input payload for creating or updating a tuition requirement cleanly.
@immutable
class TuitionRequirementInput {
  /// Creates a [TuitionRequirementInput].
  const TuitionRequirementInput({
    required this.addressId,
    required this.studentGrade,
    required this.subjects,
    required this.status,
    this.board,
    this.budgetMin,
    this.budgetMax,
    this.sessionsPerWeek,
    this.notes,
    this.preferences,
  });

  /// Linked parent address UUID.
  final String addressId;

  /// Class/grade string.
  final String studentGrade;

  /// Non-empty list of subject names.
  final List<String> subjects;

  /// Target initial/updated status (`draft` or `open`).
  final RequirementStatus status;

  /// Optional education board.
  final String? board;

  /// Optional budget minimum.
  final double? budgetMin;

  /// Optional budget maximum.
  final double? budgetMax;

  /// Optional sessions per week (`1..14`).
  final int? sessionsPerWeek;

  /// Optional parent notes.
  final String? notes;

  /// Optional preferences.
  final TuitionPreferences? preferences;
}

/// Filter parameters sent to `public.list_approved_teachers`.
@immutable
class TeacherSearchFilter {
  /// Creates a [TeacherSearchFilter].
  const TeacherSearchFilter({
    this.subject,
    this.gradeLevel,
    this.city,
    this.limit = 20,
    this.offset = 0,
  });

  /// Subject filter (`p_subject`).
  final String? subject;

  /// Grade/class filter (`p_grade_level`).
  final String? gradeLevel;

  /// City filter (`p_city`).
  final String? city;

  /// Page size (`1..50`).
  final int limit;

  /// Offset (`>= 0`).
  final int offset;

  /// Whether any search filter is currently applied.
  bool get hasActiveFilters =>
      (subject != null && subject!.trim().isNotEmpty) ||
      (gradeLevel != null && gradeLevel!.trim().isNotEmpty) ||
      (city != null && city!.trim().isNotEmpty);

  /// Returns a copy overriding given parameters.
  TeacherSearchFilter copyWith({
    String? subject,
    String? gradeLevel,
    String? city,
    int? limit,
    int? offset,
  }) {
    return TeacherSearchFilter(
      subject: subject ?? this.subject,
      gradeLevel: gradeLevel ?? this.gradeLevel,
      city: city ?? this.city,
      limit: limit ?? this.limit,
      offset: offset ?? this.offset,
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is TeacherSearchFilter &&
            other.subject == subject &&
            other.gradeLevel == gradeLevel &&
            other.city == city &&
            other.limit == limit &&
            other.offset == offset;
  }

  @override
  int get hashCode => Object.hash(subject, gradeLevel, city, limit, offset);
}

/// Qualification record visible on approved teacher profiles (`teacher_qualifications`,
/// deliberately excluding private storage paths).
@immutable
class TeacherQualificationItem {
  /// Creates a [TeacherQualificationItem].
  const TeacherQualificationItem({
    required this.id,
    required this.degree,
    required this.institution,
    this.graduationYear,
  });

  /// Parses a PostgreSQL row.
  factory TeacherQualificationItem.fromJson(Map<String, dynamic> json) {
    return TeacherQualificationItem(
      id: (json['id'] as String?) ?? '',
      degree: (json['degree'] as String?) ?? '',
      institution: (json['institution'] as String?) ?? '',
      graduationYear: json['graduation_year'] as int?,
    );
  }

  /// Qualification UUID.
  final String id;

  /// Academic degree or certification.
  final String degree;

  /// Issuing institution.
  final String institution;

  /// Optional graduation year.
  final int? graduationYear;
}

/// Experience record visible on approved teacher profiles (`teacher_experience`).
@immutable
class TeacherExperienceItem {
  /// Creates a [TeacherExperienceItem].
  const TeacherExperienceItem({
    required this.id,
    required this.organization,
    required this.roleTitle,
    required this.startDate,
    this.endDate,
    this.description,
  });

  /// Parses a PostgreSQL row.
  factory TeacherExperienceItem.fromJson(Map<String, dynamic> json) {
    return TeacherExperienceItem(
      id: (json['id'] as String?) ?? '',
      organization: (json['organization'] as String?) ?? '',
      roleTitle: (json['role_title'] as String?) ?? '',
      startDate: DateTime.tryParse((json['start_date'] as String?) ?? '') ??
          DateTime(2000),
      endDate: json['end_date'] is String
          ? DateTime.tryParse(json['end_date'] as String)
          : null,
      description: json['description'] as String?,
    );
  }

  /// Experience UUID.
  final String id;

  /// School / coaching / tutoring organization.
  final String organization;

  /// Role or subject taught.
  final String roleTitle;

  /// Start date.
  final DateTime startDate;

  /// Optional end date (`null` indicates ongoing).
  final DateTime? endDate;

  /// Optional summary description.
  final String? description;
}

/// Weekly availability window visible on approved teacher profiles (`teacher_availability`).
@immutable
class TeacherAvailabilitySlot {
  /// Creates a [TeacherAvailabilitySlot].
  const TeacherAvailabilitySlot({
    required this.id,
    required this.dayOfWeek,
    required this.startTime,
    required this.endTime,
  });

  /// Parses a PostgreSQL row.
  factory TeacherAvailabilitySlot.fromJson(Map<String, dynamic> json) {
    return TeacherAvailabilitySlot(
      id: (json['id'] as String?) ?? '',
      dayOfWeek: json['day_of_week'] as int? ?? 0,
      startTime: (json['start_time'] as String?) ?? '',
      endTime: (json['end_time'] as String?) ?? '',
    );
  }

  /// Slot UUID.
  final String id;

  /// Day of week (`0..6`, Sunday–Saturday).
  final int dayOfWeek;

  /// Start time (`HH:mm:ss` or `HH:mm`).
  final String startTime;

  /// End time (`HH:mm:ss` or `HH:mm`).
  final String endTime;

  /// Human-readable day label.
  String get dayLabel => weekdayLabel(dayOfWeek);
}

/// Published review record aligned with `public.reviews` (`is_published = true`).
@immutable
class PublishedTeacherReview {
  /// Creates a [PublishedTeacherReview].
  const PublishedTeacherReview({
    required this.id,
    required this.rating,
    this.comment,
    this.createdAt,
  });

  /// Parses a PostgreSQL row.
  factory PublishedTeacherReview.fromJson(Map<String, dynamic> json) {
    return PublishedTeacherReview(
      id: (json['id'] as String?) ?? '',
      rating: json['rating'] as int? ?? 5,
      comment: json['comment'] as String?,
      createdAt: json['created_at'] is String
          ? DateTime.tryParse(json['created_at'] as String)?.toUtc()
          : null,
    );
  }

  /// Review UUID.
  final String id;

  /// Integer star rating (`1..5`).
  final int rating;

  /// Optional published feedback text.
  final String? comment;

  /// Review submission timestamp.
  final DateTime? createdAt;
}

/// Full public/parent-safe profile view for one approved teacher without PII.
@immutable
class TeacherPublicDetail {
  /// Creates a [TeacherPublicDetail].
  const TeacherPublicDetail({
    required this.listing,
    this.qualifications = const <TeacherQualificationItem>[],
    this.experience = const <TeacherExperienceItem>[],
    this.availability = const <TeacherAvailabilitySlot>[],
    this.publishedReviews = const <PublishedTeacherReview>[],
  });

  /// Approved listing metadata from `list_approved_teachers`.
  final ApprovedTeacherListing listing;

  /// Public qualification records (never contains private certificate paths).
  final List<TeacherQualificationItem> qualifications;

  /// Public teaching experience records.
  final List<TeacherExperienceItem> experience;

  /// Weekly availability slots.
  final List<TeacherAvailabilitySlot> availability;

  /// Published pre-moderated reviews (`is_published = true`).
  final List<PublishedTeacherReview> publishedReviews;

  /// Average rating computed strictly from [publishedReviews], or `null` when empty.
  double? get averageRating {
    if (publishedReviews.isEmpty) return null;
    final sum = publishedReviews.fold<int>(0, (acc, r) => acc + r.rating);
    return sum / publishedReviews.length;
  }
}

/// Match status history row aligned with `public.match_status_history`.
@immutable
class MatchHistoryEntry {
  /// Creates a [MatchHistoryEntry].
  const MatchHistoryEntry({
    required this.id,
    required this.toStatus,
    this.fromStatus,
    this.reason,
    this.createdAt,
  });

  /// Parses a PostgreSQL row.
  factory MatchHistoryEntry.fromJson(Map<String, dynamic> json) {
    return MatchHistoryEntry(
      id: (json['id'] as String?) ?? '',
      fromStatus: json['from_status'] as String?,
      toStatus: (json['to_status'] as String?) ?? '',
      reason: json['reason'] as String?,
      createdAt: json['created_at'] is String
          ? DateTime.tryParse(json['created_at'] as String)?.toUtc()
          : null,
    );
  }

  /// Entry UUID.
  final String id;

  /// Previous match status (`null` on initial insert).
  final String? fromStatus;

  /// Target match status.
  final String toStatus;

  /// Optional admin/system transition reason.
  final String? reason;

  /// Timestamp of transition.
  final DateTime? createdAt;
}

/// Parent's read-only view of an assigned match (`public.matches`).
@immutable
class ParentMatchSummary {
  /// Creates a [ParentMatchSummary].
  const ParentMatchSummary({
    required this.matchId,
    required this.requirementId,
    required this.teacherId,
    required this.status,
    this.requirementGrade,
    this.requirementSubjects = const <String>[],
    this.teacherSummary,
    this.matchScore,
    this.history = const <MatchHistoryEntry>[],
    this.createdAt,
    this.updatedAt,
  });

  /// Match UUID.
  final String matchId;

  /// Linked tuition requirement UUID.
  final String requirementId;

  /// Linked teacher UUID.
  final String teacherId;

  /// Match lifecycle status (`proposed`, `parent_interested`, etc.).
  final String status;

  /// Student grade for the linked requirement.
  final String? requirementGrade;

  /// Subjects for the linked requirement.
  final List<String> requirementSubjects;

  /// Public approved teacher summary (if available via `list_approved_teachers`);
  /// never includes Teacher contact phone/email.
  final ApprovedTeacherListing? teacherSummary;

  /// Optional match ranking score.
  final double? matchScore;

  /// Immutable transition timeline (`match_status_history`).
  final List<MatchHistoryEntry> history;

  /// Creation timestamp.
  final DateTime? createdAt;

  /// Last update timestamp.
  final DateTime? updatedAt;
}

/// Notification record aligned with `public.notifications`.
@immutable
class UserNotificationItem {
  /// Creates a [UserNotificationItem].
  const UserNotificationItem({
    required this.id,
    required this.type,
    required this.title,
    required this.body,
    this.readAt,
    this.createdAt,
  });

  /// Parses a PostgreSQL row.
  factory UserNotificationItem.fromJson(Map<String, dynamic> json) {
    return UserNotificationItem(
      id: (json['id'] as String?) ?? '',
      type: (json['type'] as String?) ?? '',
      title: (json['title'] as String?) ?? '',
      body: (json['body'] as String?) ?? '',
      readAt: json['read_at'] is String
          ? DateTime.tryParse(json['read_at'] as String)?.toUtc()
          : null,
      createdAt: json['created_at'] is String
          ? DateTime.tryParse(json['created_at'] as String)?.toUtc()
          : null,
    );
  }

  /// Notification UUID.
  final String id;

  /// Notification category key.
  final String type;

  /// Display title.
  final String title;

  /// Display body message.
  final String body;

  /// Read timestamp (`null` when unread).
  final DateTime? readAt;

  /// Creation timestamp.
  final DateTime? createdAt;

  /// Whether this notification is still unread.
  bool get isUnread => readAt == null;
}

/// Aggregated summary backing the Parent Home Dashboard.
@immutable
class ParentDashboardSummary {
  /// Creates a [ParentDashboardSummary].
  const ParentDashboardSummary({
    required this.requirementsCount,
    required this.openRequirementsCount,
    required this.matchesCount,
    required this.unreadNotificationsCount,
    required this.approvedTeachersCount,
    required this.addressCount,
    this.recentNotifications = const <UserNotificationItem>[],
    this.recentRequirements = const <TuitionRequirement>[],
  });

  /// Total tuition requirements owned by the parent.
  final int requirementsCount;

  /// Count of currently open requirements.
  final int openRequirementsCount;

  /// Total assigned matches.
  final int matchesCount;

  /// Count of unread notifications.
  final int unreadNotificationsCount;

  /// Number of approved teachers visible via `list_approved_teachers`.
  final int approvedTeachersCount;

  /// Number of saved addresses (`parent_addresses`).
  final int addressCount;

  /// Latest notifications slice.
  final List<UserNotificationItem> recentNotifications;

  /// Latest requirements slice.
  final List<TuitionRequirement> recentRequirements;
}

/// Typed exception raised by Parent domain repositories.
class ParentApiException extends AppException {
  /// Creates a [ParentApiException].
  const ParentApiException(
    super.message, {
    required this.code,
    super.cause,
    super.stackTrace,
  });

  /// Machine-readable SQL/API error code.
  final String code;
}

/// Returns a short readable weekday name for `0..6` (Sunday–Saturday).
String weekdayLabel(int dayOfWeek) {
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

double? _toDouble(Object? value) {
  if (value is num) return value.toDouble();
  if (value is String) return double.tryParse(value);
  return null;
}
