import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hometutorly_api/hometutorly_api.dart';
import 'package:hometutorly_auth/hometutorly_auth.dart';
import 'package:hometutorly_core/hometutorly_core.dart';

import '../domain/teacher_models.dart';
import '../domain/teacher_unlock_models.dart';
import 'teacher_unlock_repository.dart';

/// Contract for all Teacher onboarding, profile CRUD, Storage document
/// verification, open opportunity browsing, and dashboard statistics.
abstract interface class TeacherRepository {
  /// Loads real Supabase-backed metrics, verification state, and recent slices.
  Future<TeacherDashboardStats> loadDashboardStats();

  /// Loads complete hydrated Teacher profile across `profiles`,
  /// `teacher_profiles`, `teacher_qualifications`, `teacher_experience`,
  /// `teacher_subjects`, `teacher_availability`, `teacher_documents`, and
  /// published `reviews`.
  Future<TeacherFullProfile> loadFullProfile();

  /// Inserts or updates `profiles` and `teacher_profiles`, never mutating
  /// server-guarded verification columns (`trg_teacher_profiles_guard`).
  Future<TeacherProfileDetails> upsertTeacherProfile(
    TeacherProfileUpdateInput input,
  );

  /// Updates `teacher_profiles.is_accepting_students`.
  Future<void> setAcceptingStudents(bool isAcceptingStudents);

  /// Adds an education qualification row to `public.teacher_qualifications`.
  Future<TeacherQualificationRecord> addQualification(
    TeacherQualificationInput input,
  );

  /// Updates an existing qualification row owned by the signed-in Teacher.
  Future<TeacherQualificationRecord> updateQualification(
    String id,
    TeacherQualificationInput input,
  );

  /// Deletes a qualification row owned by the signed-in Teacher.
  Future<void> deleteQualification(String id);

  /// Adds an experience entry to `public.teacher_experience`.
  Future<TeacherExperienceRecord> addExperience(TeacherExperienceInput input);

  /// Updates an experience entry owned by the signed-in Teacher.
  Future<TeacherExperienceRecord> updateExperience(
    String id,
    TeacherExperienceInput input,
  );

  /// Deletes an experience entry owned by the signed-in Teacher.
  Future<void> deleteExperience(String id);

  /// Adds a subject/grade/board combination to `public.teacher_subjects`.
  Future<TeacherSubjectRecord> addSubject(TeacherSubjectInput input);

  /// Deletes a subject entry owned by the signed-in Teacher.
  Future<void> deleteSubject(String id);

  /// Adds a weekly schedule window to `public.teacher_availability`.
  Future<TeacherAvailabilityRecord> addAvailabilitySlot(
    TeacherAvailabilityInput input,
  );

  /// Deletes a weekly schedule slot owned by the signed-in Teacher.
  Future<void> deleteAvailabilitySlot(String id);

  /// Uploads a PDF/JPEG/PNG verification file to a private Storage bucket
  /// (`teacher-documents` or `qualification-certificates`) using strict
  /// `<user_id>/<timestamp>_<filename>` isolation and persists metadata into
  /// `public.teacher_documents`.
  Future<TeacherDocumentRecord> uploadVerificationDocument({
    required String documentType,
    required TeacherDocumentBucket bucket,
    required PickedUploadFile file,
  });

  /// Creates a short-lived signed URL (`60s`) for an owner-isolated private
  /// document object.
  Future<String> createSignedDocumentUrl({
    required TeacherDocumentBucket bucket,
    required String storagePath,
  });

  /// Deletes an unapproved (`pending`, `rejected`, or `resubmission_required`)
  /// document record and its Storage object. Approved documents fail closed.
  Future<void> deleteVerificationDocument(TeacherDocumentRecord doc);

  /// Queries `open` tuition requirements without exposing Parent PII.
  Future<List<TuitionOpportunity>> listOpenOpportunities(
    TeacherOpportunityFilter filter,
  );

  /// Loads a single non-PII `open` tuition requirement detail.
  Future<TuitionOpportunity> loadOpportunityDetail(String requirementId);

  /// Loads immutable `public.match_status_history` for an assigned match.
  Future<List<TeacherMatchHistoryEntry>> loadMatchHistory(String matchId);
}

/// Fail-closed repository active before Supabase initializes.
class UninitializedTeacherRepository implements TeacherRepository {
  /// Creates an [UninitializedTeacherRepository].
  const UninitializedTeacherRepository();

  Never _fail() => throw const ConfigurationException(
        'Teacher repository is unavailable before Supabase initializes.',
      );

  @override
  Future<TeacherDashboardStats> loadDashboardStats() async => _fail();

  @override
  Future<TeacherFullProfile> loadFullProfile() async => _fail();

  @override
  Future<TeacherProfileDetails> upsertTeacherProfile(
    TeacherProfileUpdateInput input,
  ) async =>
      _fail();

  @override
  Future<void> setAcceptingStudents(bool isAcceptingStudents) async => _fail();

  @override
  Future<TeacherQualificationRecord> addQualification(
    TeacherQualificationInput input,
  ) async =>
      _fail();

  @override
  Future<TeacherQualificationRecord> updateQualification(
    String id,
    TeacherQualificationInput input,
  ) async =>
      _fail();

  @override
  Future<void> deleteQualification(String id) async => _fail();

  @override
  Future<TeacherExperienceRecord> addExperience(
    TeacherExperienceInput input,
  ) async =>
      _fail();

  @override
  Future<TeacherExperienceRecord> updateExperience(
    String id,
    TeacherExperienceInput input,
  ) async =>
      _fail();

  @override
  Future<void> deleteExperience(String id) async => _fail();

  @override
  Future<TeacherSubjectRecord> addSubject(TeacherSubjectInput input) async =>
      _fail();

  @override
  Future<void> deleteSubject(String id) async => _fail();

  @override
  Future<TeacherAvailabilityRecord> addAvailabilitySlot(
    TeacherAvailabilityInput input,
  ) async =>
      _fail();

  @override
  Future<void> deleteAvailabilitySlot(String id) async => _fail();

  @override
  Future<TeacherDocumentRecord> uploadVerificationDocument({
    required String documentType,
    required TeacherDocumentBucket bucket,
    required PickedUploadFile file,
  }) async =>
      _fail();

  @override
  Future<String> createSignedDocumentUrl({
    required TeacherDocumentBucket bucket,
    required String storagePath,
  }) async =>
      _fail();

  @override
  Future<void> deleteVerificationDocument(TeacherDocumentRecord doc) async =>
      _fail();

  @override
  Future<List<TuitionOpportunity>> listOpenOpportunities(
    TeacherOpportunityFilter filter,
  ) async =>
      _fail();

  @override
  Future<TuitionOpportunity> loadOpportunityDetail(
    String requirementId,
  ) async =>
      _fail();

  @override
  Future<List<TeacherMatchHistoryEntry>> loadMatchHistory(
    String matchId,
  ) async =>
      _fail();
}

/// Supabase-backed implementation of [TeacherRepository].
class SupabaseTeacherRepository implements TeacherRepository {
  /// Creates a [SupabaseTeacherRepository].
  SupabaseTeacherRepository(this._client);

  final SupabaseClient _client;

  String _requireUserId() {
    final userId = _client.auth.currentUser?.id;
    if (userId == null || userId.trim().isEmpty) {
      throw const TeacherApiException(
        'Authenticated teacher session is required.',
        code: 'UNAUTHORIZED',
      );
    }
    return userId;
  }

  Future<void> _ensureTeacherProfileExists(String userId) async {
    final existing = await _client
        .from('teacher_profiles')
        .select('user_id')
        .eq('user_id', userId)
        .maybeSingle();
    if (existing == null) {
      await _client.from('teacher_profiles').insert({'user_id': userId});
    }
  }

  /// Validates [file] size, MIME type, and sanitizes filename to block `..`
  /// path traversal strictly matching `0007_storage_buckets_and_policies.sql`.
  @visibleForTesting
  static String buildSafeStoragePath({
    required String userId,
    required PickedUploadFile file,
    required int timestampMs,
  }) {
    if (file.bytes.isEmpty || file.sizeBytes <= 0) {
      throw const TeacherApiException(
        'Document file cannot be empty.',
        code: 'EMPTY_FILE',
      );
    }
    if (file.sizeBytes > TeacherDocumentBucket.maxFileSizeBytes) {
      throw const TeacherApiException(
        'File exceeds the 5 MB bucket upload limit.',
        code: 'FILE_TOO_LARGE',
      );
    }
    final normalizedMime = file.mimeType.trim().toLowerCase();
    if (!TeacherDocumentBucket.allowedMimeTypes.contains(normalizedMime)) {
      throw const TeacherApiException(
        'Unsupported MIME type. Only PDF, JPEG, and PNG documents are allowed.',
        code: 'INVALID_MIME_TYPE',
      );
    }
    final rawName = file.fileName.trim();
    if (rawName.isEmpty || rawName.contains('..')) {
      throw const TeacherApiException(
        'Invalid filename: path traversal characters are not permitted.',
        code: 'INVALID_FILENAME',
      );
    }
    final sanitized = rawName
        .replaceAll(RegExp(r'[/\\]'), '_')
        .replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
    if (sanitized.isEmpty || sanitized.contains('..')) {
      throw const TeacherApiException(
        'Invalid filename for Storage upload.',
        code: 'INVALID_FILENAME',
      );
    }
    return '$userId/${timestampMs}_$sanitized';
  }

  @override
  Future<TeacherDashboardStats> loadDashboardStats() async {
    final userId = _requireUserId();
    try {
      final results = await Future.wait<Object?>([
        loadFullProfile(),
        listOpenOpportunities(const TeacherOpportunityFilter(limit: 50)),
        SupabaseTeacherUnlockRepository(_client).loadTeacherUnlockOverview(),
        _client
            .from('notifications')
            .select('id, read_at')
            .eq('user_id', userId)
            .isFilter('read_at', null),
      ]);

      final fullProfile = results[0]! as TeacherFullProfile;
      final opportunities = results[1]! as List<TuitionOpportunity>;
      final unlockOverview = results[2]! as TeacherUnlockOverview;
      final unreadRows = _asMapList(results[3]);
      final unlockedCount =
          unlockOverview.matches.where((m) => m.isUnlocked).length;

      return TeacherDashboardStats(
        fullProfile: fullProfile,
        openOpportunitiesCount: opportunities.length,
        assignedMatchesCount: unlockOverview.matches.length,
        unlockedMatchesCount: unlockedCount,
        unreadNotificationsCount: unreadRows.length,
        recentOpportunities: opportunities.take(3).toList(),
        recentMatches: unlockOverview.matches.take(3).toList(),
      );
    } on TeacherApiException {
      rethrow;
    } on PostgrestException catch (error, stackTrace) {
      throw TeacherApiException(
        error.message,
        code: error.code ?? 'POSTGRES_ERROR',
        cause: error,
        stackTrace: stackTrace,
      );
    }
  }

  @override
  Future<TeacherFullProfile> loadFullProfile() async {
    final userId = _requireUserId();
    try {
      final results = await Future.wait<Object?>([
        _client
            .from('profiles')
            .select('id, full_name, email, phone, avatar_path')
            .eq('id', userId)
            .single(),
        _client
            .from('teacher_profiles')
            .select(
              'user_id, headline, bio, verification_status, verified_at, verified_by, rejection_reason, base_city, base_latitude, base_longitude, service_radius_km, hourly_rate_min, hourly_rate_max, is_accepting_students, created_at, updated_at',
            )
            .eq('user_id', userId)
            .maybeSingle(),
        _client
            .from('teacher_qualifications')
            .select(
              'id, teacher_id, degree, institution, graduation_year, certificate_path, created_at',
            )
            .eq('teacher_id', userId)
            .order('graduation_year', ascending: false),
        _client
            .from('teacher_experience')
            .select(
              'id, teacher_id, organization, role_title, start_date, end_date, description, created_at',
            )
            .eq('teacher_id', userId)
            .order('start_date', ascending: false),
        _client
            .from('teacher_subjects')
            .select('id, teacher_id, subject_name, grade_level, board')
            .eq('teacher_id', userId)
            .order('subject_name', ascending: true),
        _client
            .from('teacher_availability')
            .select('id, teacher_id, day_of_week, start_time, end_time')
            .eq('teacher_id', userId)
            .order('day_of_week', ascending: true)
            .order('start_time', ascending: true),
        _client
            .from('teacher_documents')
            .select(
              'id, teacher_id, document_type, storage_bucket, storage_path, status, reviewed_by, reviewed_at, review_notes, created_at',
            )
            .eq('teacher_id', userId)
            .order('created_at', ascending: false),
        _client
            .from('reviews')
            .select('rating')
            .eq('reviewee_id', userId)
            .eq('is_published', true),
      ]);

      final profileRow = _asMap(results[0]) ?? <String, dynamic>{};
      final teacherRow = _asMap(results[1]);

      final details = TeacherProfileDetails(
        userId: userId,
        fullName: (profileRow['full_name'] as String?) ?? '',
        email: profileRow['email'] as String?,
        phone: profileRow['phone'] as String?,
        avatarPath: profileRow['avatar_path'] as String?,
        headline: teacherRow?['headline'] as String?,
        bio: teacherRow?['bio'] as String?,
        verificationStatus: parseVerificationStatus(
          teacherRow?['verification_status'] as String?,
        ),
        verifiedAt: _parseDate(teacherRow?['verified_at']),
        verifiedBy: teacherRow?['verified_by'] as String?,
        rejectionReason: teacherRow?['rejection_reason'] as String?,
        baseCity: teacherRow?['base_city'] as String?,
        baseLatitude: _toDouble(teacherRow?['base_latitude']),
        baseLongitude: _toDouble(teacherRow?['base_longitude']),
        serviceRadiusKm: _asInt(teacherRow?['service_radius_km']) ?? 10,
        hourlyRateMin: _toDouble(teacherRow?['hourly_rate_min']),
        hourlyRateMax: _toDouble(teacherRow?['hourly_rate_max']),
        isAcceptingStudents: teacherRow?['is_accepting_students'] != false,
        hasTeacherRow: teacherRow != null,
        createdAt: _parseDate(teacherRow?['created_at']),
        updatedAt: _parseDate(teacherRow?['updated_at']),
      );

      final qualifications = _asMapList(results[2])
          .map(TeacherQualificationRecord.fromJson)
          .toList();
      final experience =
          _asMapList(results[3]).map(TeacherExperienceRecord.fromJson).toList();
      final subjects =
          _asMapList(results[4]).map(TeacherSubjectRecord.fromJson).toList();
      final availability = _asMapList(results[5])
          .map(TeacherAvailabilityRecord.fromJson)
          .toList();
      final documents =
          _asMapList(results[6]).map(TeacherDocumentRecord.fromJson).toList();

      final reviewRows = _asMapList(results[7]);
      double? avgRating;
      if (reviewRows.isNotEmpty) {
        var sum = 0;
        for (final row in reviewRows) {
          sum += _asInt(row['rating']) ?? 5;
        }
        avgRating = sum / reviewRows.length;
      }

      return TeacherFullProfile(
        profile: details,
        qualifications: qualifications,
        experience: experience,
        subjects: subjects,
        availability: availability,
        documents: documents,
        publishedReviewsCount: reviewRows.length,
        averageRating: avgRating,
      );
    } on PostgrestException catch (error, stackTrace) {
      throw TeacherApiException(
        error.message,
        code: error.code ?? 'POSTGRES_ERROR',
        cause: error,
        stackTrace: stackTrace,
      );
    }
  }

  @override
  Future<TeacherProfileDetails> upsertTeacherProfile(
    TeacherProfileUpdateInput input,
  ) async {
    final userId = _requireUserId();
    if (input.fullName.trim().isEmpty) {
      throw const TeacherApiException(
        'Full name is required.',
        code: 'INVALID_INPUT',
      );
    }
    if (input.serviceRadiusKm < 1 || input.serviceRadiusKm > 100) {
      throw const TeacherApiException(
        'Service radius must be between 1 and 100 km.',
        code: 'CHECK_VIOLATION',
      );
    }
    if (input.hourlyRateMin != null && input.hourlyRateMin! < 0) {
      throw const TeacherApiException(
        'Minimum hourly rate cannot be negative.',
        code: 'CHECK_VIOLATION',
      );
    }
    if (input.hourlyRateMin != null &&
        input.hourlyRateMax != null &&
        input.hourlyRateMax! < input.hourlyRateMin!) {
      throw const TeacherApiException(
        'Maximum hourly rate must be greater than or equal to minimum rate.',
        code: 'CHECK_VIOLATION',
      );
    }

    try {
      await _client.from('profiles').update({
        'full_name': input.fullName.trim(),
        'phone': input.phone != null && input.phone!.trim().isNotEmpty
            ? input.phone!.trim()
            : null,
      }).eq('id', userId);

      final existing = await _client
          .from('teacher_profiles')
          .select('user_id')
          .eq('user_id', userId)
          .maybeSingle();

      final payload = <String, dynamic>{
        'headline': input.headline != null && input.headline!.trim().isNotEmpty
            ? input.headline!.trim()
            : null,
        'bio': input.bio != null && input.bio!.trim().isNotEmpty
            ? input.bio!.trim()
            : null,
        'base_city': input.baseCity != null && input.baseCity!.trim().isNotEmpty
            ? input.baseCity!.trim()
            : null,
        'base_latitude': input.baseLatitude,
        'base_longitude': input.baseLongitude,
        'service_radius_km': input.serviceRadiusKm,
        'hourly_rate_min': input.hourlyRateMin,
        'hourly_rate_max': input.hourlyRateMax,
        'is_accepting_students': input.isAcceptingStudents,
      };

      if (existing == null) {
        await _client.from('teacher_profiles').insert({
          'user_id': userId,
          ...payload,
        });
      } else {
        await _client
            .from('teacher_profiles')
            .update(payload)
            .eq('user_id', userId);
      }

      final full = await loadFullProfile();
      return full.profile;
    } on PostgrestException catch (error, stackTrace) {
      throw TeacherApiException(
        error.message,
        code: error.code ?? 'POSTGRES_ERROR',
        cause: error,
        stackTrace: stackTrace,
      );
    }
  }

  @override
  Future<void> setAcceptingStudents(bool isAcceptingStudents) async {
    final userId = _requireUserId();
    try {
      await _ensureTeacherProfileExists(userId);
      await _client.from('teacher_profiles').update(
        <String, dynamic>{'is_accepting_students': isAcceptingStudents},
      ).eq('user_id', userId);
    } on PostgrestException catch (error, stackTrace) {
      throw TeacherApiException(
        error.message,
        code: error.code ?? 'POSTGRES_ERROR',
        cause: error,
        stackTrace: stackTrace,
      );
    }
  }

  @override
  Future<TeacherQualificationRecord> addQualification(
    TeacherQualificationInput input,
  ) async {
    final userId = _requireUserId();
    try {
      await _ensureTeacherProfileExists(userId);
      final inserted = await _client
          .from('teacher_qualifications')
          .insert({
            'teacher_id': userId,
            'degree': input.degree.trim(),
            'institution': input.institution.trim(),
            'graduation_year': input.graduationYear,
            'certificate_path': input.certificatePath?.trim().isNotEmpty == true
                ? input.certificatePath!.trim()
                : null,
          })
          .select(
            'id, teacher_id, degree, institution, graduation_year, certificate_path, created_at',
          )
          .single();
      return TeacherQualificationRecord.fromJson(inserted);
    } on PostgrestException catch (error, stackTrace) {
      throw TeacherApiException(
        error.message,
        code: error.code ?? 'POSTGRES_ERROR',
        cause: error,
        stackTrace: stackTrace,
      );
    }
  }

  @override
  Future<TeacherQualificationRecord> updateQualification(
    String id,
    TeacherQualificationInput input,
  ) async {
    final userId = _requireUserId();
    try {
      final updated = await _client
          .from('teacher_qualifications')
          .update({
            'degree': input.degree.trim(),
            'institution': input.institution.trim(),
            'graduation_year': input.graduationYear,
            'certificate_path': input.certificatePath?.trim().isNotEmpty == true
                ? input.certificatePath!.trim()
                : null,
          })
          .eq('id', id)
          .eq('teacher_id', userId)
          .select(
            'id, teacher_id, degree, institution, graduation_year, certificate_path, created_at',
          )
          .single();
      return TeacherQualificationRecord.fromJson(updated);
    } on PostgrestException catch (error, stackTrace) {
      throw TeacherApiException(
        error.message,
        code: error.code ?? 'POSTGRES_ERROR',
        cause: error,
        stackTrace: stackTrace,
      );
    }
  }

  @override
  Future<void> deleteQualification(String id) async {
    final userId = _requireUserId();
    try {
      await _client
          .from('teacher_qualifications')
          .delete()
          .eq('id', id)
          .eq('teacher_id', userId);
    } on PostgrestException catch (error, stackTrace) {
      throw TeacherApiException(
        error.message,
        code: error.code ?? 'POSTGRES_ERROR',
        cause: error,
        stackTrace: stackTrace,
      );
    }
  }

  @override
  Future<TeacherExperienceRecord> addExperience(
    TeacherExperienceInput input,
  ) async {
    final userId = _requireUserId();
    if (input.endDate != null && input.endDate!.isBefore(input.startDate)) {
      throw const TeacherApiException(
        'End date cannot be earlier than start date.',
        code: 'CHECK_VIOLATION',
      );
    }
    try {
      await _ensureTeacherProfileExists(userId);
      final inserted = await _client
          .from('teacher_experience')
          .insert({
            'teacher_id': userId,
            'organization': input.organization.trim(),
            'role_title': input.roleTitle.trim(),
            'start_date': _formatSqlDate(input.startDate),
            'end_date':
                input.endDate != null ? _formatSqlDate(input.endDate!) : null,
            'description': input.description?.trim().isNotEmpty == true
                ? input.description!.trim()
                : null,
          })
          .select(
            'id, teacher_id, organization, role_title, start_date, end_date, description, created_at',
          )
          .single();
      return TeacherExperienceRecord.fromJson(inserted);
    } on PostgrestException catch (error, stackTrace) {
      throw TeacherApiException(
        error.message,
        code: error.code ?? 'POSTGRES_ERROR',
        cause: error,
        stackTrace: stackTrace,
      );
    }
  }

  @override
  Future<TeacherExperienceRecord> updateExperience(
    String id,
    TeacherExperienceInput input,
  ) async {
    final userId = _requireUserId();
    if (input.endDate != null && input.endDate!.isBefore(input.startDate)) {
      throw const TeacherApiException(
        'End date cannot be earlier than start date.',
        code: 'CHECK_VIOLATION',
      );
    }
    try {
      final updated = await _client
          .from('teacher_experience')
          .update({
            'organization': input.organization.trim(),
            'role_title': input.roleTitle.trim(),
            'start_date': _formatSqlDate(input.startDate),
            'end_date':
                input.endDate != null ? _formatSqlDate(input.endDate!) : null,
            'description': input.description?.trim().isNotEmpty == true
                ? input.description!.trim()
                : null,
          })
          .eq('id', id)
          .eq('teacher_id', userId)
          .select(
            'id, teacher_id, organization, role_title, start_date, end_date, description, created_at',
          )
          .single();
      return TeacherExperienceRecord.fromJson(updated);
    } on PostgrestException catch (error, stackTrace) {
      throw TeacherApiException(
        error.message,
        code: error.code ?? 'POSTGRES_ERROR',
        cause: error,
        stackTrace: stackTrace,
      );
    }
  }

  @override
  Future<void> deleteExperience(String id) async {
    final userId = _requireUserId();
    try {
      await _client
          .from('teacher_experience')
          .delete()
          .eq('id', id)
          .eq('teacher_id', userId);
    } on PostgrestException catch (error, stackTrace) {
      throw TeacherApiException(
        error.message,
        code: error.code ?? 'POSTGRES_ERROR',
        cause: error,
        stackTrace: stackTrace,
      );
    }
  }

  @override
  Future<TeacherSubjectRecord> addSubject(TeacherSubjectInput input) async {
    final userId = _requireUserId();
    try {
      await _ensureTeacherProfileExists(userId);
      final inserted = await _client
          .from('teacher_subjects')
          .insert({
            'teacher_id': userId,
            'subject_name': input.subjectName.trim(),
            'grade_level': input.gradeLevel.trim(),
            'board': input.board?.trim().isNotEmpty == true
                ? input.board!.trim()
                : null,
          })
          .select('id, teacher_id, subject_name, grade_level, board')
          .single();
      return TeacherSubjectRecord.fromJson(inserted);
    } on PostgrestException catch (error, stackTrace) {
      if (error.code == '23505') {
        throw TeacherApiException(
          'This subject, class level, and board combination already exists.',
          code: '23505',
          cause: error,
          stackTrace: stackTrace,
        );
      }
      throw TeacherApiException(
        error.message,
        code: error.code ?? 'POSTGRES_ERROR',
        cause: error,
        stackTrace: stackTrace,
      );
    }
  }

  @override
  Future<void> deleteSubject(String id) async {
    final userId = _requireUserId();
    try {
      await _client
          .from('teacher_subjects')
          .delete()
          .eq('id', id)
          .eq('teacher_id', userId);
    } on PostgrestException catch (error, stackTrace) {
      throw TeacherApiException(
        error.message,
        code: error.code ?? 'POSTGRES_ERROR',
        cause: error,
        stackTrace: stackTrace,
      );
    }
  }

  @override
  Future<TeacherAvailabilityRecord> addAvailabilitySlot(
    TeacherAvailabilityInput input,
  ) async {
    final userId = _requireUserId();
    if (input.dayOfWeek < 0 || input.dayOfWeek > 6) {
      throw const TeacherApiException(
        'Day of week must be between Sunday (0) and Saturday (6).',
        code: 'CHECK_VIOLATION',
      );
    }
    if (input.endTime.compareTo(input.startTime) <= 0) {
      throw const TeacherApiException(
        'End time must be strictly after start time.',
        code: 'CHECK_VIOLATION',
      );
    }
    try {
      await _ensureTeacherProfileExists(userId);
      final inserted = await _client
          .from('teacher_availability')
          .insert({
            'teacher_id': userId,
            'day_of_week': input.dayOfWeek,
            'start_time': input.startTime,
            'end_time': input.endTime,
          })
          .select('id, teacher_id, day_of_week, start_time, end_time')
          .single();
      return TeacherAvailabilityRecord.fromJson(inserted);
    } on PostgrestException catch (error, stackTrace) {
      throw TeacherApiException(
        error.message,
        code: error.code ?? 'POSTGRES_ERROR',
        cause: error,
        stackTrace: stackTrace,
      );
    }
  }

  @override
  Future<void> deleteAvailabilitySlot(String id) async {
    final userId = _requireUserId();
    try {
      await _client
          .from('teacher_availability')
          .delete()
          .eq('id', id)
          .eq('teacher_id', userId);
    } on PostgrestException catch (error, stackTrace) {
      throw TeacherApiException(
        error.message,
        code: error.code ?? 'POSTGRES_ERROR',
        cause: error,
        stackTrace: stackTrace,
      );
    }
  }

  @override
  Future<TeacherDocumentRecord> uploadVerificationDocument({
    required String documentType,
    required TeacherDocumentBucket bucket,
    required PickedUploadFile file,
  }) async {
    final userId = _requireUserId();
    final storagePath = buildSafeStoragePath(
      userId: userId,
      file: file,
      timestampMs: DateTime.now().toUtc().millisecondsSinceEpoch,
    );

    var uploadedToStorage = false;
    try {
      await _ensureTeacherProfileExists(userId);
      await _client.storage.from(bucket.bucketId).uploadBinary(
            storagePath,
            file.bytes,
            fileOptions: FileOptions(contentType: file.mimeType),
          );
      uploadedToStorage = true;

      final inserted = await _client
          .from('teacher_documents')
          .insert({
            'teacher_id': userId,
            'document_type': documentType.trim(),
            'storage_bucket': bucket.bucketId,
            'storage_path': storagePath,
          })
          .select(
            'id, teacher_id, document_type, storage_bucket, storage_path, status, reviewed_by, reviewed_at, review_notes, created_at',
          )
          .single();

      return TeacherDocumentRecord.fromJson(inserted);
    } on StorageException catch (error, stackTrace) {
      throw TeacherApiException(
        error.message,
        code: error.statusCode ?? 'STORAGE_ERROR',
        cause: error,
        stackTrace: stackTrace,
      );
    } on PostgrestException catch (error, stackTrace) {
      if (uploadedToStorage) {
        try {
          await _client.storage.from(bucket.bucketId).remove([storagePath]);
        } on Object {
          // Best-effort cleanup if metadata insert was rejected.
        }
      }
      throw TeacherApiException(
        error.message,
        code: error.code ?? 'POSTGRES_ERROR',
        cause: error,
        stackTrace: stackTrace,
      );
    }
  }

  @override
  Future<String> createSignedDocumentUrl({
    required TeacherDocumentBucket bucket,
    required String storagePath,
  }) async {
    final userId = _requireUserId();
    if (!storagePath.startsWith('$userId/') || storagePath.contains('..')) {
      throw const TeacherApiException(
        'Cannot access document outside your isolated storage folder.',
        code: '42501',
      );
    }
    try {
      return await _client.storage
          .from(bucket.bucketId)
          .createSignedUrl(storagePath, 60);
    } on StorageException catch (error, stackTrace) {
      throw TeacherApiException(
        error.message,
        code: error.statusCode ?? 'STORAGE_ERROR',
        cause: error,
        stackTrace: stackTrace,
      );
    }
  }

  @override
  Future<void> deleteVerificationDocument(TeacherDocumentRecord doc) async {
    final userId = _requireUserId();
    if (!doc.canOwnerDelete) {
      throw const TeacherApiException(
        'Approved documents are locked by verification security policy and cannot be removed or modified.',
        code: '42501',
      );
    }
    try {
      await _client
          .from('teacher_documents')
          .delete()
          .eq('id', doc.id)
          .eq('teacher_id', userId);

      await _client.storage
          .from(doc.storageBucket.bucketId)
          .remove([doc.storagePath]);
    } on PostgrestException catch (error, stackTrace) {
      throw TeacherApiException(
        error.message,
        code: error.code ?? 'POSTGRES_ERROR',
        cause: error,
        stackTrace: stackTrace,
      );
    } on StorageException catch (error, stackTrace) {
      throw TeacherApiException(
        error.message,
        code: error.statusCode ?? 'STORAGE_ERROR',
        cause: error,
        stackTrace: stackTrace,
      );
    }
  }

  @override
  Future<List<TuitionOpportunity>> listOpenOpportunities(
    TeacherOpportunityFilter filter,
  ) async {
    _requireUserId();
    try {
      // Strictly non-PII columns: never queries parent_profiles, profiles,
      // or parent_addresses (protected by RLS until verified contact unlock).
      final rows = await _client
          .from('tuition_requirements')
          .select(
            'id, student_grade, board, budget_min, budget_max, sessions_per_week, status, notes, created_at, tuition_subjects(subject_name), tuition_preferences(preferred_gender, preferred_days, preferred_time_slot, mode, preferred_language)',
          )
          .eq('status', 'open')
          .order('created_at', ascending: false);

      final parsed = _asMapList(rows).map(_parseOpportunity).toList();
      final subjectQuery = filter.subjectQuery?.trim().toLowerCase() ?? '';
      final gradeQuery = filter.gradeQuery?.trim().toLowerCase() ?? '';
      final modeFilter = filter.mode?.trim().toLowerCase() ?? '';

      final filtered = parsed.where((item) {
        final matchSubject = subjectQuery.isEmpty ||
            item.subjects.any(
              (s) => s.toLowerCase().contains(subjectQuery),
            );
        final matchGrade = gradeQuery.isEmpty ||
            item.studentGrade.toLowerCase().contains(gradeQuery);
        final matchMode = modeFilter.isEmpty ||
            (item.mode?.toLowerCase() == modeFilter) ||
            (modeFilter != 'both' && item.mode?.toLowerCase() == 'both');
        final effectiveBudget = item.budgetMax ?? item.budgetMin;
        final matchBudget = filter.minBudget == null ||
            (effectiveBudget != null && effectiveBudget >= filter.minBudget!);
        return matchSubject && matchGrade && matchMode && matchBudget;
      }).toList();

      if (filter.offset >= filtered.length) {
        return const <TuitionOpportunity>[];
      }
      return filtered.skip(filter.offset).take(filter.limit).toList();
    } on PostgrestException catch (error, stackTrace) {
      throw TeacherApiException(
        error.message,
        code: error.code ?? 'POSTGRES_ERROR',
        cause: error,
        stackTrace: stackTrace,
      );
    }
  }

  @override
  Future<TuitionOpportunity> loadOpportunityDetail(String requirementId) async {
    _requireUserId();
    try {
      final row = await _client
          .from('tuition_requirements')
          .select(
            'id, student_grade, board, budget_min, budget_max, sessions_per_week, status, notes, created_at, tuition_subjects(subject_name), tuition_preferences(preferred_gender, preferred_days, preferred_time_slot, mode, preferred_language)',
          )
          .eq('id', requirementId)
          .eq('status', 'open')
          .single();

      return _parseOpportunity(row);
    } on PostgrestException catch (error, stackTrace) {
      throw TeacherApiException(
        error.message,
        code: error.code ?? 'POSTGRES_ERROR',
        cause: error,
        stackTrace: stackTrace,
      );
    }
  }

  @override
  Future<List<TeacherMatchHistoryEntry>> loadMatchHistory(
    String matchId,
  ) async {
    _requireUserId();
    try {
      final rows = await _client
          .from('match_status_history')
          .select('id, from_status, to_status, reason, created_at')
          .eq('match_id', matchId)
          .order('created_at', ascending: true);

      return _asMapList(rows).map(TeacherMatchHistoryEntry.fromJson).toList();
    } on PostgrestException catch (error, stackTrace) {
      throw TeacherApiException(
        error.message,
        code: error.code ?? 'POSTGRES_ERROR',
        cause: error,
        stackTrace: stackTrace,
      );
    }
  }

  TuitionOpportunity _parseOpportunity(Map<String, dynamic> row) {
    final subjectsRaw = _asMapList(row['tuition_subjects']);
    final subjects = <String>[];
    for (final s in subjectsRaw) {
      final name = (s['subject_name'] as String?)?.trim();
      if (name != null && name.isNotEmpty) {
        subjects.add(name);
      }
    }

    final prefRaw = row['tuition_preferences'];
    Map<String, dynamic>? pref;
    if (prefRaw is List<Object?> && prefRaw.isNotEmpty) {
      pref = _asMap(prefRaw.first);
    } else {
      pref = _asMap(prefRaw);
    }

    final daysRaw = pref?['preferred_days'];
    final days = <int>[];
    if (daysRaw is List<Object?>) {
      for (final d in daysRaw) {
        final parsed = _asInt(d);
        if (parsed != null) days.add(parsed);
      }
    }

    return TuitionOpportunity(
      id: (row['id'] as String?) ?? '',
      studentGrade: (row['student_grade'] as String?) ?? '',
      board: row['board'] as String?,
      budgetMin: _toDouble(row['budget_min']),
      budgetMax: _toDouble(row['budget_max']),
      sessionsPerWeek: _asInt(row['sessions_per_week']),
      notes: row['notes'] as String?,
      subjects: subjects,
      preferredGender: pref?['preferred_gender'] as String?,
      preferredDays: days,
      preferredTimeSlot: pref?['preferred_time_slot'] as String?,
      mode: pref?['mode'] as String?,
      preferredLanguage: pref?['preferred_language'] as String?,
      createdAt: _parseDate(row['created_at']),
    );
  }
}

/// Provides [TeacherRepository] wired to the initialized Supabase client or
/// failing closed cleanly before bootstrap.
final teacherRepositoryProvider = Provider<TeacherRepository>((ref) {
  if (!SupabaseInitializer.isInitialized) {
    return const UninitializedTeacherRepository();
  }
  return SupabaseTeacherRepository(ref.watch(supabaseClientProvider));
});

Map<String, dynamic>? _asMap(Object? value) {
  if (value is Map<String, dynamic>) return value;
  if (value is Map<Object?, Object?>) {
    return value.map((key, val) => MapEntry(key?.toString() ?? '', val));
  }
  if (value is String && value.trim().startsWith('{')) {
    try {
      final decoded = jsonDecode(value);
      if (decoded is Map<String, dynamic>) return decoded;
    } on FormatException {
      return null;
    }
  }
  return null;
}

List<Map<String, dynamic>> _asMapList(Object? value) {
  if (value is! List<Object?>) return const <Map<String, dynamic>>[];
  final list = <Map<String, dynamic>>[];
  for (final item in value) {
    final map = _asMap(item);
    if (map != null) list.add(map);
  }
  return list;
}

double? _toDouble(Object? value) {
  if (value is num) return value.toDouble();
  if (value is String) return double.tryParse(value);
  return null;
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

String _formatSqlDate(DateTime dt) {
  final utc = dt.toUtc();
  final month = utc.month.toString().padLeft(2, '0');
  final day = utc.day.toString().padLeft(2, '0');
  return '${utc.year}-$month-$day';
}
