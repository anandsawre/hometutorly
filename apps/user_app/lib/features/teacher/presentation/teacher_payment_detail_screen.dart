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

/// Screen C & F — Detailed Teacher Payment & Refund Status screen
/// (`/teacher/payments/:paymentId`).
///
/// Renders strictly authentic database/gateway fields without fabricated
/// transaction metadata or unverified Parent contact details.
class TeacherPaymentDetailScreen extends ConsumerWidget {
  /// Creates a [TeacherPaymentDetailScreen].
  const TeacherPaymentDetailScreen({
    required this.paymentId,
    super.key,
  });

  /// Transaction UUID, Order UUID, or Gateway Payment ID route argument.
  final String paymentId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final detailAsync = ref.watch(teacherPaymentDetailProvider(paymentId));

    return UserShellScaffold(
      title: 'Payment Details',
      roleLabel: 'Teacher',
      activeRoutePath: UserRoutePaths.teacherPayments,
      onRefresh: () async {
        ref.invalidate(teacherPaymentDetailProvider(paymentId));
        await ref.read(teacherPaymentDetailProvider(paymentId).future);
      },
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            alignment: WrapAlignment.spaceBetween,
            children: [
              AppOutlinedButton(
                label: 'Payment History',
                icon: Icons.arrow_back_outlined,
                onPressed: () {
                  if (context.canPop()) {
                    context.pop();
                  } else {
                    context.go(UserRoutePaths.teacherPaymentHistory);
                  }
                },
              ),
              AppOutlinedButton(
                label: 'Refresh',
                icon: Icons.refresh_outlined,
                onPressed: () =>
                    ref.invalidate(teacherPaymentDetailProvider(paymentId)),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          detailAsync.when(
            loading: () => const Padding(
              padding: EdgeInsets.symmetric(vertical: AppSpacing.xxl),
              child: AppLoader(message: 'Loading verified payment record...'),
            ),
            error: (error, _) {
              if (error is ConfigurationException) {
                return AppCard(
                  title: 'Payment Service Unavailable',
                  subtitle: 'Connect Supabase to view payment details',
                  child: Text(error.message, style: AppTypography.bodySmall),
                );
              }
              return AppErrorState(
                title: error is PaymentApiException &&
                        (error.statusCode == 403 || error.statusCode == 404)
                    ? 'Payment Record Unavailable'
                    : 'Unable to Load Payment Details',
                message: error is PaymentApiException
                    ? error.message
                    : 'Could not load this payment record right now.',
                retryLabel: 'Back to History',
                onRetry: () => context.go(UserRoutePaths.teacherPaymentHistory),
              );
            },
            data: (record) => _PaymentDetailBody(record: record),
          ),
        ],
      ),
    );
  }
}

class _PaymentDetailBody extends StatelessWidget {
  const _PaymentDetailBody({required this.record});

  final TeacherPaymentRecord record;

  @override
  Widget build(BuildContext context) {
    final badge = resolvePaymentBadgeStyle(record);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppCard(
          elevated: true,
          title: record.formattedAmount,
          subtitle: record.purposeLabel,
          trailing: AppBadge(label: badge.label, variant: badge.variant),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _DetailKeyValueRow(
                label: 'Transaction ID',
                value: record.transactionId ?? 'Not assigned yet',
              ),
              if (record.gatewayPaymentId != null)
                _DetailKeyValueRow(
                  label: 'Gateway Payment ID',
                  value: record.gatewayPaymentId!,
                ),
              _DetailKeyValueRow(label: 'Order ID', value: record.orderId),
              if (record.gatewayOrderId != null)
                _DetailKeyValueRow(
                  label: 'Razorpay Order ID',
                  value: record.gatewayOrderId!,
                ),
              _DetailKeyValueRow(label: 'Purpose', value: record.purposeLabel),
              _DetailKeyValueRow(
                label: 'Currency / Gateway',
                value: '${record.currency} · ${record.gateway}',
              ),
              if (record.formattedPaymentMethod != null)
                _DetailKeyValueRow(
                  label: 'Payment Method',
                  value: record.formattedPaymentMethod!,
                ),
              _DetailKeyValueRow(
                label: 'Created At',
                value: ReceiptDocumentBuilder.formatTimestamp(record.createdAt),
              ),
              if (record.verifiedAt != null)
                _DetailKeyValueRow(
                  label: 'Verified At',
                  value: ReceiptDocumentBuilder.formatTimestamp(
                    record.verifiedAt!,
                  ),
                ),
              _DetailKeyValueRow(
                label: 'Status',
                value: '${badge.label} (${record.status.wireValue})',
              ),
              const SizedBox(height: AppSpacing.md),
              if (record.isReceiptEligible)
                PrimaryButton(
                  label: 'View Verified Receipt',
                  icon: Icons.receipt_long_outlined,
                  isExpanded: true,
                  onPressed: () => context.push(
                    UserRoutePaths.teacherPaymentReceiptPath(record.recordId),
                  ),
                )
              else
                const AppStatusBanner(
                  message:
                      'Receipts are generated strictly after backend payment capture confirmation.',
                  icon: Icons.receipt_long_outlined,
                ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        AppCard(
          title: 'Match & Contact Unlock Reference',
          subtitle: record.requirementLabel ?? 'Assigned Tuition Match',
          trailing: AppBadge(
            label: record.isContactUnlocked ? 'Unlocked' : 'Locked',
            variant: record.isContactUnlocked
                ? AppBadgeVariant.success
                : AppBadgeVariant.warning,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _DetailKeyValueRow(label: 'Match ID', value: record.matchId),
              if (record.matchStatus != null)
                _DetailKeyValueRow(
                  label: 'Match Status',
                  value: record.matchStatus!,
                ),
              if (record.unlockedAt != null)
                _DetailKeyValueRow(
                  label: 'Contact Unlocked At',
                  value: ReceiptDocumentBuilder.formatTimestamp(
                    record.unlockedAt!,
                  ),
                ),
              const SizedBox(height: AppSpacing.sm),
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: [
                  SecondaryButton(
                    label: record.isContactUnlocked
                        ? 'View Unlocked Parent Contact'
                        : 'Open Contact Unlock Flow',
                    icon: Icons.lock_open_outlined,
                    onPressed: () => context.push(
                      UserRoutePaths.teacherMatchUnlockPath(record.matchId),
                    ),
                  ),
                  if (!record.isContactUnlocked)
                    AppOutlinedButton(
                      label: 'Check Processing Status',
                      icon: Icons.sync_outlined,
                      onPressed: () => context.push(
                        UserRoutePaths.teacherMatchProcessingPath(
                          record.matchId,
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        RefundStatusCard(record: record),
      ],
    );
  }
}

class _DetailKeyValueRow extends StatelessWidget {
  const _DetailKeyValueRow({
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final themeExt = context.appTheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 140,
            child: Text(
              label,
              style: AppTypography.labelMedium.copyWith(
                color: themeExt.textSecondary,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: AppTypography.bodyMedium.copyWith(
                color: themeExt.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
