import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:hometutorly_design_system/hometutorly_design_system.dart';

import '../../../app/router/user_router.dart';
import '../../authentication/presentation/widgets/home_tutorly_entry_components.dart';
import '../../authentication/presentation/widgets/phase_2_auth_payment_components.dart';
import '../../teacher/domain/teacher_unlock_models.dart';

/// Backend-verified transaction snapshot required before
/// [PaymentSuccessScreen] may display a success confirmation.
@immutable
class VerifiedPaymentRecord {
  /// Creates a [VerifiedPaymentRecord].
  const VerifiedPaymentRecord({
    required this.purpose,
    required this.amountMinor,
    required this.paymentId,
    required this.verifiedAt,
    required this.status,
  });

  /// Human-readable payment purpose returned by the server.
  final String purpose;

  /// Server-verified captured amount in minor units (paise).
  final int amountMinor;

  /// Gateway payment identifier (e.g. `pay_...`) returned by the backend.
  final String paymentId;

  /// Server-verified capture timestamp.
  final DateTime verifiedAt;

  /// Authoritative payment status from the backend.
  final PaymentOrderStatus status;

  /// Returns `true` strictly when the payment is backend-confirmed captured
  /// with non-empty transaction identity and a positive amount.
  bool get isCapturedVerified =>
      status == PaymentOrderStatus.captured &&
      paymentId.trim().isNotEmpty &&
      amountMinor > 0;
}

/// Phase 2 Screen 4 — Payment Success (`Reference Image 08`).
///
/// Strictly enforces backend verification before displaying success:
/// - Renders **"Payment Successful!"** and real transaction details **only**
///   when [record] is non-null and [VerifiedPaymentRecord.isCapturedVerified]
///   is `true`.
/// - When [record] is missing, pending, failed, or cancelled, renders a
///   truthful non-success status state with zero fabricated IDs or timestamps.
class PaymentSuccessScreen extends StatelessWidget {
  /// Creates a [PaymentSuccessScreen].
  const PaymentSuccessScreen({
    super.key,
    this.record,
    this.isCancelled = false,
  });

  /// Authoritative backend-verified payment record, if available.
  final VerifiedPaymentRecord? record;

  /// Whether the user cancelled checkout before server confirmation.
  final bool isCancelled;

  @override
  Widget build(BuildContext context) {
    final verifiedRecord = record;
    final showSuccess =
        verifiedRecord != null && verifiedRecord.isCapturedVerified;

    return Scaffold(
      backgroundColor: Colors.white,
      body: Stack(
        children: [
          const Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: 220,
            child: EntryTopWaveBackdrop(),
          ),
          const Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: EntryBottomCornerWave(height: 54),
          ),
          SafeArea(
            child: Column(
              children: [
                Phase2BrandAppBar(
                  onBack: () => context.go(UserRoutePaths.parentHome),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.lg,
                      AppSpacing.xs,
                      AppSpacing.lg,
                      AppSpacing.xl,
                    ),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 460),
                        child: showSuccess
                            ? _VerifiedSuccessContent(record: verifiedRecord)
                            : _NonSuccessContent(
                                record: verifiedRecord,
                                isCancelled: isCancelled,
                              ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _VerifiedSuccessContent extends StatelessWidget {
  const _VerifiedSuccessContent({required this.record});

  final VerifiedPaymentRecord record;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Center(child: PaymentSuccessSeal(size: 92)),
        const SizedBox(height: 2),
        RichText(
          textAlign: TextAlign.center,
          text: TextSpan(
            style: AppTypography.headlineMedium.copyWith(
              fontWeight: FontWeight.w800,
              letterSpacing: -0.5,
            ),
            children: const [
              TextSpan(
                text: 'Payment ',
                style: TextStyle(color: AppColors.navy),
              ),
              TextSpan(
                text: 'Successful!',
                style: TextStyle(color: Color(0xFF16A34A)),
              ),
            ],
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Your payment has been verified securely by our server.',
          textAlign: TextAlign.center,
          style: AppTypography.bodySmall.copyWith(
            color: const Color(0xFF475569),
            height: 1.35,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        _TransactionDetailsCard(record: record),
        const SizedBox(height: AppSpacing.sm + 2),
        const _WhatsNextCard(),
        const SizedBox(height: AppSpacing.md),
        EntryPillButton(
          label: 'View My Requirements',
          onPressed: () => context.go(UserRoutePaths.parentRequirements),
        ),
        const SizedBox(height: AppSpacing.xs + 2),
        OutlinedButton.icon(
          onPressed: () => context.go(UserRoutePaths.parentFindTeachers),
          style: OutlinedButton.styleFrom(
            foregroundColor: AppColors.navy,
            minimumSize: const Size.fromHeight(50),
            side: const BorderSide(color: AppColors.primary, width: 1.3),
            shape: const StadiumBorder(),
            textStyle: AppTypography.labelLarge.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          icon: const Icon(
            Icons.search_rounded,
            color: AppColors.primary,
            size: 20,
          ),
          label: const Text('Explore Tutors'),
        ),
      ],
    );
  }
}

class _TransactionDetailsCard extends StatelessWidget {
  const _TransactionDetailsCard({required this.record});

  final VerifiedPaymentRecord record;

  @override
  Widget build(BuildContext context) {
    final amountText = formatInrFromMinorUnits(record.amountMinor);
    final timestampText = _formatTimestamp(record.verifiedAt);

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFF1E4EA)),
        boxShadow: [
          BoxShadow(
            color: AppColors.navy.withValues(alpha: 0.05),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: const Color(0xFFFFEEF4),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.receipt_long_rounded,
                  color: AppColors.primary,
                  size: 18,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  'Transaction Details',
                  style: AppTypography.titleSmall.copyWith(
                    color: AppColors.navy,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFDCFCE7),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.check_circle_rounded,
                      color: Color(0xFF15803D),
                      size: 14,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      'Paid',
                      style: AppTypography.labelSmall.copyWith(
                        color: const Color(0xFF15803D),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const Divider(height: AppSpacing.lg, color: Color(0xFFF1F5F9)),
          _DetailRow(label: 'Purpose', value: record.purpose),
          const Divider(height: AppSpacing.md, color: Color(0xFFF8FAFC)),
          _DetailRow(label: 'Amount Paid', value: amountText, emphasize: true),
          const Divider(height: AppSpacing.md, color: Color(0xFFF8FAFC)),
          _DetailRow(label: 'Payment ID', value: record.paymentId),
          const Divider(height: AppSpacing.md, color: Color(0xFFF8FAFC)),
          _DetailRow(label: 'Date & Time', value: timestampText),
        ],
      ),
    );
  }

  static String _formatTimestamp(DateTime dt) {
    final local = dt.toLocal();
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    final hour24 = local.hour;
    final period = hour24 >= 12 ? 'PM' : 'AM';
    final hour12 = hour24 % 12 == 0 ? 12 : hour24 % 12;
    final minute = local.minute.toString().padLeft(2, '0');
    return '${local.day} ${months[local.month - 1]} ${local.year}, '
        '$hour12:$minute $period';
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.label,
    required this.value,
    this.emphasize = false,
  });

  final String label;
  final String value;
  final bool emphasize;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: AppTypography.bodySmall.copyWith(
            color: const Color(0xFF64748B),
          ),
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: AppTypography.bodySmall.copyWith(
              color: AppColors.navy,
              fontWeight: emphasize ? FontWeight.w800 : FontWeight.w600,
              fontSize: emphasize ? 14 : 13,
            ),
          ),
        ),
      ],
    );
  }
}

class _WhatsNextCard extends StatelessWidget {
  const _WhatsNextCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: const Color(0xFFF0FDF4),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFDCFCE7)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.rocket_launch_rounded,
                color: Color(0xFF16A34A),
                size: 24,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "What's Next?",
                      style: AppTypography.titleSmall.copyWith(
                        color: const Color(0xFF15803D),
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      "We'll notify you as suitable tutors are matched for "
                      'your requirement.',
                      style: AppTypography.bodySmall.copyWith(
                        color: const Color(0xFF334155),
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          const _NextStepRow(
            step: '1',
            icon: Icons.search_rounded,
            text: 'View matched tutors',
          ),
          const SizedBox(height: 6),
          const _NextStepRow(
            step: '2',
            icon: Icons.chat_bubble_outline_rounded,
            text: 'Chat & discuss details',
          ),
          const SizedBox(height: 6),
          const _NextStepRow(
            step: '3',
            icon: Icons.person_outline_rounded,
            text: 'Review verified tutor profiles',
          ),
        ],
      ),
    );
  }
}

class _NextStepRow extends StatelessWidget {
  const _NextStepRow({
    required this.step,
    required this.icon,
    required this.text,
  });

  final String step;
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(icon, color: AppColors.primary, size: 18),
          const SizedBox(width: AppSpacing.sm),
          Container(
            width: 22,
            height: 22,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              color: Color(0xFFFFEEF4),
              shape: BoxShape.circle,
            ),
            child: Text(
              step,
              style: AppTypography.labelSmall.copyWith(
                color: AppColors.primary,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              text,
              style: AppTypography.bodySmall.copyWith(
                color: AppColors.navy,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _NonSuccessContent extends StatelessWidget {
  const _NonSuccessContent({
    required this.record,
    required this.isCancelled,
  });

  final VerifiedPaymentRecord? record;
  final bool isCancelled;

  @override
  Widget build(BuildContext context) {
    final isPending = record != null &&
        (record!.status == PaymentOrderStatus.pending ||
            record!.status == PaymentOrderStatus.authorized ||
            record!.status == PaymentOrderStatus.created);
    final isFailed =
        record != null && record!.status == PaymentOrderStatus.failed;

    final IconData icon;
    final Color accentColor;
    final Color badgeBg;
    final String heading;
    final String message;

    if (isCancelled) {
      icon = Icons.cancel_outlined;
      accentColor = const Color(0xFF475569);
      badgeBg = const Color(0xFFF1F5F9);
      heading = 'Checkout Cancelled';
      message =
          'No payment was completed. You can return to your requirements or '
          'try again later.';
    } else if (isPending) {
      icon = Icons.hourglass_top_rounded;
      accentColor = const Color(0xFFB45309);
      badgeBg = const Color(0xFFFEF3C7);
      heading = 'Verification Pending';
      message =
          'Your payment is awaiting authoritative server confirmation. Please '
          'do not pay again while verification is in progress.';
    } else if (isFailed) {
      icon = Icons.error_outline_rounded;
      accentColor = const Color(0xFFDC2626);
      badgeBg = const Color(0xFFFEE2E2);
      heading = 'Payment Failed';
      message =
          'The server did not confirm a captured payment for this transaction. '
          'No charge was applied to your account.';
    } else {
      icon = Icons.verified_user_outlined;
      accentColor = AppColors.primary;
      badgeBg = AppColors.surface;
      heading = 'Verification Required';
      message =
          'A backend-confirmed payment record is required before a payment '
          'receipt can be displayed here.';
    }

    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 84,
              height: 84,
              decoration: BoxDecoration(
                color: badgeBg,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: accentColor, size: 42),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          Text(
            heading,
            textAlign: TextAlign.center,
            style: AppTypography.headlineSmall.copyWith(
              color: AppColors.navy,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            message,
            textAlign: TextAlign.center,
            style: AppTypography.bodyMedium.copyWith(
              color: const Color(0xFF475569),
              height: 1.45,
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          EntryPillButton(
            label: 'Back to Parent Home',
            onPressed: () => context.go(UserRoutePaths.parentHome),
          ),
          const SizedBox(height: AppSpacing.sm),
          OutlinedButton(
            onPressed: () => context.go(UserRoutePaths.parentRequirements),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.navy,
              minimumSize: const Size.fromHeight(50),
              side: const BorderSide(color: Color(0xFFCBD5E1)),
              shape: const StadiumBorder(),
              textStyle: AppTypography.labelLarge.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            child: const Text('View My Requirements'),
          ),
        ],
      ),
    );
  }
}
