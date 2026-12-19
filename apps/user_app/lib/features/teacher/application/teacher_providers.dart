import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hometutorly_auth/hometutorly_auth.dart';
import 'package:hometutorly_models/hometutorly_models.dart';

import '../data/teacher_repository.dart';
import '../domain/teacher_models.dart';
import 'teacher_unlock_controller.dart';

/// Verifies an active authenticated Teacher account before calling Teacher APIs.
void _ensureActiveTeacher(Ref ref) {
  final user = ref.watch(currentAppUserProvider);
  if (user == null ||
      user.status != AccountStatus.active ||
      !user.userAppRoles.contains(UserRole.teacher)) {
    throw const TeacherApiException(
      'Active teacher role is required.',
      code: 'TEACHER_ROLE_REQUIRED',
    );
  }
}

/// Provides live Supabase-backed metrics & activity slices for Teacher Home.
final teacherDashboardStatsProvider =
    FutureProvider.autoDispose<TeacherDashboardStats>((ref) async {
  _ensureActiveTeacher(ref);
  return ref.watch(teacherRepositoryProvider).loadDashboardStats();
});

/// Provides complete Teacher profile, qualifications, experience, subjects,
/// weekly availability, and verification documents.
final teacherFullProfileProvider =
    FutureProvider.autoDispose<TeacherFullProfile>((ref) async {
  _ensureActiveTeacher(ref);
  return ref.watch(teacherRepositoryProvider).loadFullProfile();
});

/// Current filter state applied on the Teacher Opportunities screen.
final teacherOpportunityFilterProvider =
    StateProvider<TeacherOpportunityFilter>(
  (ref) => const TeacherOpportunityFilter(),
);

/// Provides non-PII `open` tuition requirements visible to Teachers.
final teacherOpportunitiesProvider = FutureProvider.autoDispose
    .family<List<TuitionOpportunity>, TeacherOpportunityFilter>(
        (ref, filter) async {
  _ensureActiveTeacher(ref);
  return ref.watch(teacherRepositoryProvider).listOpenOpportunities(filter);
});

/// Provides detailed non-PII view of one `open` tuition requirement.
final teacherOpportunityDetailProvider = FutureProvider.autoDispose
    .family<TuitionOpportunity, String>((ref, requirementId) async {
  _ensureActiveTeacher(ref);
  return ref
      .watch(teacherRepositoryProvider)
      .loadOpportunityDetail(requirementId);
});

/// Provides immutable `match_status_history` timeline for one Teacher match.
final teacherMatchHistoryProvider = FutureProvider.autoDispose
    .family<List<TeacherMatchHistoryEntry>, String>((ref, matchId) async {
  _ensureActiveTeacher(ref);
  return ref.watch(teacherRepositoryProvider).loadMatchHistory(matchId);
});

/// Coordinates Teacher profile, credentials, availability, and Storage document
/// mutations while invalidating dependent providers consistently.
class TeacherActionsController {
  /// Creates a [TeacherActionsController].
  const TeacherActionsController(this._ref);

  final Ref _ref;

  TeacherRepository get _repo => _ref.read(teacherRepositoryProvider);

  void _invalidateProfileDependents() {
    _ref.invalidate(teacherFullProfileProvider);
    _ref.invalidate(teacherDashboardStatsProvider);
    _ref.invalidate(teacherUnlockOverviewProvider);
  }

  /// Saves `profiles` and `teacher_profiles` edits and refreshes user state.
  Future<TeacherProfileDetails> saveTeacherProfile(
    TeacherProfileUpdateInput input,
  ) async {
    final updated = await _repo.upsertTeacherProfile(input);
    await _ref.read(currentAppUserProvider.notifier).refresh();
    _invalidateProfileDependents();
    return updated;
  }

  /// Toggles `teacher_profiles.is_accepting_students`.
  Future<void> setAcceptingStudents(bool isAccepting) async {
    await _repo.setAcceptingStudents(isAccepting);
    _invalidateProfileDependents();
  }

  /// Adds an education qualification record.
  Future<TeacherQualificationRecord> addQualification(
    TeacherQualificationInput input,
  ) async {
    final created = await _repo.addQualification(input);
    _invalidateProfileDependents();
    return created;
  }

  /// Updates an existing qualification record.
  Future<TeacherQualificationRecord> updateQualification(
    String id,
    TeacherQualificationInput input,
  ) async {
    final updated = await _repo.updateQualification(id, input);
    _invalidateProfileDependents();
    return updated;
  }

  /// Deletes a qualification record.
  Future<void> deleteQualification(String id) async {
    await _repo.deleteQualification(id);
    _invalidateProfileDependents();
  }

  /// Adds a teaching experience record.
  Future<TeacherExperienceRecord> addExperience(
    TeacherExperienceInput input,
  ) async {
    final created = await _repo.addExperience(input);
    _invalidateProfileDependents();
    return created;
  }

  /// Updates an existing teaching experience record.
  Future<TeacherExperienceRecord> updateExperience(
    String id,
    TeacherExperienceInput input,
  ) async {
    final updated = await _repo.updateExperience(id, input);
    _invalidateProfileDependents();
    return updated;
  }

  /// Deletes a teaching experience record.
  Future<void> deleteExperience(String id) async {
    await _repo.deleteExperience(id);
    _invalidateProfileDependents();
  }

  /// Adds a subject/grade/board row.
  Future<TeacherSubjectRecord> addSubject(TeacherSubjectInput input) async {
    final created = await _repo.addSubject(input);
    _invalidateProfileDependents();
    return created;
  }

  /// Deletes a subject/grade/board row.
  Future<void> deleteSubject(String id) async {
    await _repo.deleteSubject(id);
    _invalidateProfileDependents();
  }

  /// Adds a weekly availability time slot.
  Future<TeacherAvailabilityRecord> addAvailabilitySlot(
    TeacherAvailabilityInput input,
  ) async {
    final created = await _repo.addAvailabilitySlot(input);
    _invalidateProfileDependents();
    return created;
  }

  /// Deletes a weekly availability time slot.
  Future<void> deleteAvailabilitySlot(String id) async {
    await _repo.deleteAvailabilitySlot(id);
    _invalidateProfileDependents();
  }

  /// Uploads a document to private Supabase Storage and records `teacher_documents`.
  Future<TeacherDocumentRecord> uploadDocument({
    required String documentType,
    required TeacherDocumentBucket bucket,
    required PickedUploadFile file,
  }) async {
    final created = await _repo.uploadVerificationDocument(
      documentType: documentType,
      bucket: bucket,
      file: file,
    );
    _invalidateProfileDependents();
    return created;
  }

  /// Generates a short-lived signed URL for inspecting an uploaded document.
  Future<String> createSignedDocumentUrl({
    required TeacherDocumentBucket bucket,
    required String storagePath,
  }) {
    return _repo.createSignedDocumentUrl(
      bucket: bucket,
      storagePath: storagePath,
    );
  }

  /// Deletes an unapproved uploaded document record & Storage object.
  Future<void> deleteDocument(TeacherDocumentRecord doc) async {
    await _repo.deleteVerificationDocument(doc);
    _invalidateProfileDependents();
  }
}

/// Provides [TeacherActionsController] cleanly via tearoff.
final teacherActionsControllerProvider = Provider<TeacherActionsController>(
  TeacherActionsController.new,
);
