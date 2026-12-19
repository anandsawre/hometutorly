import 'package:flutter/material.dart';
import 'package:hometutorly_design_system/hometutorly_design_system.dart';

import '../../application/teacher_unlock_controller.dart';
import '../../domain/teacher_payment_models.dart';
import '../../domain/teacher_unlock_models.dart';

/// Maps a [TeacherPaymentRecord] into semantic badge label and tone.
({String label, AppBadgeVariant variant}) resolvePaymentBadgeStyle(
  TeacherPaymentRecord record,
) {
  if (record.requiresManualReview && !record.isConfirmedSuccessful) {
    return (label: 'Manual Review', variant: AppBadgeVariant.warning);
  }
  return switch (record.status) {
    PaymentOrderStatus.captured => (
        label: 'Successful',
        variant: AppBadgeVariant.success,
      ),
    PaymentOrderStatus.refunded => (
        label: 'Refunded',
        variant: AppBadgeVariant.info,
      ),
    PaymentOrderStatus.partiallyRefunded => (
        label: 'Part. Refunded',
        variant: AppBadgeVariant.info,
      ),
    PaymentOrderStatus.created => (
        label: 'Order Created',
        variant: AppBadgeVariant.info,
      ),
    PaymentOrderStatus.pending || PaymentOrderStatus.authorized => (
        label: 'Verification Pending',
        variant: AppBadgeVariant.warning,
      ),
    PaymentOrderStatus.failed => (
        label: 'Failed',
        variant: AppBadgeVariant.error,
      ),
  };
}

/// Maps [RefundStatusType] to semantic badge variant.
AppBadgeVariant refundBadgeVariant(RefundStatusType status) {
  return switch (status) {
    RefundStatusType.succeeded => AppBadgeVariant.success,
    RefundStatusType.processing ||
    RefundStatusType.requested =>
      AppBadgeVariant.warning,
    RefundStatusType.failed => AppBadgeVariant.error,
    RefundStatusType.none => AppBadgeVariant.info,
  };
}

/// Displays concise status badge for a [TeacherPaymentRecord].
class PaymentStatusBadge extends StatelessWidget {
  /// Creates a [PaymentStatusBadge].
  const PaymentStatusBadge({required this.record, super.key});

  /// Target payment record.
  final TeacherPaymentRecord record;

  @override
  Widget build(BuildContext context) {
    final style = resolvePaymentBadgeStyle(record);
    return AppBadge(label: style.label, variant: style.variant);
  }
}

/// Displays manual-review reconciliation banner for `late_capture`,
/// `second_charge`, or `duplicate_match_charge` flags.
class ManualReviewStatusBanner extends StatelessWidget {
  /// Creates a [ManualReviewStatusBanner].
  const ManualReviewStatusBanner({required this.record, super.key});

  /// Payment record holding manual-review flag.
  final TeacherPaymentRecord record;

  @override
  Widget build(BuildContext context) {
    final details = record.reconciliationReason?.trim().isNotEmpty == true
        ? record.reconciliationReason!.trim()
        : switch (record.reconciliationFlag) {
            ReconciliationFlagType.lateCapture =>
              'A late payment capture was recorded after this order failed or expired. Contact unlock and refund decisions remain on manual admin review.',
            ReconciliationFlagType.secondCharge =>
              'A second distinct payment transaction was detected on an already captured order and flagged for billing reconciliation.',
            ReconciliationFlagType.duplicateMatchCharge =>
              'An additional capture for an already unlocked match was flagged for manual review without creating a duplicate unlock.',
            ReconciliationFlagType.none => '',
          };

    return AppStatusBanner(
      title: 'Manual Review Required',
      message: '${record.reconciliationFlag.displayLabel}: $details',
      variant: AppBadgeVariant.warning,
      icon: Icons.policy_outlined,
    );
  }
}

/// Displays refund status visibility (`requested`, `processing`, `succeeded`,
/// `failed`) and enforces strict `C-01` fail-closed messaging.
class RefundStatusCard extends StatelessWidget {
  /// Creates a [RefundStatusCard].
  const RefundStatusCard({required this.record, super.key});

  /// Payment record whose refund entries are displayed.
  final TeacherPaymentRecord record;

  @override
  Widget build(BuildContext context) {
    final themeExt = context.appTheme;
    final refunds = record.refunds;
    final latest = record.latestRefund;

    return AppCard(
      title: 'Refund Status & Protection',
      subtitle: latest != null
          ? latest.status.displayLabel
          : 'No refund transactions recorded',
      trailing: latest != null
          ? AppBadge(
              label: latest.status.displayLabel,
              variant: refundBadgeVariant(latest.status),
            )
          : const AppBadge(
              label: 'C-01 Guarded',
              variant: AppBadgeVariant.info,
            ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (record.requiresManualReview) ...[
            ManualReviewStatusBanner(record: record),
            const SizedBox(height: AppSpacing.md),
          ],
          if (refunds.isNotEmpty) ...[
            for (final refund in refunds) ...[
              Container(
                padding: const EdgeInsets.all(AppSpacing.md),
                decoration: BoxDecoration(
                  color: themeExt.brandSurface,
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  border: Border.all(color: themeExt.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Refund Amount: ${refund.formattedAmount}',
                            style: AppTypography.titleSmall.copyWith(
                              color: themeExt.textPrimary,
                            ),
                          ),
                        ),
                        AppBadge(
                          label: refund.status.displayLabel,
                          variant: refundBadgeVariant(refund.status),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      'Refund ID: ${refund.gatewayRefundId ?? refund.id}',
                      style: AppTypography.bodySmall.copyWith(
                        color: themeExt.textSecondary,
                      ),
                    ),
                    Text(
                      'Updated: ${ReceiptDocumentBuilder.formatTimestamp(refund.updatedAt)}',
                      style: AppTypography.bodySmall.copyWith(
                        color: themeExt.textSecondary,
                      ),
                    ),
                    if (refund.reason != null) ...[
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        'Reason: ${refund.reason!}',
                        style: AppTypography.bodySmall.copyWith(
                          color: themeExt.textSecondary,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (refund != refunds.last) const SizedBox(height: AppSpacing.sm),
            ],
            const SizedBox(height: AppSpacing.md),
          ],
          const AppStatusBanner(
            title: 'Refund Policy (Fail-Closed · Pending C-01)',
            message:
                'Self-service or automatic refunds are disabled while refund eligibility and window rules (C-01) await formal approval. Only verified refund records appear here.',
            icon: Icons.gavel_outlined,
          ),
        ],
      ),
    );
  }
}

/// Interactive list tile card representing one [TeacherPaymentRecord].
class PaymentRecordTileCard extends StatelessWidget {
  /// Creates a [PaymentRecordTileCard].
  const PaymentRecordTileCard({
    required this.record,
    required this.onTap,
    super.key,
    this.trailingAction,
  });

  /// Payment entry to render.
  final TeacherPaymentRecord record;

  /// Callback when card is tapped (navigates to payment details).
  final VoidCallback onTap;

  /// Optional quick secondary button (e.g., View Receipt).
  final Widget? trailingAction;

  @override
  Widget build(BuildContext context) {
    final themeExt = context.appTheme;
    final badge = resolvePaymentBadgeStyle(record);

    return AppCard(
      onTap: onTap,
      title: record.purposeLabel,
      subtitle: record.requirementLabel ?? 'Match ID: ${record.matchId}',
      trailing: AppBadge(label: badge.label, variant: badge.variant),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  record.formattedAmount,
                  style: AppTypography.headlineSmall.copyWith(
                    color: AppColors.primary,
                  ),
                ),
              ),
              Text(
                ReceiptDocumentBuilder.formatTimestamp(record.createdAt),
                style: AppTypography.bodySmall.copyWith(
                  color: themeExt.textSecondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Reference: ${record.primaryReferenceLabel}',
            style: AppTypography.bodySmall.copyWith(
              color: themeExt.textSecondary,
            ),
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xs,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              if (record.formattedPaymentMethod != null)
                AppBadge(
                  label: record.formattedPaymentMethod!,
                ),
              if (record.requiresManualReview)
                AppBadge(
                  label: record.reconciliationFlag.displayLabel,
                  variant: AppBadgeVariant.warning,
                ),
              if (record.latestRefund != null)
                AppBadge(
                  label: record.latestRefund!.status.displayLabel,
                  variant: refundBadgeVariant(record.latestRefund!.status),
                ),
              if (record.isReceiptEligible)
                const AppBadge(
                  label: 'Receipt Ready',
                  variant: AppBadgeVariant.success,
                ),
            ],
          ),
          if (trailingAction != null) ...[
            const SizedBox(height: AppSpacing.md),
            trailingAction!,
          ],
        ],
      ),
    );
  }
}

/// Visualizes the 7 server-authoritative Razorpay payment verification phases.
class PaymentProcessingTimelineCard extends StatelessWidget {
  /// Creates a [PaymentProcessingTimelineCard].
  const PaymentProcessingTimelineCard({
    required this.state,
    super.key,
  });

  /// Active orchestration state from [TeacherUnlockController].
  final TeacherUnlockState state;

  @override
  Widget build(BuildContext context) {
    final themeExt = context.appTheme;
    final phase = state.phase;
    final steps = _buildProcessingSteps(state);

    return AppCard(
      elevated: true,
      title: 'Payment Processing Status',
      subtitle: _headlineSubtitle(phase),
      trailing: AppBadge(
        label: _badgeLabel(phase),
        variant: _badgeVariant(phase),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < steps.length; i++) ...[
            _ProcessingStepRow(step: steps[i]),
            if (i != steps.length - 1) const SizedBox(height: AppSpacing.sm),
          ],
          if (state.statusMessage != null) ...[
            const SizedBox(height: AppSpacing.md),
            AppStatusBanner(
              message: state.statusMessage!,
              variant: phase == TeacherUnlockPhase.unlocked
                  ? AppBadgeVariant.success
                  : AppBadgeVariant.info,
            ),
          ],
          if (state.errorMessage != null) ...[
            const SizedBox(height: AppSpacing.md),
            AppStatusBanner(
              title: phase == TeacherUnlockPhase.manualReviewRequired
                  ? 'Manual Review Hold'
                  : 'Payment Status Notice',
              message: state.errorMessage!,
              variant: phase == TeacherUnlockPhase.pendingReconciliation ||
                      phase == TeacherUnlockPhase.manualReviewRequired
                  ? AppBadgeVariant.warning
                  : AppBadgeVariant.error,
            ),
          ],
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Security guarantee: Frontend checkout completion alone never unlocks contacts. Only server-verified Razorpay capture and backend webhook/reconciliation unlock parent contact details.',
            style: AppTypography.bodySmall.copyWith(
              color: themeExt.textTertiary,
            ),
          ),
        ],
      ),
    );
  }

  static String _headlineSubtitle(TeacherUnlockPhase phase) {
    return switch (phase) {
      TeacherUnlockPhase.creatingOrder => 'Creating payment order on server...',
      TeacherUnlockPhase.orderReadyForCheckout =>
        'Order created and awaiting Razorpay checkout',
      TeacherUnlockPhase.checkoutInProgress => 'Opening Razorpay checkout...',
      TeacherUnlockPhase.verifyingPayment =>
        'Running server-side Razorpay verification...',
      TeacherUnlockPhase.pendingReconciliation =>
        'Payment verification pending webhook confirmation',
      TeacherUnlockPhase.manualReviewRequired =>
        'Held in manual review reconciliation',
      TeacherUnlockPhase.paymentFailed => 'Payment failed or expired',
      TeacherUnlockPhase.paymentCancelled =>
        'Checkout closed prior to completion',
      TeacherUnlockPhase.unlocked =>
        'Payment verified and contact unlocked by backend',
      TeacherUnlockPhase.blockedUnauthorized =>
        'Authorization or verification check failed',
      TeacherUnlockPhase.error => 'Verification error encountered',
      TeacherUnlockPhase.loading ||
      TeacherUnlockPhase.readyToUnlock =>
        'Ready to initiate server-priced checkout',
    };
  }

  static String _badgeLabel(TeacherUnlockPhase phase) {
    return switch (phase) {
      TeacherUnlockPhase.creatingOrder => 'Creating Order',
      TeacherUnlockPhase.orderReadyForCheckout => 'Order Ready',
      TeacherUnlockPhase.checkoutInProgress => 'Checkout Open',
      TeacherUnlockPhase.verifyingPayment => 'Verifying',
      TeacherUnlockPhase.pendingReconciliation => 'Verification Pending',
      TeacherUnlockPhase.manualReviewRequired => 'Manual Review',
      TeacherUnlockPhase.paymentFailed => 'Payment Failed',
      TeacherUnlockPhase.paymentCancelled => 'Cancelled',
      TeacherUnlockPhase.unlocked => 'Payment Successful',
      TeacherUnlockPhase.blockedUnauthorized => 'Blocked',
      TeacherUnlockPhase.error => 'Error',
      TeacherUnlockPhase.loading || TeacherUnlockPhase.readyToUnlock => 'Ready',
    };
  }

  static AppBadgeVariant _badgeVariant(TeacherUnlockPhase phase) {
    return switch (phase) {
      TeacherUnlockPhase.unlocked => AppBadgeVariant.success,
      TeacherUnlockPhase.creatingOrder ||
      TeacherUnlockPhase.orderReadyForCheckout ||
      TeacherUnlockPhase.checkoutInProgress =>
        AppBadgeVariant.info,
      TeacherUnlockPhase.verifyingPayment ||
      TeacherUnlockPhase.pendingReconciliation ||
      TeacherUnlockPhase.manualReviewRequired =>
        AppBadgeVariant.warning,
      TeacherUnlockPhase.paymentFailed ||
      TeacherUnlockPhase.paymentCancelled ||
      TeacherUnlockPhase.blockedUnauthorized ||
      TeacherUnlockPhase.error =>
        AppBadgeVariant.error,
      TeacherUnlockPhase.loading ||
      TeacherUnlockPhase.readyToUnlock =>
        AppBadgeVariant.brand,
    };
  }

  static List<_StepVisual> _buildProcessingSteps(TeacherUnlockState state) {
    final phase = state.phase;
    final hasOrder = state.activeOrder != null;

    final orderState = switch (phase) {
      TeacherUnlockPhase.creatingOrder => _StepProgress.active,
      TeacherUnlockPhase.orderReadyForCheckout ||
      TeacherUnlockPhase.checkoutInProgress ||
      TeacherUnlockPhase.verifyingPayment ||
      TeacherUnlockPhase.pendingReconciliation ||
      TeacherUnlockPhase.manualReviewRequired ||
      TeacherUnlockPhase.paymentFailed ||
      TeacherUnlockPhase.unlocked =>
        hasOrder ? _StepProgress.completed : _StepProgress.pending,
      _ => hasOrder ? _StepProgress.completed : _StepProgress.pending,
    };

    final checkoutState = switch (phase) {
      TeacherUnlockPhase.checkoutInProgress => _StepProgress.active,
      TeacherUnlockPhase.verifyingPayment ||
      TeacherUnlockPhase.pendingReconciliation ||
      TeacherUnlockPhase.manualReviewRequired ||
      TeacherUnlockPhase.unlocked =>
        _StepProgress.completed,
      TeacherUnlockPhase.paymentFailed ||
      TeacherUnlockPhase.paymentCancelled =>
        _StepProgress.failed,
      _ => _StepProgress.pending,
    };

    final verifyState = switch (phase) {
      TeacherUnlockPhase.verifyingPayment => _StepProgress.active,
      TeacherUnlockPhase.pendingReconciliation => _StepProgress.warning,
      TeacherUnlockPhase.manualReviewRequired => _StepProgress.warning,
      TeacherUnlockPhase.unlocked => _StepProgress.completed,
      TeacherUnlockPhase.paymentFailed => _StepProgress.failed,
      _ => _StepProgress.pending,
    };

    final unlockOutcomeState = switch (phase) {
      TeacherUnlockPhase.unlocked => _StepProgress.completed,
      TeacherUnlockPhase.pendingReconciliation ||
      TeacherUnlockPhase.manualReviewRequired =>
        _StepProgress.warning,
      TeacherUnlockPhase.paymentFailed => _StepProgress.failed,
      _ => _StepProgress.pending,
    };

    return <_StepVisual>[
      _StepVisual(
        title: 'Creating payment order',
        subtitle: state.activeOrder != null
            ? 'Server order ${state.activeOrder!.orderId} (${state.activeOrder!.formattedAmount})'
            : 'Fetching server-authoritative fee via create-payment-order',
        progress: orderState,
      ),
      _StepVisual(
        title: 'Opening Razorpay checkout',
        subtitle: state.activeOrder?.gatewayOrderId != null
            ? 'Gateway order ${state.activeOrder!.gatewayOrderId}'
            : 'Launching Razorpay standard checkout session',
        progress: checkoutState,
      ),
      _StepVisual(
        title: 'Payment processing & verification',
        subtitle: phase == TeacherUnlockPhase.pendingReconciliation
            ? 'Payment verification pending delayed webhook/gateway capture'
            : 'Confirming payment status via backend verify-payment',
        progress: verifyState,
      ),
      _StepVisual(
        title: phase == TeacherUnlockPhase.unlocked
            ? 'Payment successful'
            : phase == TeacherUnlockPhase.paymentFailed
                ? 'Payment failed'
                : phase == TeacherUnlockPhase.pendingReconciliation
                    ? 'Payment verification pending'
                    : 'Backend unlock confirmation',
        subtitle: phase == TeacherUnlockPhase.unlocked
            ? 'Webhook & server unlock confirmed; contact details ready'
            : phase == TeacherUnlockPhase.pendingReconciliation
                ? 'Waiting for authoritative backend capture before unlock'
                : 'Awaiting server confirmation before revealing Parent contact',
        progress: unlockOutcomeState,
      ),
    ];
  }
}

enum _StepProgress { pending, active, completed, warning, failed }

class _StepVisual {
  const _StepVisual({
    required this.title,
    required this.subtitle,
    required this.progress,
  });

  final String title;
  final String subtitle;
  final _StepProgress progress;
}

class _ProcessingStepRow extends StatelessWidget {
  const _ProcessingStepRow({required this.step});

  final _StepVisual step;

  @override
  Widget build(BuildContext context) {
    final themeExt = context.appTheme;
    final (icon, color) = switch (step.progress) {
      _StepProgress.completed => (Icons.check_circle, themeExt.success),
      _StepProgress.active => (Icons.sync, AppColors.primary),
      _StepProgress.warning => (Icons.hourglass_top, themeExt.warning),
      _StepProgress.failed => (Icons.cancel, themeExt.error),
      _StepProgress.pending => (
          Icons.radio_button_unchecked,
          themeExt.textTertiary,
        ),
    };

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 2),
          child: Icon(icon, size: 20, color: color),
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                step.title,
                style: AppTypography.titleSmall.copyWith(
                  color: themeExt.textPrimary,
                ),
              ),
              Text(
                step.subtitle,
                style: AppTypography.bodySmall.copyWith(
                  color: themeExt.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
