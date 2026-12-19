import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hometutorly_auth/hometutorly_auth.dart';
import 'package:hometutorly_core/hometutorly_core.dart';
import 'package:hometutorly_models/hometutorly_models.dart';

import '../data/teacher_payment_repository.dart';
import '../domain/teacher_payment_models.dart';
import '../domain/teacher_unlock_models.dart';

void _assertActiveTeacher(AppUser? user) {
  if (user == null ||
      user.status != AccountStatus.active ||
      !user.userAppRoles.contains(UserRole.teacher)) {
    throw const PaymentApiException(
      'Active teacher role is required to access payment records.',
      code: 'TEACHER_ROLE_REQUIRED',
      statusCode: 403,
    );
  }
  if (user.activeUserRole == UserRole.parent) {
    throw const PaymentApiException(
      'Switch your active role to Teacher to access teacher payments.',
      code: 'SWITCH_TO_TEACHER_ROLE',
      statusCode: 403,
    );
  }
}

/// Provides aggregated Teacher payment statistics and recent transactions.
final teacherPaymentDashboardProvider =
    FutureProvider.autoDispose<TeacherPaymentDashboardData>((ref) async {
  final user = ref.watch(currentAppUserProvider);
  _assertActiveTeacher(user);
  return ref.watch(teacherPaymentRepositoryProvider).loadDashboard();
});

/// Provides one Teacher-owned payment record (transaction or pre-capture order).
final teacherPaymentDetailProvider = FutureProvider.autoDispose
    .family<TeacherPaymentRecord, String>((ref, paymentId) async {
  final user = ref.watch(currentAppUserProvider);
  _assertActiveTeacher(user);
  return ref.watch(teacherPaymentRepositoryProvider).loadPaymentDetail(
        paymentId,
      );
});

/// Immutable filter, search, and pagination state for Payment History.
@immutable
class TeacherPaymentHistoryState {
  /// Creates [TeacherPaymentHistoryState].
  const TeacherPaymentHistoryState({
    this.items = const <TeacherPaymentRecord>[],
    this.totalCount = 0,
    this.hasMore = false,
    this.currentPage = 0,
    this.pageSize = 20,
    this.category = TeacherPaymentFilterCategory.all,
    this.searchQuery = '',
    this.isLoadingInitial = true,
    this.isLoadingMore = false,
    this.isRefreshing = false,
    this.errorMessage,
    this.errorCode,
    this.isConfigurationMissing = false,
  });

  /// Loaded transaction/order entries across accumulated pages.
  final List<TeacherPaymentRecord> items;

  /// Total matching entries on the backend.
  final int totalCount;

  /// Whether further pages are available to append.
  final bool hasMore;

  /// Zero-based page index most recently loaded.
  final int currentPage;

  /// Number of entries per page.
  final int pageSize;

  /// Active status filter category.
  final TeacherPaymentFilterCategory category;

  /// Active search text matched against IDs, purpose, and match metadata.
  final String searchQuery;

  /// True during first or filter-reset load.
  final bool isLoadingInitial;

  /// True while appending an additional page.
  final bool isLoadingMore;

  /// True during pull-to-refresh or explicit refresh.
  final bool isRefreshing;

  /// Error message shown when load/refresh fails.
  final String? errorMessage;

  /// Machine error code when available.
  final String? errorCode;

  /// True when Supabase is uninitialized in test/offline harness mode.
  final bool isConfigurationMissing;

  /// Creates an updated copy preserving specified values.
  TeacherPaymentHistoryState copyWith({
    List<TeacherPaymentRecord>? items,
    int? totalCount,
    bool? hasMore,
    int? currentPage,
    int? pageSize,
    TeacherPaymentFilterCategory? category,
    String? searchQuery,
    bool? isLoadingInitial,
    bool? isLoadingMore,
    bool? isRefreshing,
    String? errorMessage,
    String? errorCode,
    bool? isConfigurationMissing,
    bool clearError = false,
  }) {
    return TeacherPaymentHistoryState(
      items: items ?? this.items,
      totalCount: totalCount ?? this.totalCount,
      hasMore: hasMore ?? this.hasMore,
      currentPage: currentPage ?? this.currentPage,
      pageSize: pageSize ?? this.pageSize,
      category: category ?? this.category,
      searchQuery: searchQuery ?? this.searchQuery,
      isLoadingInitial: isLoadingInitial ?? this.isLoadingInitial,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      isRefreshing: isRefreshing ?? this.isRefreshing,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      errorCode: clearError ? null : (errorCode ?? this.errorCode),
      isConfigurationMissing:
          isConfigurationMissing ?? this.isConfigurationMissing,
    );
  }
}

/// Manages searchable, filterable, paginated Teacher payment history.
class TeacherPaymentHistoryController
    extends AutoDisposeNotifier<TeacherPaymentHistoryState> {
  @override
  TeacherPaymentHistoryState build() => const TeacherPaymentHistoryState();

  /// Loads page 0 using current filter and search state.
  Future<void> loadInitial() async {
    state = state.copyWith(
      isLoadingInitial: true,
      isLoadingMore: false,
      isRefreshing: false,
      isConfigurationMissing: false,
      clearError: true,
    );
    await _fetchPage(page: 0, append: false);
  }

  /// Refreshes page 0 without clearing visible cards until fresh data returns.
  Future<void> refresh() async {
    if (state.isRefreshing) return;
    state = state.copyWith(
      isRefreshing: true,
      clearError: true,
    );
    await _fetchPage(page: 0, append: false);
  }

  /// Loads the next page and appends unique entries.
  Future<void> loadMore() async {
    if (state.isLoadingInitial || state.isLoadingMore || !state.hasMore) {
      return;
    }
    state = state.copyWith(isLoadingMore: true, clearError: true);
    await _fetchPage(page: state.currentPage + 1, append: true);
  }

  /// Applies a status filter chip and reloads from page 0.
  Future<void> setCategory(TeacherPaymentFilterCategory nextCategory) async {
    if (state.category == nextCategory && !state.isLoadingInitial) {
      return;
    }
    state = state.copyWith(
      category: nextCategory,
      isLoadingInitial: true,
      clearError: true,
    );
    await _fetchPage(page: 0, append: false);
  }

  /// Applies a search query and reloads from page 0.
  Future<void> setSearchQuery(String query) async {
    final normalized = query.trim();
    if (state.searchQuery == normalized && !state.isLoadingInitial) {
      return;
    }
    state = state.copyWith(
      searchQuery: normalized,
      isLoadingInitial: true,
      clearError: true,
    );
    await _fetchPage(page: 0, append: false);
  }

  /// Resets search and filter chips back to default `All`.
  Future<void> clearFilters() async {
    state = state.copyWith(
      category: TeacherPaymentFilterCategory.all,
      searchQuery: '',
      isLoadingInitial: true,
      clearError: true,
    );
    await _fetchPage(page: 0, append: false);
  }

  Future<void> _fetchPage({
    required int page,
    required bool append,
  }) async {
    try {
      final user = ref.read(currentAppUserProvider);
      _assertActiveTeacher(user);

      final result =
          await ref.read(teacherPaymentRepositoryProvider).loadPaymentHistory(
                page: page,
                pageSize: state.pageSize,
                category: state.category,
                searchQuery: state.searchQuery,
              );

      final nextItems =
          append ? _mergeUnique(state.items, result.items) : result.items;

      state = state.copyWith(
        items: nextItems,
        totalCount: result.totalCount,
        hasMore: result.hasMore,
        currentPage: result.page,
        isLoadingInitial: false,
        isLoadingMore: false,
        isRefreshing: false,
        clearError: true,
      );
    } on ConfigurationException catch (error) {
      state = state.copyWith(
        isLoadingInitial: false,
        isLoadingMore: false,
        isRefreshing: false,
        isConfigurationMissing: true,
        errorCode: 'CONFIGURATION_UNAVAILABLE',
        errorMessage: error.message,
      );
    } on PaymentApiException catch (error) {
      state = state.copyWith(
        isLoadingInitial: false,
        isLoadingMore: false,
        isRefreshing: false,
        errorCode: error.code,
        errorMessage: error.message,
      );
    } on Object {
      state = state.copyWith(
        isLoadingInitial: false,
        isLoadingMore: false,
        isRefreshing: false,
        errorCode: 'HISTORY_LOAD_FAILED',
        errorMessage: 'Unable to load payment history right now.',
      );
    }
  }

  static List<TeacherPaymentRecord> _mergeUnique(
    List<TeacherPaymentRecord> existing,
    List<TeacherPaymentRecord> incoming,
  ) {
    final seen = existing.map((item) => item.recordId).toSet();
    final merged = List<TeacherPaymentRecord>.from(existing);
    for (final item in incoming) {
      if (seen.add(item.recordId)) {
        merged.add(item);
      }
    }
    return merged;
  }
}

/// Provides paginated/searchable [TeacherPaymentHistoryController].
final teacherPaymentHistoryProvider = NotifierProvider.autoDispose<
    TeacherPaymentHistoryController, TeacherPaymentHistoryState>(
  TeacherPaymentHistoryController.new,
);
