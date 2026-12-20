import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:hometutorly_design_system/hometutorly_design_system.dart';

import '../../../app/router/user_router.dart';
import '../../authentication/presentation/widgets/home_tutorly_entry_components.dart';
import '../../authentication/presentation/widgets/phase_2_auth_payment_components.dart';
import '../../teacher/domain/teacher_unlock_models.dart';

/// Phase 2 Screen 3 — Secure Checkout (`Reference Image 07`).
///
/// Strictly preserves the frozen V1.6.3 business rules:
/// - **NEVER** hardcodes ₹49 or invents a Parent registration/posting fee.
/// - Displays the authoritative backend amount ONLY when a real server-created
///   [PaymentOrderSummary] is supplied.
/// - When no payment order is supplied (the default Parent state because
///   registration and posting tuition requirements are FREE), renders a clear
///   fail-closed notice confirming no payment is required.
class ParentPaymentScreen extends StatelessWidget {
  /// Creates a [ParentPaymentScreen].
  const ParentPaymentScreen({
    super.key,
    this.order,
    this.purposeTitle,
    this.purposeSubtitle,
    this.onProceedToPay,
    this.isProcessing = false,
    this.errorMessage,
  });

  /// Authoritative server-created payment order summary, when applicable.
  final PaymentOrderSummary? order;

  /// Optional human-readable title overriding the derived purpose label.
  final String? purposeTitle;

  /// Optional human-readable subtitle describing the payment purpose.
  final String? purposeSubtitle;

  /// Optional callback invoked when the user confirms checkout for a valid
  /// backend-supplied [order].
  final VoidCallback? onProceedToPay;

  /// Whether checkout initiation is currently in progress.
  final bool isProcessing;

  /// Optional backend error message to surface cleanly.
  final String? errorMessage;

  @override
  Widget build(BuildContext context) {
    final activeOrder = order;
    final hasValidServerOrder =
        activeOrder != null && activeOrder.amountMinor > 0;
    final formattedAmount = hasValidServerOrder
        ? formatInrFromMinorUnits(activeOrder.amountMinor)
        : null;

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
                  onBack: () {
                    if (context.canPop()) {
                      context.pop();
                    } else {
                      context.go(UserRoutePaths.parentHome);
                    }
                  },
                ),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.lg,
                      AppSpacing.sm,
                      AppSpacing.lg,
                      AppSpacing.xl,
                    ),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 460),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _CheckoutHeader(hasValidOrder: hasValidServerOrder),
                            const SizedBox(height: AppSpacing.md),
                            if (errorMessage != null &&
                                errorMessage!.trim().isNotEmpty) ...[
                              _StatusCallout(
                                icon: Icons.error_outline_rounded,
                                backgroundColor: const Color(0xFFFEF2F2),
                                borderColor: const Color(0xFFFECACA),
                                iconColor: const Color(0xFFDC2626),
                                title: 'Unable to Proceed',
                                message: errorMessage!.trim(),
                              ),
                              const SizedBox(height: AppSpacing.md),
                            ],
                            if (hasValidServerOrder) ...[
                              _OrderSummaryCard(
                                title: purposeTitle ??
                                    _humanPurposeTitle(activeOrder.purpose),
                                subtitle: purposeSubtitle ??
                                    'Server-verified payable amount',
                                amountText: formattedAmount!,
                              ),
                              const SizedBox(height: AppSpacing.md),
                              const _SecureGatewayInfoCard(),
                              const SizedBox(height: AppSpacing.md),
                              const _TrustStrip(),
                              const SizedBox(height: AppSpacing.md),
                              _PayableAmountCard(
                                amountText: formattedAmount,
                                currency: activeOrder.currency,
                                orderId: activeOrder.gatewayOrderId ??
                                    activeOrder.orderId,
                              ),
                              const SizedBox(height: AppSpacing.lg),
                              EntryPillButton(
                                label: isProcessing
                                    ? 'Processing...'
                                    : 'Pay $formattedAmount Securely',
                                trailingIcon: Icons.lock_rounded,
                                onPressed:
                                    (isProcessing || onProceedToPay == null)
                                        ? null
                                        : onProceedToPay,
                              ),
                            ] else ...[
                              const _FreeParentNoticeCard(),
                              const SizedBox(height: AppSpacing.md),
                              const _TrustStrip(),
                              const SizedBox(height: AppSpacing.lg),
                              EntryPillButton(
                                label: 'Go to My Requirements',
                                onPressed: () => context.go(
                                  UserRoutePaths.parentRequirements,
                                ),
                              ),
                              const SizedBox(height: AppSpacing.sm),
                              OutlinedButton.icon(
                                onPressed: () => context.go(
                                  UserRoutePaths.parentFindTeachers,
                                ),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: AppColors.navy,
                                  minimumSize: const Size.fromHeight(50),
                                  side: const BorderSide(
                                    color: Color(0xFFCBD5E1),
                                    width: 1.2,
                                  ),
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
                                label: const Text('Explore Verified Tutors'),
                              ),
                            ],
                            const SizedBox(height: AppSpacing.lg),
                            const _RazorpayFooter(),
                          ],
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

  static String _humanPurposeTitle(String purpose) {
    return switch (purpose.trim()) {
      'contact_unlock' => 'Contact Unlock Fee',
      _ => 'Authoritative Payment',
    };
  }
}

class _CheckoutHeader extends StatelessWidget {
  const _CheckoutHeader({required this.hasValidOrder});

  final bool hasValidOrder;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 28,
                    height: 28,
                    decoration: const BoxDecoration(
                      color: AppColors.primary,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.verified_user_rounded,
                      color: Colors.white,
                      size: 16,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Flexible(
                    child: Text(
                      'Secure Checkout',
                      style: AppTypography.headlineSmall.copyWith(
                        color: AppColors.navy,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.4,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                hasValidOrder
                    ? 'Review your server-verified payment summary before '
                        'continuing to Razorpay.'
                    : 'Parent registration and posting tuition requirements '
                        'are completely free on Home Tutorly.',
                style: AppTypography.bodySmall.copyWith(
                  color: const Color(0xFF475569),
                  height: 1.45,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: AppSpacing.xs),
        const CheckoutSecurityIllustration(size: 98),
      ],
    );
  }
}

class _OrderSummaryCard extends StatelessWidget {
  const _OrderSummaryCard({
    required this.title,
    required this.subtitle,
    required this.amountText,
  });

  final String title;
  final String subtitle;
  final String amountText;

  @override
  Widget build(BuildContext context) {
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
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: const Color(0xFFFFEEF4),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(
              Icons.receipt_long_rounded,
              color: AppColors.primary,
              size: 24,
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: AppTypography.titleSmall.copyWith(
                    color: AppColors.navy,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: AppTypography.bodySmall.copyWith(
                    color: const Color(0xFF64748B),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Text(
            amountText,
            style: AppTypography.titleLarge.copyWith(
              color: AppColors.primary,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

class _SecureGatewayInfoCard extends StatelessWidget {
  const _SecureGatewayInfoCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.credit_card_rounded,
            color: AppColors.primary,
            size: 22,
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Payment Method',
                  style: AppTypography.titleSmall.copyWith(
                    color: AppColors.navy,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Supported payment methods (UPI, Card, NetBanking, or Wallet) '
                  'are presented securely inside Razorpay Checkout based on '
                  'server order configuration.',
                  style: AppTypography.bodySmall.copyWith(
                    color: const Color(0xFF475569),
                    height: 1.4,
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

class _FreeParentNoticeCard extends StatelessWidget {
  const _FreeParentNoticeCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFFCE1EB), width: 1.4),
        boxShadow: [
          BoxShadow(
            color: AppColors.navy.withValues(alpha: 0.05),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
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
                      size: 14,
                      color: Color(0xFF15803D),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      'No Payment Required',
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
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Registration & Posting are Free',
            style: AppTypography.titleMedium.copyWith(
              color: AppColors.navy,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'There is no active server payment order for your account. '
            'You can create and manage tuition requirements without any fee. '
            'If a fee applies in the future, the exact server-verified amount '
            'will appear here automatically.',
            style: AppTypography.bodySmall.copyWith(
              color: const Color(0xFF475569),
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }
}

class _TrustStrip extends StatelessWidget {
  const _TrustStrip();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.sm + 2,
      ),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
      ),
      child: const Row(
        children: [
          Expanded(
            child: _TrustItem(
              icon: Icons.bolt_rounded,
              label: 'Server\nVerified',
            ),
          ),
          _VerticalDividerLine(),
          Expanded(
            child: _TrustItem(
              icon: Icons.verified_user_outlined,
              label: '100% Secure\nCheckout',
            ),
          ),
          _VerticalDividerLine(),
          Expanded(
            child: _TrustItem(
              icon: Icons.lock_outline_rounded,
              label: 'Your Data is\nProtected',
            ),
          ),
        ],
      ),
    );
  }
}

class _TrustItem extends StatelessWidget {
  const _TrustItem({
    required this.icon,
    required this.label,
  });

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(icon, color: AppColors.primary, size: 18),
        const SizedBox(width: 5),
        Flexible(
          child: Text(
            label,
            style: AppTypography.labelSmall.copyWith(
              color: AppColors.navy,
              fontWeight: FontWeight.w600,
              height: 1.2,
              fontSize: 11,
            ),
          ),
        ),
      ],
    );
  }
}

class _VerticalDividerLine extends StatelessWidget {
  const _VerticalDividerLine();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 1,
      height: 28,
      color: const Color(0xFFF3CEDD),
    );
  }
}

class _PayableAmountCard extends StatelessWidget {
  const _PayableAmountCard({
    required this.amountText,
    required this.currency,
    required this.orderId,
  });

  final String amountText;
  final String currency;
  final String orderId;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Payable Amount ($currency)',
                  style: AppTypography.labelMedium.copyWith(
                    color: AppColors.navy,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  amountText,
                  style: AppTypography.headlineSmall.copyWith(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                'Order Ref',
                style: AppTypography.labelSmall.copyWith(
                  color: const Color(0xFF64748B),
                ),
              ),
              const SizedBox(height: 2),
              Text(
                orderId.length > 14 ? '${orderId.substring(0, 14)}…' : orderId,
                style: AppTypography.labelSmall.copyWith(
                  color: AppColors.navy,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StatusCallout extends StatelessWidget {
  const _StatusCallout({
    required this.icon,
    required this.backgroundColor,
    required this.borderColor,
    required this.iconColor,
    required this.title,
    required this.message,
  });

  final IconData icon;
  final Color backgroundColor;
  final Color borderColor;
  final Color iconColor;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: borderColor),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: iconColor, size: 20),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: AppTypography.labelLarge.copyWith(
                    color: AppColors.navy,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  message,
                  style: AppTypography.bodySmall.copyWith(
                    color: const Color(0xFF475569),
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

class _RazorpayFooter extends StatelessWidget {
  const _RazorpayFooter();

  @override
  Widget build(BuildContext context) {
    return Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 6,
      runSpacing: 4,
      children: [
        const Icon(
          Icons.verified_user_rounded,
          color: Color(0xFF16A34A),
          size: 16,
        ),
        Text(
          'Powered by',
          style: AppTypography.labelSmall.copyWith(
            color: const Color(0xFF475569),
          ),
        ),
        Text(
          'Razorpay',
          style: AppTypography.labelSmall.copyWith(
            color: AppColors.navy,
            fontWeight: FontWeight.w800,
          ),
        ),
        Text(
          '|',
          style: AppTypography.labelSmall.copyWith(
            color: const Color(0xFFCBD5E1),
          ),
        ),
        Text(
          'PCI-DSS Secured',
          style: AppTypography.labelSmall.copyWith(
            color: const Color(0xFF475569),
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}
