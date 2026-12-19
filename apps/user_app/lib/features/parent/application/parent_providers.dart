import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hometutorly_auth/hometutorly_auth.dart';
import 'package:hometutorly_models/hometutorly_models.dart';

import '../data/parent_repository.dart';
import '../domain/parent_models.dart';

/// Ensures a valid active Parent session exists before invoking Parent APIs.
void _ensureActiveParent(Ref ref) {
  final user = ref.watch(currentAppUserProvider);
  if (user == null ||
      user.status != AccountStatus.active ||
      !user.userAppRoles.contains(UserRole.parent)) {
    throw const ParentApiException(
      'Active parent role is required.',
      code: 'PARENT_ROLE_REQUIRED',
    );
  }
}

/// Provides live Parent Dashboard summary metrics & recent activity.
final parentDashboardProvider =
    FutureProvider.autoDispose<ParentDashboardSummary>((ref) async {
  _ensureActiveParent(ref);
  return ref.watch(parentRepositoryProvider).loadDashboardSummary();
});

/// Provides notifications belonging to the signed-in Parent.
final parentNotificationsProvider =
    FutureProvider.autoDispose<List<UserNotificationItem>>((ref) async {
  _ensureActiveParent(ref);
  return ref.watch(parentRepositoryProvider).loadNotifications();
});

/// Provides combined `profiles`, `parent_profiles`, and `parent_preferences`.
final parentProfileBundleProvider =
    FutureProvider.autoDispose<ParentProfileBundle>((ref) async {
  _ensureActiveParent(ref);
  return ref.watch(parentRepositoryProvider).loadProfileBundle();
});

/// Provides saved Parent service addresses (`parent_addresses`).
final parentAddressesProvider =
    FutureProvider.autoDispose<List<ParentAddress>>((ref) async {
  _ensureActiveParent(ref);
  return ref.watch(parentRepositoryProvider).loadAddresses();
});

/// Provides all tuition requirements owned by the signed-in Parent.
final parentRequirementsProvider =
    FutureProvider.autoDispose<List<TuitionRequirement>>((ref) async {
  _ensureActiveParent(ref);
  return ref.watch(parentRepositoryProvider).loadRequirements();
});

/// Provides detailed projection for one Parent tuition requirement.
final parentRequirementDetailProvider = FutureProvider.autoDispose
    .family<TuitionRequirement, String>((ref, requirementId) async {
  _ensureActiveParent(ref);
  return ref
      .watch(parentRepositoryProvider)
      .loadRequirementDetail(requirementId);
});

/// Current search filter state for Teacher Discovery.
final teacherSearchFilterProvider = StateProvider<TeacherSearchFilter>(
  (ref) => const TeacherSearchFilter(),
);

/// Provides approved teacher list returned by `public.list_approved_teachers`.
final approvedTeachersProvider = FutureProvider.autoDispose
    .family<List<ApprovedTeacherListing>, TeacherSearchFilter>(
        (ref, filter) async {
  _ensureActiveParent(ref);
  return ref.watch(parentRepositoryProvider).listApprovedTeachers(filter);
});

/// Provides non-PII teacher qualifications, experience, availability, and
/// published reviews (`is_published = true`) for [teacherId].
final teacherPublicDetailProvider = FutureProvider.autoDispose
    .family<TeacherPublicDetail, String>((ref, teacherId) async {
  _ensureActiveParent(ref);
  return ref.watch(parentRepositoryProvider).loadTeacherPublicDetail(teacherId);
});

/// Provides matches assigned to the signed-in Parent.
final parentMatchesProvider =
    FutureProvider.autoDispose<List<ParentMatchSummary>>((ref) async {
  _ensureActiveParent(ref);
  return ref.watch(parentRepositoryProvider).loadParentMatches();
});

/// Provides one Parent match with immutable `match_status_history`.
final parentMatchDetailProvider = FutureProvider.autoDispose
    .family<ParentMatchSummary, String>((ref, matchId) async {
  _ensureActiveParent(ref);
  return ref.watch(parentRepositoryProvider).loadParentMatchDetail(matchId);
});

/// Coordinates Parent mutations cleanly outside UI widgets and invalidates
/// dependent providers.
class ParentActionsController {
  /// Creates a [ParentActionsController].
  const ParentActionsController(this._ref);

  final Ref _ref;

  ParentRepository get _repo => _ref.read(parentRepositoryProvider);

  /// Marks [notificationId] as read and refreshes notification + dashboard state.
  Future<void> markNotificationRead(String notificationId) async {
    await _repo.markNotificationRead(notificationId);
    _ref.invalidate(parentNotificationsProvider);
    _ref.invalidate(parentDashboardProvider);
  }

  /// Deletes [notificationId] and refreshes notifications + dashboard.
  Future<void> deleteNotification(String notificationId) async {
    await _repo.deleteNotification(notificationId);
    _ref.invalidate(parentNotificationsProvider);
    _ref.invalidate(parentDashboardProvider);
  }

  /// Updates Parent profile & preference fields and refreshes profile state.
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
    final updated = await _repo.updateProfileBundle(
      fullName: fullName,
      phone: phone,
      guardianRelation: guardianRelation,
      emergencyContactPhone: emergencyContactPhone,
      preferredTutorGender: preferredTutorGender,
      preferredMode: preferredMode,
      preferredLanguage: preferredLanguage,
      maxDistanceKm: maxDistanceKm,
    );
    await _ref.read(currentAppUserProvider.notifier).refresh();
    _ref.invalidate(parentProfileBundleProvider);
    _ref.invalidate(parentDashboardProvider);
    return updated;
  }

  /// Marks [addressId] as the primary saved address.
  Future<void> setPrimaryAddress(String addressId) async {
    await _repo.setPrimaryAddress(addressId);
    _ref.invalidate(parentAddressesProvider);
    _ref.invalidate(parentDashboardProvider);
    _ref.invalidate(parentRequirementsProvider);
  }

  /// Deletes an unlinked address row.
  Future<void> deleteAddress(String addressId) async {
    await _repo.deleteAddress(addressId);
    _ref.invalidate(parentAddressesProvider);
    _ref.invalidate(parentDashboardProvider);
  }

  /// Creates a tuition requirement and refreshes lists + dashboard.
  Future<TuitionRequirement> createRequirement(
    TuitionRequirementInput input,
  ) async {
    final created = await _repo.createRequirement(input);
    _ref.invalidate(parentRequirementsProvider);
    _ref.invalidate(parentDashboardProvider);
    return created;
  }

  /// Updates an existing tuition requirement and refreshes lists + detail.
  Future<TuitionRequirement> updateRequirement(
    String requirementId,
    TuitionRequirementInput input,
  ) async {
    final updated = await _repo.updateRequirement(requirementId, input);
    _ref.invalidate(parentRequirementsProvider);
    _ref.invalidate(parentRequirementDetailProvider(requirementId));
    _ref.invalidate(parentDashboardProvider);
    return updated;
  }

  /// Updates `tuition_requirements.status` (`open`, `paused`, `closed`).
  Future<TuitionRequirement> updateRequirementStatus(
    String requirementId,
    RequirementStatus status,
  ) async {
    final updated = await _repo.updateRequirementStatus(requirementId, status);
    _ref.invalidate(parentRequirementsProvider);
    _ref.invalidate(parentRequirementDetailProvider(requirementId));
    _ref.invalidate(parentDashboardProvider);
    return updated;
  }

  /// Deletes a `draft` tuition requirement.
  Future<void> deleteDraftRequirement(String requirementId) async {
    await _repo.deleteDraftRequirement(requirementId);
    _ref.invalidate(parentRequirementsProvider);
    _ref.invalidate(parentDashboardProvider);
  }
}

/// Provides [ParentActionsController] for UI action handlers.
final parentActionsControllerProvider = Provider<ParentActionsController>(
  ParentActionsController.new,
);
