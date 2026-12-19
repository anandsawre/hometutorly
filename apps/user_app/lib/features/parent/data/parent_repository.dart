import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hometutorly_api/hometutorly_api.dart';
import 'package:hometutorly_auth/hometutorly_auth.dart';
import 'package:hometutorly_core/hometutorly_core.dart';
import 'package:hometutorly_models/hometutorly_models.dart';

import '../domain/parent_models.dart';

/// Contract for all Parent-domain data operations backed by RLS and RPCs.
abstract interface class ParentRepository {
  /// Loads aggregated dashboard metrics, recent notifications, and requirements.
  Future<ParentDashboardSummary> loadDashboardSummary();

  /// Loads all notifications belonging to the signed-in Parent.
  Future<List<UserNotificationItem>> loadNotifications();

  /// Marks a single notification read (`read_at = now()`) under
  /// `trg_notifications_guard` column rules.
  Future<void> markNotificationRead(String notificationId);

  /// Deletes a notification owned by the signed-in Parent.
  Future<void> deleteNotification(String notificationId);

  /// Loads combined `profiles`, `parent_profiles`, and `parent_preferences`.
  Future<ParentProfileBundle> loadProfileBundle();

  /// Updates `profiles`, `parent_profiles`, and `parent_preferences`.
  Future<ParentProfileBundle> updateProfileBundle({
    required String fullName,
    String? phone,
    String? guardianRelation,
    String? emergencyContactPhone,
    String? preferredTutorGender,
    String? preferredMode,
    String? preferredLanguage,
    int? maxDistanceKm,
  });

  /// Lists all saved addresses for the signed-in Parent.
  Future<List<ParentAddress>> loadAddresses();

  /// Marks [addressId] primary and clears primary on sibling rows.
  Future<void> setPrimaryAddress(String addressId);

  /// Deletes an unlinked address row owned by the signed-in Parent.
  Future<void> deleteAddress(String addressId);

  /// Lists all tuition requirements owned by the signed-in Parent.
  Future<List<TuitionRequirement>> loadRequirements();

  /// Loads a single tuition requirement owned by the signed-in Parent.
  Future<TuitionRequirement> loadRequirementDetail(String requirementId);

  /// Creates a new tuition requirement, subjects, and optional preferences.
  Future<TuitionRequirement> createRequirement(TuitionRequirementInput input);

  /// Updates an existing tuition requirement, syncing subjects & preferences.
  Future<TuitionRequirement> updateRequirement(
    String requirementId,
    TuitionRequirementInput input,
  );

  /// Updates `tuition_requirements.status` (e.g. `open`, `paused`, `closed`).
  Future<TuitionRequirement> updateRequirementStatus(
    String requirementId,
    RequirementStatus status,
  );

  /// Deletes a requirement strictly while in `draft` status (`RLS` enforced).
  Future<void> deleteDraftRequirement(String requirementId);

  /// Queries approved, active, accepting-students teachers via
  /// `public.list_approved_teachers(...)` RPC (zero PII).
  Future<List<ApprovedTeacherListing>> listApprovedTeachers(
    TeacherSearchFilter filter,
  );

  /// Loads qualifications, experience, availability, and published reviews
  /// for a teacher identified by [teacherId] / [listing].
  Future<TeacherPublicDetail> loadTeacherPublicDetail(
    String teacherId, {
    ApprovedTeacherListing? knownListing,
  });

  /// Lists matches belonging to the signed-in Parent (`matches_select_policy`).
  Future<List<ParentMatchSummary>> loadParentMatches();

  /// Loads one Parent match along with its immutable `match_status_history`.
  Future<ParentMatchSummary> loadParentMatchDetail(String matchId);
}

/// Fail-closed repository returned before Supabase initializes.
class UninitializedParentRepository implements ParentRepository {
  /// Creates an [UninitializedParentRepository].
  const UninitializedParentRepository();

  Never _fail() => throw const ConfigurationException(
        'Parent repository is unavailable before Supabase initializes.',
      );

  @override
  Future<ParentDashboardSummary> loadDashboardSummary() => _fail();

  @override
  Future<List<UserNotificationItem>> loadNotifications() => _fail();

  @override
  Future<void> markNotificationRead(String notificationId) => _fail();

  @override
  Future<void> deleteNotification(String notificationId) => _fail();

  @override
  Future<ParentProfileBundle> loadProfileBundle() => _fail();

  @override
  Future<ParentProfileBundle> updateProfileBundle({
    required String fullName,
    String? phone,
    String? guardianRelation,
    String? emergencyContactPhone,
    String? preferredTutorGender,
    String? preferredMode,
    String? preferredLanguage,
    int? maxDistanceKm,
  }) =>
      _fail();

  @override
  Future<List<ParentAddress>> loadAddresses() => _fail();

  @override
  Future<void> setPrimaryAddress(String addressId) => _fail();

  @override
  Future<void> deleteAddress(String addressId) => _fail();

  @override
  Future<List<TuitionRequirement>> loadRequirements() => _fail();

  @override
  Future<TuitionRequirement> loadRequirementDetail(String requirementId) =>
      _fail();

  @override
  Future<TuitionRequirement> createRequirement(TuitionRequirementInput input) =>
      _fail();

  @override
  Future<TuitionRequirement> updateRequirement(
    String requirementId,
    TuitionRequirementInput input,
  ) =>
      _fail();

  @override
  Future<TuitionRequirement> updateRequirementStatus(
    String requirementId,
    RequirementStatus status,
  ) =>
      _fail();

  @override
  Future<void> deleteDraftRequirement(String requirementId) => _fail();

  @override
  Future<List<ApprovedTeacherListing>> listApprovedTeachers(
    TeacherSearchFilter filter,
  ) =>
      _fail();

  @override
  Future<TeacherPublicDetail> loadTeacherPublicDetail(
    String teacherId, {
    ApprovedTeacherListing? knownListing,
  }) =>
      _fail();

  @override
  Future<List<ParentMatchSummary>> loadParentMatches() => _fail();

  @override
  Future<ParentMatchSummary> loadParentMatchDetail(String matchId) => _fail();
}

/// Supabase-backed implementation of [ParentRepository].
class SupabaseParentRepository implements ParentRepository {
  /// Creates a [SupabaseParentRepository].
  const SupabaseParentRepository(this._client);

  final SupabaseClient _client;

  String _requireUserId() {
    final userId = _client.auth.currentUser?.id;
    if (userId == null || userId.trim().isEmpty) {
      throw const ParentApiException(
        'Authenticated parent session is required.',
        code: 'UNAUTHORIZED',
      );
    }
    return userId;
  }

  static Map<String, dynamic>? _asMap(Object? value) {
    if (value is Map<String, dynamic>) return value;
    if (value is Map<Object?, Object?>) {
      return value.map((k, v) => MapEntry(k?.toString() ?? '', v));
    }
    return null;
  }

  static List<Map<String, dynamic>> _asMapList(Object? value) {
    if (value is! List<Object?>) return const <Map<String, dynamic>>[];
    return value.map(_asMap).whereType<Map<String, dynamic>>().toList();
  }

  static double? _asDouble(Object? value) {
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value);
    return null;
  }

  static int? _asInt(Object? value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    if (value is String) return int.tryParse(value);
    return null;
  }

  static List<String> _dedupeSubjects(List<String> raw) {
    final seen = <String>{};
    final result = <String>[];
    for (final item in raw) {
      final trimmed = item.trim();
      if (trimmed.isEmpty) continue;
      final normalized = trimmed.toLowerCase();
      if (seen.add(normalized)) {
        result.add(trimmed);
      }
    }
    return result;
  }

  TuitionRequirement _mapRequirement(
    Map<String, dynamic> row, {
    Map<String, ParentAddress>? addressMap,
  }) {
    final subjectsRaw = row['tuition_subjects'];
    final subjects = <String>[];
    for (final sub in _asMapList(subjectsRaw)) {
      final name = sub['subject_name'] as String?;
      if (name != null && name.trim().isNotEmpty) {
        subjects.add(name.trim());
      }
    }

    TuitionPreferences? prefs;
    final prefRaw = row['tuition_preferences'];
    final prefMap = prefRaw is List<Object?> && prefRaw.isNotEmpty
        ? _asMap(prefRaw.first)
        : _asMap(prefRaw);
    if (prefMap != null) {
      prefs = TuitionPreferences.fromJson(prefMap);
    }

    final addressId = (row['address_id'] as String?) ?? '';
    final linkedAddress = addressMap?[addressId];

    return TuitionRequirement(
      id: (row['id'] as String?) ?? '',
      parentId: (row['parent_id'] as String?) ?? '',
      addressId: addressId,
      studentGrade: (row['student_grade'] as String?) ?? '',
      status: RequirementStatus.parse(row['status'] as String?),
      board: row['board'] as String?,
      budgetMin: _asDouble(row['budget_min']),
      budgetMax: _asDouble(row['budget_max']),
      sessionsPerWeek: _asInt(row['sessions_per_week']),
      notes: row['notes'] as String?,
      subjects: subjects,
      preferences: prefs,
      addressSummary: linkedAddress?.shortSummary,
      createdAt: row['created_at'] is String
          ? DateTime.tryParse(row['created_at'] as String)?.toUtc()
          : null,
      updatedAt: row['updated_at'] is String
          ? DateTime.tryParse(row['updated_at'] as String)?.toUtc()
          : null,
    );
  }

  @override
  Future<ParentDashboardSummary> loadDashboardSummary() async {
    try {
      final results = await Future.wait<Object?>([
        loadRequirements(),
        loadNotifications(),
        loadAddresses(),
        loadParentMatches(),
        listApprovedTeachers(const TeacherSearchFilter(limit: 50)),
      ]);

      final requirements = results[0]! as List<TuitionRequirement>;
      final notifications = results[1]! as List<UserNotificationItem>;
      final addresses = results[2]! as List<ParentAddress>;
      final matches = results[3]! as List<ParentMatchSummary>;
      final teachers = results[4]! as List<ApprovedTeacherListing>;

      final openCount =
          requirements.where((r) => r.status == RequirementStatus.open).length;
      final unreadCount = notifications.where((n) => n.isUnread).length;

      return ParentDashboardSummary(
        requirementsCount: requirements.length,
        openRequirementsCount: openCount,
        matchesCount: matches.length,
        unreadNotificationsCount: unreadCount,
        approvedTeachersCount: teachers.length,
        addressCount: addresses.length,
        recentNotifications: notifications.take(5).toList(),
        recentRequirements: requirements.take(3).toList(),
      );
    } on ParentApiException {
      rethrow;
    } on PostgrestException catch (error, stackTrace) {
      throw ParentApiException(
        error.message,
        code: error.code ?? 'POSTGRES_ERROR',
        cause: error,
        stackTrace: stackTrace,
      );
    }
  }

  @override
  Future<List<UserNotificationItem>> loadNotifications() async {
    final userId = _requireUserId();
    try {
      final raw = await _client
          .from('notifications')
          .select('id, type, title, body, read_at, created_at')
          .eq('user_id', userId)
          .order('created_at', ascending: false);

      return _asMapList(raw).map(UserNotificationItem.fromJson).toList();
    } on PostgrestException catch (error, stackTrace) {
      throw ParentApiException(
        error.message,
        code: error.code ?? 'POSTGRES_ERROR',
        cause: error,
        stackTrace: stackTrace,
      );
    }
  }

  @override
  Future<void> markNotificationRead(String notificationId) async {
    final userId = _requireUserId();
    try {
      await _client
          .from('notifications')
          .update({'read_at': DateTime.now().toUtc().toIso8601String()})
          .eq('id', notificationId)
          .eq('user_id', userId);
    } on PostgrestException catch (error, stackTrace) {
      throw ParentApiException(
        error.message,
        code: error.code ?? 'POSTGRES_ERROR',
        cause: error,
        stackTrace: stackTrace,
      );
    }
  }

  @override
  Future<void> deleteNotification(String notificationId) async {
    final userId = _requireUserId();
    try {
      await _client
          .from('notifications')
          .delete()
          .eq('id', notificationId)
          .eq('user_id', userId);
    } on PostgrestException catch (error, stackTrace) {
      throw ParentApiException(
        error.message,
        code: error.code ?? 'POSTGRES_ERROR',
        cause: error,
        stackTrace: stackTrace,
      );
    }
  }

  @override
  Future<ParentProfileBundle> loadProfileBundle() async {
    final userId = _requireUserId();
    try {
      final profileRow = await _client
          .from('profiles')
          .select('id, full_name, email, phone')
          .eq('id', userId)
          .single();

      final parentRow = await _client
          .from('parent_profiles')
          .select('user_id, guardian_relation, emergency_contact_phone')
          .eq('user_id', userId)
          .maybeSingle();

      final prefRow = await _client
          .from('parent_preferences')
          .select(
            'parent_id, preferred_tutor_gender, preferred_mode, preferred_language, max_distance_km',
          )
          .eq('parent_id', userId)
          .maybeSingle();

      return ParentProfileBundle(
        userId: userId,
        fullName: (profileRow['full_name'] as String?) ?? '',
        email: profileRow['email'] as String?,
        phone: profileRow['phone'] as String?,
        guardianRelation: parentRow?['guardian_relation'] as String?,
        emergencyContactPhone: parentRow?['emergency_contact_phone'] as String?,
        preferredTutorGender: prefRow?['preferred_tutor_gender'] as String?,
        preferredMode: prefRow?['preferred_mode'] as String?,
        preferredLanguage: prefRow?['preferred_language'] as String?,
        maxDistanceKm: _asInt(prefRow?['max_distance_km']),
      );
    } on PostgrestException catch (error, stackTrace) {
      throw ParentApiException(
        error.message,
        code: error.code ?? 'POSTGRES_ERROR',
        cause: error,
        stackTrace: stackTrace,
      );
    }
  }

  @override
  Future<ParentProfileBundle> updateProfileBundle({
    required String fullName,
    String? phone,
    String? guardianRelation,
    String? emergencyContactPhone,
    String? preferredTutorGender,
    String? preferredMode,
    String? preferredLanguage,
    int? maxDistanceKm,
  }) async {
    final userId = _requireUserId();
    try {
      await _client.from('profiles').update({
        'full_name': fullName.trim(),
        if (phone != null) 'phone': phone.trim().isEmpty ? null : phone.trim(),
      }).eq('id', userId);

      await _client.from('parent_profiles').upsert(
        {
          'user_id': userId,
          'guardian_relation':
              guardianRelation != null && guardianRelation.trim().isNotEmpty
                  ? guardianRelation.trim()
                  : null,
          'emergency_contact_phone': emergencyContactPhone != null &&
                  emergencyContactPhone.trim().isNotEmpty
              ? emergencyContactPhone.trim()
              : null,
        },
        onConflict: 'user_id',
      );

      await _client.from('parent_preferences').upsert(
        {
          'parent_id': userId,
          'preferred_tutor_gender': preferredTutorGender != null &&
                  preferredTutorGender.trim().isNotEmpty
              ? preferredTutorGender.trim()
              : null,
          'preferred_mode':
              preferredMode != null && preferredMode.trim().isNotEmpty
                  ? preferredMode.trim()
                  : null,
          'preferred_language':
              preferredLanguage != null && preferredLanguage.trim().isNotEmpty
                  ? preferredLanguage.trim()
                  : null,
          'max_distance_km':
              maxDistanceKm != null && maxDistanceKm > 0 ? maxDistanceKm : null,
        },
        onConflict: 'parent_id',
      );

      return await loadProfileBundle();
    } on PostgrestException catch (error, stackTrace) {
      throw ParentApiException(
        error.message,
        code: error.code ?? 'POSTGRES_ERROR',
        cause: error,
        stackTrace: stackTrace,
      );
    }
  }

  @override
  Future<List<ParentAddress>> loadAddresses() async {
    final userId = _requireUserId();
    try {
      final raw = await _client
          .from('parent_addresses')
          .select(
            'id, parent_id, label, address_line_1, address_line_2, city, state, postal_code, latitude, longitude, is_primary, created_at',
          )
          .eq('parent_id', userId)
          .order('is_primary', ascending: false)
          .order('created_at', ascending: false);

      return _asMapList(raw).map(ParentAddress.fromJson).toList();
    } on PostgrestException catch (error, stackTrace) {
      throw ParentApiException(
        error.message,
        code: error.code ?? 'POSTGRES_ERROR',
        cause: error,
        stackTrace: stackTrace,
      );
    }
  }

  @override
  Future<void> setPrimaryAddress(String addressId) async {
    final userId = _requireUserId();
    try {
      await _client
          .from('parent_addresses')
          .update({'is_primary': false}).eq('parent_id', userId);
      await _client
          .from('parent_addresses')
          .update({'is_primary': true})
          .eq('id', addressId)
          .eq('parent_id', userId);
    } on PostgrestException catch (error, stackTrace) {
      throw ParentApiException(
        error.message,
        code: error.code ?? 'POSTGRES_ERROR',
        cause: error,
        stackTrace: stackTrace,
      );
    }
  }

  @override
  Future<void> deleteAddress(String addressId) async {
    final userId = _requireUserId();
    try {
      await _client
          .from('parent_addresses')
          .delete()
          .eq('id', addressId)
          .eq('parent_id', userId);
    } on PostgrestException catch (error, stackTrace) {
      if (error.code == '23503') {
        throw const ParentApiException(
          'This address is linked to an existing tuition requirement and cannot be deleted.',
          code: 'ADDRESS_IN_USE',
        );
      }
      throw ParentApiException(
        error.message,
        code: error.code ?? 'POSTGRES_ERROR',
        cause: error,
        stackTrace: stackTrace,
      );
    }
  }

  @override
  Future<List<TuitionRequirement>> loadRequirements() async {
    final userId = _requireUserId();
    try {
      final addresses = await loadAddresses();
      final addressMap = {for (final a in addresses) a.id: a};

      final raw = await _client
          .from('tuition_requirements')
          .select(
            'id, parent_id, address_id, student_grade, board, budget_min, budget_max, sessions_per_week, status, notes, created_at, updated_at, tuition_subjects(subject_name), tuition_preferences(preferred_gender, preferred_days, preferred_time_slot, mode, preferred_language)',
          )
          .eq('parent_id', userId)
          .order('created_at', ascending: false);

      return _asMapList(raw)
          .map((row) => _mapRequirement(row, addressMap: addressMap))
          .toList();
    } on PostgrestException catch (error, stackTrace) {
      throw ParentApiException(
        error.message,
        code: error.code ?? 'POSTGRES_ERROR',
        cause: error,
        stackTrace: stackTrace,
      );
    }
  }

  @override
  Future<TuitionRequirement> loadRequirementDetail(String requirementId) async {
    final userId = _requireUserId();
    try {
      final row = await _client
          .from('tuition_requirements')
          .select(
            'id, parent_id, address_id, student_grade, board, budget_min, budget_max, sessions_per_week, status, notes, created_at, updated_at, tuition_subjects(subject_name), tuition_preferences(preferred_gender, preferred_days, preferred_time_slot, mode, preferred_language)',
          )
          .eq('id', requirementId)
          .eq('parent_id', userId)
          .maybeSingle();

      if (row == null) {
        throw const ParentApiException(
          'Tuition requirement not found.',
          code: 'NOT_FOUND',
        );
      }

      final addresses = await loadAddresses();
      final addressMap = {for (final a in addresses) a.id: a};
      return _mapRequirement(row, addressMap: addressMap);
    } on PostgrestException catch (error, stackTrace) {
      throw ParentApiException(
        error.message,
        code: error.code ?? 'POSTGRES_ERROR',
        cause: error,
        stackTrace: stackTrace,
      );
    }
  }

  @override
  Future<TuitionRequirement> createRequirement(
    TuitionRequirementInput input,
  ) async {
    final userId = _requireUserId();
    final subjects = _dedupeSubjects(input.subjects);
    if (subjects.isEmpty) {
      throw const ParentApiException(
        'Select at least one subject for the tuition requirement.',
        code: 'SUBJECT_REQUIRED',
      );
    }

    try {
      await _client
          .from('parent_profiles')
          .upsert({'user_id': userId}, onConflict: 'user_id');

      final inserted = await _client
          .from('tuition_requirements')
          .insert({
            'parent_id': userId,
            'address_id': input.addressId,
            'student_grade': input.studentGrade.trim(),
            'board': input.board != null && input.board!.trim().isNotEmpty
                ? input.board!.trim()
                : null,
            'budget_min': input.budgetMin,
            'budget_max': input.budgetMax,
            'sessions_per_week': input.sessionsPerWeek,
            'status': input.status.wireValue,
            'notes': input.notes != null && input.notes!.trim().isNotEmpty
                ? input.notes!.trim()
                : null,
          })
          .select('id')
          .single();

      final requirementId = inserted['id'] as String;
      await _syncSubjectsAndPreferences(
        requirementId,
        subjects,
        input.preferences,
      );

      return await loadRequirementDetail(requirementId);
    } on PostgrestException catch (error, stackTrace) {
      throw ParentApiException(
        error.message,
        code: error.code ?? 'POSTGRES_ERROR',
        cause: error,
        stackTrace: stackTrace,
      );
    }
  }

  @override
  Future<TuitionRequirement> updateRequirement(
    String requirementId,
    TuitionRequirementInput input,
  ) async {
    final userId = _requireUserId();
    final subjects = _dedupeSubjects(input.subjects);
    if (subjects.isEmpty) {
      throw const ParentApiException(
        'Select at least one subject for the tuition requirement.',
        code: 'SUBJECT_REQUIRED',
      );
    }

    try {
      await _client
          .from('tuition_requirements')
          .update({
            'address_id': input.addressId,
            'student_grade': input.studentGrade.trim(),
            'board': input.board != null && input.board!.trim().isNotEmpty
                ? input.board!.trim()
                : null,
            'budget_min': input.budgetMin,
            'budget_max': input.budgetMax,
            'sessions_per_week': input.sessionsPerWeek,
            'status': input.status.wireValue,
            'notes': input.notes != null && input.notes!.trim().isNotEmpty
                ? input.notes!.trim()
                : null,
          })
          .eq('id', requirementId)
          .eq('parent_id', userId);

      await _syncSubjectsAndPreferences(
        requirementId,
        subjects,
        input.preferences,
      );
      return await loadRequirementDetail(requirementId);
    } on PostgrestException catch (error, stackTrace) {
      throw ParentApiException(
        error.message,
        code: error.code ?? 'POSTGRES_ERROR',
        cause: error,
        stackTrace: stackTrace,
      );
    }
  }

  Future<void> _syncSubjectsAndPreferences(
    String requirementId,
    List<String> subjects,
    TuitionPreferences? prefs,
  ) async {
    await _client
        .from('tuition_subjects')
        .delete()
        .eq('requirement_id', requirementId);

    await _client.from('tuition_subjects').insert([
      for (final name in subjects)
        {'requirement_id': requirementId, 'subject_name': name},
    ]);

    if (prefs != null) {
      await _client.from('tuition_preferences').upsert(
        {
          'requirement_id': requirementId,
          'preferred_gender': prefs.preferredGender != null &&
                  prefs.preferredGender!.trim().isNotEmpty
              ? prefs.preferredGender!.trim()
              : null,
          'preferred_days':
              prefs.preferredDays.isEmpty ? null : prefs.preferredDays,
          'preferred_time_slot': prefs.preferredTimeSlot != null &&
                  prefs.preferredTimeSlot!.trim().isNotEmpty
              ? prefs.preferredTimeSlot!.trim()
              : null,
          'mode': prefs.mode != null && prefs.mode!.trim().isNotEmpty
              ? prefs.mode!.trim()
              : null,
          'preferred_language': prefs.preferredLanguage != null &&
                  prefs.preferredLanguage!.trim().isNotEmpty
              ? prefs.preferredLanguage!.trim()
              : null,
        },
        onConflict: 'requirement_id',
      );
    }
  }

  @override
  Future<TuitionRequirement> updateRequirementStatus(
    String requirementId,
    RequirementStatus status,
  ) async {
    final userId = _requireUserId();
    try {
      await _client
          .from('tuition_requirements')
          .update({'status': status.wireValue})
          .eq('id', requirementId)
          .eq('parent_id', userId);
      return await loadRequirementDetail(requirementId);
    } on PostgrestException catch (error, stackTrace) {
      throw ParentApiException(
        error.message,
        code: error.code ?? 'POSTGRES_ERROR',
        cause: error,
        stackTrace: stackTrace,
      );
    }
  }

  @override
  Future<void> deleteDraftRequirement(String requirementId) async {
    final userId = _requireUserId();
    try {
      await _client
          .from('tuition_requirements')
          .delete()
          .eq('id', requirementId)
          .eq('parent_id', userId);
    } on PostgrestException catch (error, stackTrace) {
      throw ParentApiException(
        error.message,
        code: error.code ?? 'POSTGRES_ERROR',
        cause: error,
        stackTrace: stackTrace,
      );
    }
  }

  @override
  Future<List<ApprovedTeacherListing>> listApprovedTeachers(
    TeacherSearchFilter filter,
  ) async {
    _requireUserId();
    try {
      final raw = await _client.rpc<Object?>(
        'list_approved_teachers',
        params: <String, dynamic>{
          'p_subject':
              filter.subject != null && filter.subject!.trim().isNotEmpty
                  ? filter.subject!.trim()
                  : null,
          'p_grade_level':
              filter.gradeLevel != null && filter.gradeLevel!.trim().isNotEmpty
                  ? filter.gradeLevel!.trim()
                  : null,
          'p_city': filter.city != null && filter.city!.trim().isNotEmpty
              ? filter.city!.trim()
              : null,
          'p_limit': filter.limit.clamp(1, 50),
          'p_offset': filter.offset < 0 ? 0 : filter.offset,
        },
      );

      final rows = _asMapList(raw);
      return rows.map((row) {
        final subjectsRaw = _asMapList(row['subjects']);
        return ApprovedTeacherListing(
          teacherId: (row['teacher_id'] as String?) ?? '',
          fullName: (row['full_name'] as String?) ?? '',
          avatarPath: row['avatar_path'] as String?,
          headline: row['headline'] as String?,
          bio: row['bio'] as String?,
          baseCity: row['base_city'] as String?,
          serviceRadiusKm: _asInt(row['service_radius_km']) ?? 10,
          hourlyRateMin: _asDouble(row['hourly_rate_min']),
          hourlyRateMax: _asDouble(row['hourly_rate_max']),
          isAcceptingStudents: row['is_accepting_students'] != false,
          subjects: subjectsRaw
              .map(
                (s) => TeacherSubjectSummary(
                  subjectName: (s['subject_name'] as String?) ?? '',
                  gradeLevel: (s['grade_level'] as String?) ?? '',
                  board: s['board'] as String?,
                ),
              )
              .toList(),
        );
      }).toList();
    } on PostgrestException catch (error, stackTrace) {
      throw ParentApiException(
        error.message,
        code: error.code ?? 'RPC_ERROR',
        cause: error,
        stackTrace: stackTrace,
      );
    }
  }

  @override
  Future<TeacherPublicDetail> loadTeacherPublicDetail(
    String teacherId, {
    ApprovedTeacherListing? knownListing,
  }) async {
    _requireUserId();
    try {
      var listing = knownListing;
      if (listing == null) {
        final all = await listApprovedTeachers(
          const TeacherSearchFilter(limit: 50),
        );
        for (final item in all) {
          if (item.teacherId == teacherId) {
            listing = item;
            break;
          }
        }
      }

      if (listing == null) {
        throw const ParentApiException(
          'Approved teacher profile not found or unavailable.',
          code: 'TEACHER_NOT_FOUND',
        );
      }

      // Query strictly public non-PII tables (`certificate_path` intentionally excluded).
      final results = await Future.wait<Object?>([
        _client
            .from('teacher_qualifications')
            .select('id, degree, institution, graduation_year')
            .eq('teacher_id', teacherId)
            .order('graduation_year', ascending: false),
        _client
            .from('teacher_experience')
            .select(
              'id, organization, role_title, start_date, end_date, description',
            )
            .eq('teacher_id', teacherId)
            .order('start_date', ascending: false),
        _client
            .from('teacher_availability')
            .select('id, day_of_week, start_time, end_time')
            .eq('teacher_id', teacherId)
            .order('day_of_week', ascending: true),
        _client
            .from('reviews')
            .select('id, rating, comment, created_at')
            .eq('reviewee_id', teacherId)
            .eq('is_published', true)
            .order('created_at', ascending: false),
      ]);

      return TeacherPublicDetail(
        listing: listing,
        qualifications: _asMapList(results[0])
            .map(TeacherQualificationItem.fromJson)
            .toList(),
        experience:
            _asMapList(results[1]).map(TeacherExperienceItem.fromJson).toList(),
        availability: _asMapList(results[2])
            .map(TeacherAvailabilitySlot.fromJson)
            .toList(),
        publishedReviews: _asMapList(results[3])
            .map(PublishedTeacherReview.fromJson)
            .toList(),
      );
    } on ParentApiException {
      rethrow;
    } on PostgrestException catch (error, stackTrace) {
      throw ParentApiException(
        error.message,
        code: error.code ?? 'POSTGRES_ERROR',
        cause: error,
        stackTrace: stackTrace,
      );
    }
  }

  @override
  Future<List<ParentMatchSummary>> loadParentMatches() async {
    final userId = _requireUserId();
    try {
      final rawMatches = await _client
          .from('matches')
          .select(
            'id, requirement_id, parent_id, teacher_id, status, match_score, created_at, updated_at',
          )
          .eq('parent_id', userId)
          .order('created_at', ascending: false);

      final matchRows = _asMapList(rawMatches);
      if (matchRows.isEmpty) {
        return const <ParentMatchSummary>[];
      }

      final requirements = await loadRequirements();
      final reqMap = {for (final r in requirements) r.id: r};

      final teachers = await listApprovedTeachers(
        const TeacherSearchFilter(limit: 50),
      );
      final teacherMap = {for (final t in teachers) t.teacherId: t};

      return matchRows.map((row) {
        final reqId = (row['requirement_id'] as String?) ?? '';
        final teacherId = (row['teacher_id'] as String?) ?? '';
        final req = reqMap[reqId];

        return ParentMatchSummary(
          matchId: (row['id'] as String?) ?? '',
          requirementId: reqId,
          teacherId: teacherId,
          status: (row['status'] as String?) ?? 'proposed',
          requirementGrade: req?.studentGrade,
          requirementSubjects: req?.subjects ?? const <String>[],
          teacherSummary: teacherMap[teacherId],
          matchScore: _asDouble(row['match_score']),
          createdAt: row['created_at'] is String
              ? DateTime.tryParse(row['created_at'] as String)?.toUtc()
              : null,
          updatedAt: row['updated_at'] is String
              ? DateTime.tryParse(row['updated_at'] as String)?.toUtc()
              : null,
        );
      }).toList();
    } on PostgrestException catch (error, stackTrace) {
      throw ParentApiException(
        error.message,
        code: error.code ?? 'POSTGRES_ERROR',
        cause: error,
        stackTrace: stackTrace,
      );
    }
  }

  @override
  Future<ParentMatchSummary> loadParentMatchDetail(String matchId) async {
    final userId = _requireUserId();
    try {
      final row = await _client
          .from('matches')
          .select(
            'id, requirement_id, parent_id, teacher_id, status, match_score, created_at, updated_at',
          )
          .eq('id', matchId)
          .eq('parent_id', userId)
          .maybeSingle();

      if (row == null) {
        throw const ParentApiException(
          'Match not found or not accessible.',
          code: 'MATCH_NOT_FOUND',
        );
      }

      final reqId = (row['requirement_id'] as String?) ?? '';
      final teacherId = (row['teacher_id'] as String?) ?? '';

      TuitionRequirement? req;
      try {
        req = await loadRequirementDetail(reqId);
      } on ParentApiException {
        req = null;
      }

      final teachers = await listApprovedTeachers(
        const TeacherSearchFilter(limit: 50),
      );
      ApprovedTeacherListing? teacherSummary;
      for (final t in teachers) {
        if (t.teacherId == teacherId) {
          teacherSummary = t;
          break;
        }
      }

      final historyRaw = await _client
          .from('match_status_history')
          .select('id, from_status, to_status, reason, created_at')
          .eq('match_id', matchId)
          .order('created_at', ascending: true);

      return ParentMatchSummary(
        matchId: (row['id'] as String?) ?? '',
        requirementId: reqId,
        teacherId: teacherId,
        status: (row['status'] as String?) ?? 'proposed',
        requirementGrade: req?.studentGrade,
        requirementSubjects: req?.subjects ?? const <String>[],
        teacherSummary: teacherSummary,
        matchScore: _asDouble(row['match_score']),
        history:
            _asMapList(historyRaw).map(MatchHistoryEntry.fromJson).toList(),
        createdAt: row['created_at'] is String
            ? DateTime.tryParse(row['created_at'] as String)?.toUtc()
            : null,
        updatedAt: row['updated_at'] is String
            ? DateTime.tryParse(row['updated_at'] as String)?.toUtc()
            : null,
      );
    } on PostgrestException catch (error, stackTrace) {
      throw ParentApiException(
        error.message,
        code: error.code ?? 'POSTGRES_ERROR',
        cause: error,
        stackTrace: stackTrace,
      );
    }
  }
}

/// Provides [ParentRepository] backed by Supabase when initialized.
final parentRepositoryProvider = Provider<ParentRepository>(
  (ref) {
    if (!SupabaseInitializer.isInitialized) {
      return const UninitializedParentRepository();
    }
    return SupabaseParentRepository(ref.watch(supabaseClientProvider));
  },
);
