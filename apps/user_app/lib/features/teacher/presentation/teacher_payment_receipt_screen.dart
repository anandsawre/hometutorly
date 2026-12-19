import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hometutorly_core/hometutorly_core.dart';
import 'package:hometutorly_design_system/hometutorly_design_system.dart';
import 'package:hometutorly_routing/hometutorly_routing.dart';

import '../../../app/router/user_router.dart';
import '../../../shared/widgets/user_shell_scaffold.dart';
import '../application/teacher_payment_providers.dart';
import '../data/payment_receipt_actions_service.dart';
import '../domain/teacher_payment_models.dart';
import '../domain/teacher_unlock_models.dart';
import 'widgets/payment_status_components.dart';

/// Screen E — Verified Teacher Payment Receipt screen
/// (`/teacher/payments/:paymentId/receipt`).
///
/// Enforces fail-closed validation: receipts, Share, Print, and PDF downloads
/// are rendered strictly for payments confirmed by backend capture/webhook.
class TeacherPaymentReceiptScreen extends ConsumerStatefulWidget {
  /// Creates a [TeacherPaymentReceiptScreen].
  const TeacherPaymentReceiptScreen({
    required this.paymentId,
    super.key,
  });

  /// Target transaction or order identifier.
  final String paymentId;

  @override
  ConsumerState<TeacherPaymentReceiptScreen> createState() =>
      _TeacherPaymentReceiptScreenState();
}

class _TeacherPaymentReceiptScreenState
    extends ConsumerState<TeacherPaymentReceiptScreen> {
  bool _isActing = false;
  String? _actionMessage;
  bool _isErrorAction = false;

  Future<void> _runReceiptAction(
    Future<ReceiptActionOutcome> Function() action,
  ) async {
    if (_isActing) return;
    setState(() {
      _isActing = true;
      _actionMessage = null;
      _isErrorAction = false;
    });

    try {
      final outcome = await action();
      if (!mounted) return;
      setState(() {
        _isActing = false;
        _actionMessage = outcome.message;
        _isErrorAction = false;
      });
    } on PaymentApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _isActing = false;
        _actionMessage = error.message;
        _isErrorAction = true;
      });
    } on Object {
      if (!mounted) return;
      setState(() {
        _isActing = false;
        _actionMessage = 'Unable to complete receipt export right now.';
        _isErrorAction = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final detailAsync =
        ref.watch(teacherPaymentDetailProvider(widget.paymentId));

    return UserShellScaffold(
      title: 'Payment Receipt',
      roleLabel: 'Teacher',
      activeRoutePath: UserRoutePaths.teacherPayments,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            alignment: WrapAlignment.spaceBetween,
            children: [
              AppOutlinedButton(
                label: 'Payment Details',
                icon: Icons.arrow_back_outlined,
                onPressed: () {
                  if (context.canPop()) {
                    context.pop();
                  } else {
                    context.go(
                      UserRoutePaths.teacherPaymentDetailPath(widget.paymentId),
                    );
                  }
                },
              ),
              AppOutlinedButton(
                label: 'Payment History',
                icon: Icons.history_outlined,
                onPressed: () =>
                    context.go(UserRoutePaths.teacherPaymentHistory),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          detailAsync.when(
            loading: () => const Padding(
              padding: EdgeInsets.symmetric(vertical: AppSpacing.xxl),
              child: AppLoader(message: 'Verifying payment receipt status...'),
            ),
            error: (error, _) {
              if (error is ConfigurationException) {
                return AppCard(
                  title: 'Receipt Service Unavailable',
                  subtitle: 'Connect Supabase to verify payment receipts',
                  child: Text(error.message, style: AppTypography.bodySmall),
                );
              }
              return AppErrorState(
                title: 'Receipt Unavailable',
                message: error is PaymentApiException
                    ? error.message
                    : 'Unable to load payment receipt right now.',
                retryLabel: 'Back to Payments',
                onRetry: () => context.go(UserRoutePaths.teacherPayments),
              );
            },
            data: (record) => _buildReceiptContent(context, record),
          ),
        ],
      ),
    );
  }

  Widget _buildReceiptContent(
    BuildContext context,
    TeacherPaymentRecord record,
  ) {
    if (!record.isReceiptEligible) {
      return AppCard(
        title: 'Receipt Not Available',
        subtitle: 'Backend payment confirmation required',
        trailing: const AppBadge(
          label: 'Unconfirmed',
          variant: AppBadgeVariant.warning,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const AppStatusBanner(
              title: 'Verification Required',
              message:
                  'Home Tutorly only issues official receipts for payments confirmed by backend verification and webhook capture. Pending, failed, or manual-review orders cannot generate receipts.',
              variant: AppBadgeVariant.warning,
              icon: Icons.verified_user_outlined,
            ),
            const SizedBox(height: AppSpacing.lg),
            PrimaryButton(
              label: 'View Payment Details',
              icon: Icons.info_outline,
              isExpanded: true,
              onPressed: () => context.go(
                UserRoutePaths.teacherPaymentDetailPath(record.recordId),
              ),
            ),
          ],
        ),
      );
    }

    final actions = ref.read(paymentReceiptActionsProvider);
    final themeExt = context.appTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppCard(
          elevated: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                spacing: AppSpacing.md,
                runSpacing: AppSpacing.sm,
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  const AppBrandMark(
                    subtitle: 'Verified Payment Receipt',
                  ),
                  AppBadge(
                    label: 'Verified · ${record.status.wireValue}',
                    variant: AppBadgeVariant.success,
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),
              Container(
                padding: const EdgeInsets.all(AppSpacing.md),
                decoration: BoxDecoration(
                  color: themeExt.brandSurface,
                  borderRadius: BorderRadius.circular(AppRadius.md),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Amount Paid',
                      style: AppTypography.labelMedium.copyWith(
                        color: themeExt.textSecondary,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xxs),
                    Text(
                      '${record.formattedAmount} (${record.currency})',
                      style: AppTypography.headlineMedium.copyWith(
                        color: AppColors.primary,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      record.purposeLabel,
                      style: AppTypography.bodyMedium.copyWith(
                        color: themeExt.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              _ReceiptLine(
                label: 'Receipt Reference',
                value: record.receiptReference,
              ),
              _ReceiptLine(
                label: 'Transaction ID',
                value: record.gatewayPaymentId ??
                    record.transactionId ??
                    'Confirmed',
              ),
              if (record.gatewayPaymentId != null &&
                  record.transactionId != null)
                _ReceiptLine(
                  label: 'Ledger TX UUID',
                  value: record.transactionId!,
                ),
              _ReceiptLine(label: 'Order ID', value: record.orderId),
              if (record.gatewayOrderId != null)
                _ReceiptLine(
                  label: 'Razorpay Order ID',
                  value: record.gatewayOrderId!,
                ),
              _ReceiptLine(
                label: 'Payment Date',
                value: ReceiptDocumentBuilder.formatTimestamp(
                  record.verifiedAt ?? record.createdAt,
                ),
              ),
              if (record.verifiedAt != null)
                _ReceiptLine(
                  label: 'Verified Timestamp',
                  value: ReceiptDocumentBuilder.formatTimestamp(
                    record.verifiedAt!,
                  ),
                ),
              _ReceiptLine(
                label: 'Payment Purpose',
                value: record.purposeLabel,
              ),
              if (record.formattedPaymentMethod != null)
                _ReceiptLine(
                  label: 'Payment Method',
                  value: record.formattedPaymentMethod!,
                ),
              _ReceiptLine(label: 'Match Reference', value: record.matchId),
              if (record.requirementLabel != null)
                _ReceiptLine(
                  label: 'Tuition Scope',
                  value: record.requirementLabel!,
                ),
              if (record.latestRefund != null)
                _ReceiptLine(
                  label: 'Refund Status',
                  value:
                      '${record.latestRefund!.status.displayLabel} (${record.latestRefund!.formattedAmount})',
                ),
              const Divider(height: AppSpacing.xl),
              Text(
                'Issued automatically from server-verified payment capture records. No client-side modifications permitted.',
                style: AppTypography.bodySmall.copyWith(
                  color: themeExt.textTertiary,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        if (_actionMessage != null) ...[
          AppStatusBanner(
            message: _actionMessage!,
            variant: _isErrorAction
                ? AppBadgeVariant.error
                : AppBadgeVariant.success,
          ),
          const SizedBox(height: AppSpacing.md),
        ],
        AppCard(
          title: 'Receipt Actions',
          subtitle: 'Export or share your verified payment receipt',
          child: Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              PrimaryButton(
                label: 'Save PDF',
                icon: Icons.picture_as_pdf_outlined,
                isLoading: _isActing,
                onPressed: _isActing
                    ? null
                    : () => _runReceiptAction(
                          () => actions.savePdfReceipt(record),
                        ),
              ),
              SecondaryButton(
                label: 'Share Receipt',
                icon: Icons.share_outlined,
                onPressed: _isActing
                    ? null
                    : () => _runReceiptAction(
                          () => actions.shareReceipt(record),
                        ),
              ),
              AppOutlinedButton(
                label: 'Print Receipt',
                icon: Icons.print_outlined,
                onPressed: _isActing
                    ? null
                    : () => _runReceiptAction(
                          () => actions.printReceipt(record),
                        ),
              ),
            ],
          ),
        ),
        if (record.latestRefund != null || record.requiresManualReview) ...[
          const SizedBox(height: AppSpacing.lg),
          RefundStatusCard(record: record),
        ],
      ],
    );
  }
}

class _ReceiptLine extends StatelessWidget {
  const _ReceiptLine({required this.label, required this.value});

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
            width: 148,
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
