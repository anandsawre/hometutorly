import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hometutorly_core/hometutorly_core.dart';
import 'package:hometutorly_design_system/hometutorly_design_system.dart';
import 'package:hometutorly_routing/hometutorly_routing.dart';

import '../../../app/router/user_router.dart';
import '../../../shared/widgets/user_shell_scaffold.dart';
import '../application/teacher_payment_providers.dart';
import '../domain/teacher_payment_models.dart';
import '../domain/teacher_unlock_models.dart';
import 'widgets/payment_status_components.dart';

/// Screen A — Teacher Payment Dashboard (`/teacher/payments`).
///
/// Displays genuine aggregated transaction metrics (`payment_orders`,
/// `payment_transactions`, `refunds`), activity overview, quick links to
/// Payment History, and clear empty state for new Teachers.
class TeacherPaymentsDashboardScreen extends ConsumerWidget {
  /// Creates a [TeacherPaymentsDashboardScreen].
  const TeacherPaymentsDashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dashboardAsync = ref.watch(teacherPaymentDashboardProvider);

    return UserShellScaffold(
      title: 'Payments',
      roleLabel: 'Teacher',
      activeRoutePath: UserRoutePaths.teacherPayments,
      onRefresh: () async {
        ref.invalidate(teacherPaymentDashboardProvider);
        await ref.read(teacherPaymentDashboardProvider.future);
      },
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppCard(
            elevated: true,
            title: 'Teacher Payments',
            subtitle:
                'Track Razorpay unlock orders, backend captures, receipts & refunds',
            trailing: const AppBadge(
              label: 'Razorpay',
            ),
            child: Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                PrimaryButton(
                  label: 'Payment History',
                  icon: Icons.history_outlined,
                  onPressed: () =>
                      context.push(UserRoutePaths.teacherPaymentHistory),
                ),
                SecondaryButton(
                  label: 'Matches & Unlocks',
                  icon: Icons.handshake_outlined,
                  onPressed: () => context.go(UserRoutePaths.teacherMatches),
                ),
                AppOutlinedButton(
                  label: 'Refresh',
                  icon: Icons.refresh_outlined,
                  onPressed: () =>
                      ref.invalidate(teacherPaymentDashboardProvider),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          dashboardAsync.when(
            loading: () => const AppSkeletonList(),
            error: (error, _) {
              if (error is ConfigurationException) {
                return AppCard(
                  title: 'Payment Service Unavailable',
                  subtitle: 'Connect Supabase to load Teacher payment records',
                  child: Text(error.message, style: AppTypography.bodySmall),
                );
              }
              return AppErrorState(
                title: 'Unable to Load Payments',
                message: error is PaymentApiException
                    ? error.message
                    : 'Could not load your payment dashboard right now.',
                onRetry: () => ref.invalidate(teacherPaymentDashboardProvider),
              );
            },
            data: (data) => _DashboardContent(data: data),
          ),
        ],
      ),
    );
  }
}

class _DashboardContent extends StatelessWidget {
  const _DashboardContent({required this.data});

  final TeacherPaymentDashboardData data;

  @override
  Widget build(BuildContext context) {
    final stats = data.stats;
    final themeExt = context.appTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            final crossCount = constraints.maxWidth >= 720 ? 4 : 2;
            const spacing = AppSpacing.md;
            final cardWidth =
                (constraints.maxWidth - spacing * (crossCount - 1)) /
                    crossCount;

            return Wrap(
              spacing: spacing,
              runSpacing: spacing,
              children: [
                SizedBox(
                  width: cardWidth,
                  child: _PaymentMetricTile(
                    label: 'Total Payments',
                    value: '${stats.totalPaymentsCount}',
                    subtitle: '${stats.formattedTotalPaid} confirmed',
                    icon: Icons.payments_outlined,
                    accentColor: AppColors.primary,
                    onTap: () =>
                        context.push(UserRoutePaths.teacherPaymentHistory),
                  ),
                ),
                SizedBox(
                  width: cardWidth,
                  child: _PaymentMetricTile(
                    label: 'Successful',
                    value: '${stats.successfulPaymentsCount}',
                    subtitle: 'Captured by server',
                    icon: Icons.check_circle_outline,
                    accentColor: themeExt.success,
                    onTap: () =>
                        context.push(UserRoutePaths.teacherPaymentHistory),
                  ),
                ),
                SizedBox(
                  width: cardWidth,
                  child: _PaymentMetricTile(
                    label: 'Pending',
                    value: '${stats.pendingTransactionsCount}',
                    subtitle: 'Awaiting capture',
                    icon: Icons.hourglass_top_outlined,
                    accentColor: themeExt.warning,
                    onTap: () =>
                        context.push(UserRoutePaths.teacherPaymentHistory),
                  ),
                ),
                SizedBox(
                  width: cardWidth,
                  child: _PaymentMetricTile(
                    label: 'Failed',
                    value: '${stats.failedTransactionsCount}',
                    subtitle: stats.refundedCount > 0
                        ? '${stats.refundedCount} refund record(s)'
                        : 'Incomplete/expired',
                    icon: Icons.error_outline,
                    accentColor: themeExt.error,
                    onTap: () =>
                        context.push(UserRoutePaths.teacherPaymentHistory),
                  ),
                ),
              ],
            );
          },
        ),
        const SizedBox(height: AppSpacing.lg),
        AppCard(
          title: 'Payment Activity Overview',
          subtitle: 'Verified ledger summary from Supabase payment tables',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _OverviewSummaryRow(
                label: 'Confirmed Unlock Spend',
                value: stats.formattedTotalPaid,
              ),
              _OverviewSummaryRow(
                label: 'Refunded / Partial Refund',
                value: '${stats.refundedCount}',
              ),
              _OverviewSummaryRow(
                label: 'Manual Review Holds',
                value: '${stats.manualReviewCount}',
              ),
              const SizedBox(height: AppSpacing.sm),
              const AppStatusBanner(
                message:
                    'Refund rules (C-01) remain fail-closed pending approval. Payment unlock confirmation is strictly driven by server verification and Razorpay webhooks.',
                icon: Icons.shield_outlined,
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        AppCard(
          title: 'Recent Transactions',
          subtitle: data.recentPayments.isEmpty
              ? 'No payment orders created yet'
              : 'Latest ${data.recentPayments.length} transaction(s)',
          trailing: TextButton(
            onPressed: () => context.push(UserRoutePaths.teacherPaymentHistory),
            child: const Text('View Full History'),
          ),
          child: data.recentPayments.isEmpty
              ? AppEmptyState(
                  icon: Icons.receipt_long_outlined,
                  title: 'No Payments Yet',
                  message:
                      'When you unlock a matched student contact using Razorpay, your payment orders, status updates, and receipts will appear here.',
                  actionLabel: 'Browse Matches to Unlock',
                  onAction: () => context.go(UserRoutePaths.teacherMatches),
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final record in data.recentPayments) ...[
                      PaymentRecordTileCard(
                        record: record,
                        onTap: () => context.push(
                          UserRoutePaths.teacherPaymentDetailPath(
                            record.recordId,
                          ),
                        ),
                        trailingAction: record.isReceiptEligible
                            ? AppOutlinedButton(
                                label: 'View Receipt',
                                icon: Icons.receipt_outlined,
                                onPressed: () => context.push(
                                  UserRoutePaths.teacherPaymentReceiptPath(
                                    record.recordId,
                                  ),
                                ),
                              )
                            : null,
                      ),
                      if (record != data.recentPayments.last)
                        const SizedBox(height: AppSpacing.md),
                    ],
                  ],
                ),
        ),
      ],
    );
  }
}

class _PaymentMetricTile extends StatelessWidget {
  const _PaymentMetricTile({
    required this.label,
    required this.value,
    required this.subtitle,
    required this.icon,
    required this.accentColor,
    required this.onTap,
  });

  final String label;
  final String value;
  final String subtitle;
  final IconData icon;
  final Color accentColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final themeExt = context.appTheme;

    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: accentColor, size: AppDimensions.iconMd),
          const SizedBox(height: AppSpacing.sm),
          Text(
            value,
            style: AppTypography.headlineSmall.copyWith(
              color: themeExt.textPrimary,
            ),
          ),
          Text(
            label,
            style: AppTypography.titleSmall.copyWith(
              color: themeExt.textPrimary,
            ),
          ),
          const SizedBox(height: AppSpacing.xxs),
          Text(
            subtitle,
            style: AppTypography.bodySmall.copyWith(
              color: themeExt.textSecondary,
            ),
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}

class _OverviewSummaryRow extends StatelessWidget {
  const _OverviewSummaryRow({
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final themeExt = context.appTheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xs),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: AppTypography.bodyMedium.copyWith(
                color: themeExt.textSecondary,
              ),
            ),
          ),
          Text(
            value,
            style: AppTypography.titleSmall.copyWith(
              color: themeExt.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}
