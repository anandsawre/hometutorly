import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hometutorly_design_system/hometutorly_design_system.dart';
import 'package:hometutorly_routing/hometutorly_routing.dart';

import '../../../app/router/user_router.dart';
import '../../../shared/widgets/user_shell_scaffold.dart';
import '../application/teacher_payment_providers.dart';
import '../domain/teacher_payment_models.dart';
import 'widgets/payment_status_components.dart';

/// Screen B — Complete Teacher Payment History (`/teacher/payments/history`).
///
/// Supports free-text search (transaction ID, order ID, gateway ID, match),
/// status filter chips, pull-to-refresh on mobile, pagination (`Load More`),
/// and clear loading/empty/error states.
class TeacherPaymentHistoryScreen extends ConsumerStatefulWidget {
  /// Creates a [TeacherPaymentHistoryScreen].
  const TeacherPaymentHistoryScreen({super.key});

  @override
  ConsumerState<TeacherPaymentHistoryScreen> createState() =>
      _TeacherPaymentHistoryScreenState();
}

class _TeacherPaymentHistoryScreenState
    extends ConsumerState<TeacherPaymentHistoryScreen> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    Future<void>.microtask(
      () => ref.read(teacherPaymentHistoryProvider.notifier).loadInitial(),
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final historyState = ref.watch(teacherPaymentHistoryProvider);
    final controller = ref.read(teacherPaymentHistoryProvider.notifier);

    return UserShellScaffold(
      title: 'Payment History',
      roleLabel: 'Teacher',
      activeRoutePath: UserRoutePaths.teacherPayments,
      onRefresh: controller.refresh,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            alignment: WrapAlignment.spaceBetween,
            children: [
              AppOutlinedButton(
                label: 'Payments Dashboard',
                icon: Icons.arrow_back_outlined,
                onPressed: () {
                  if (context.canPop()) {
                    context.pop();
                  } else {
                    context.go(UserRoutePaths.teacherPayments);
                  }
                },
              ),
              AppOutlinedButton(
                label: 'Refresh',
                icon: Icons.refresh_outlined,
                isLoading: historyState.isRefreshing,
                onPressed:
                    historyState.isRefreshing ? null : controller.refresh,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          AppHeroBanner(
            eyebrow: 'Transaction Ledger',
            title: 'Search & Filter Transactions',
            subtitle: '${historyState.totalCount} matching record(s) found',
            leading: AppAvatar(
              label: 'PH',
              icon: Icons.receipt_long_outlined,
              size: 46,
              backgroundColor: context.appTheme.brandSurface,
              foregroundColor: AppColors.primary,
            ),
            footer: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AppTextField(
                  controller: _searchController,
                  label: 'Search transactions',
                  hintText: 'Transaction ID, Order ID, payment ID, or subject',
                  prefixIcon: const Icon(Icons.search_outlined),
                  onChanged: controller.setSearchQuery,
                ),
                const SizedBox(height: AppSpacing.md),
                Wrap(
                  spacing: AppSpacing.xs,
                  runSpacing: AppSpacing.xs,
                  children: [
                    for (final category in TeacherPaymentFilterCategory.values)
                      ChoiceChip(
                        label: Text(category.label),
                        selected: historyState.category == category,
                        onSelected: (_) => controller.setCategory(category),
                      ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          _buildHistoryBody(context, historyState, controller),
        ],
      ),
    );
  }

  Widget _buildHistoryBody(
    BuildContext context,
    TeacherPaymentHistoryState state,
    TeacherPaymentHistoryController controller,
  ) {
    if (state.isLoadingInitial) {
      return const AppSkeletonList();
    }

    if (state.isConfigurationMissing) {
      return AppCard(
        title: 'Payment Service Unavailable',
        subtitle: 'Connect Supabase to load Teacher payment history',
        child: Text(
          state.errorMessage ??
              'Supabase must be initialized before reading payment history.',
          style: AppTypography.bodySmall,
        ),
      );
    }

    if (state.errorMessage != null && state.items.isEmpty) {
      return AppErrorState(
        title: 'Unable to Load Payment History',
        message: state.errorMessage!,
        onRetry: controller.loadInitial,
      );
    }

    if (state.items.isEmpty) {
      final hasFilters = state.searchQuery.isNotEmpty ||
          state.category != TeacherPaymentFilterCategory.all;
      return AppCard(
        child: AppEmptyState(
          icon: hasFilters
              ? Icons.filter_alt_off_outlined
              : Icons.receipt_long_outlined,
          title: hasFilters ? 'No Matching Payments' : 'No Payment History Yet',
          message: hasFilters
              ? 'Try clearing your search text or selecting another payment status filter.'
              : 'Completed and pending contact unlock payments will appear here.',
          actionLabel: hasFilters ? 'Clear Filters' : 'View Matches',
          onAction: hasFilters
              ? () {
                  _searchController.clear();
                  controller.clearFilters();
                }
              : () => context.go(UserRoutePaths.teacherMatches),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (state.errorMessage != null) ...[
          AppStatusBanner(
            message: state.errorMessage!,
            variant: AppBadgeVariant.warning,
          ),
          const SizedBox(height: AppSpacing.md),
        ],
        for (final record in state.items) ...[
          PaymentRecordTileCard(
            record: record,
            onTap: () => context.push(
              UserRoutePaths.teacherPaymentDetailPath(record.recordId),
            ),
            trailingAction: Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                SecondaryButton(
                  label: 'View Details',
                  icon: Icons.info_outline,
                  onPressed: () => context.push(
                    UserRoutePaths.teacherPaymentDetailPath(record.recordId),
                  ),
                ),
                if (record.isReceiptEligible)
                  AppOutlinedButton(
                    label: 'Receipt',
                    icon: Icons.receipt_outlined,
                    onPressed: () => context.push(
                      UserRoutePaths.teacherPaymentReceiptPath(record.recordId),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
        ],
        if (state.hasMore)
          Center(
            child: SecondaryButton(
              label: state.isLoadingMore
                  ? 'Loading More...'
                  : 'Load More (${state.items.length} of ${state.totalCount})',
              icon: Icons.expand_more,
              isLoading: state.isLoadingMore,
              onPressed: state.isLoadingMore ? null : controller.loadMore,
            ),
          ),
      ],
    );
  }
}
