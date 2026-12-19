import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hometutorly_design_system/hometutorly_design_system.dart';
import 'package:hometutorly_routing/hometutorly_routing.dart';

import '../../../app/router/user_router.dart';
import '../../../shared/widgets/user_shell_scaffold.dart';
import '../application/teacher_unlock_controller.dart';
import 'widgets/payment_status_components.dart';

/// Screen D — Dedicated Payment Processing Screen
/// (`/teacher/matches/:matchId/processing`).
///
/// Surfaces every server-authoritative Razorpay orchestration state:
/// 1. Creating payment order
/// 2. Opening Razorpay checkout
/// 3. Payment processing
/// 4. Payment verification
/// 5. Payment successful
/// 6. Payment failed
/// 7. Payment verification pending (+ manual review hold)
class TeacherPaymentProcessingScreen extends ConsumerStatefulWidget {
  /// Creates a [TeacherPaymentProcessingScreen].
  const TeacherPaymentProcessingScreen({
    required this.matchId,
    super.key,
  });

  /// Target match UUID.
  final String matchId;

  @override
  ConsumerState<TeacherPaymentProcessingScreen> createState() =>
      _TeacherPaymentProcessingScreenState();
}

class _TeacherPaymentProcessingScreenState
    extends ConsumerState<TeacherPaymentProcessingScreen> {
  @override
  void initState() {
    super.initState();
    Future<void>.microtask(
      () => ref
          .read(teacherUnlockControllerProvider(widget.matchId).notifier)
          .load(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final unlockState =
        ref.watch(teacherUnlockControllerProvider(widget.matchId));
    final controller =
        ref.read(teacherUnlockControllerProvider(widget.matchId).notifier);
    final order = unlockState.activeOrder;

    return UserShellScaffold(
      title: 'Payment Processing',
      roleLabel: 'Teacher',
      activeRoutePath: UserRoutePaths.teacherPayments,
      onRefresh: controller.load,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            alignment: WrapAlignment.spaceBetween,
            children: [
              AppOutlinedButton(
                label: 'Back to Unlock',
                icon: Icons.arrow_back_outlined,
                onPressed: () {
                  if (context.canPop()) {
                    context.pop();
                  } else {
                    context.go(
                      UserRoutePaths.teacherMatchUnlockPath(widget.matchId),
                    );
                  }
                },
              ),
              AppOutlinedButton(
                label: 'Payments Dashboard',
                icon: Icons.payments_outlined,
                onPressed: () => context.go(UserRoutePaths.teacherPayments),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          if (unlockState.phase == TeacherUnlockPhase.loading &&
              unlockState.match == null)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: AppSpacing.xxl),
              child: AppLoader(message: 'Loading match and payment status...'),
            )
          else ...[
            PaymentProcessingTimelineCard(state: unlockState),
            const SizedBox(height: AppSpacing.lg),
            AppCard(
              title: 'Available Actions',
              subtitle: order != null
                  ? 'Order fee: ${order.formattedAmount} (${order.currency})'
                  : 'Authoritative fee confirmed by server',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (unlockState.phase == TeacherUnlockPhase.unlocked) ...[
                    PrimaryButton(
                      label: 'View Unlocked Parent Contact',
                      icon: Icons.contact_phone_outlined,
                      isExpanded: true,
                      onPressed: () => context.go(
                        UserRoutePaths.teacherMatchUnlockPath(widget.matchId),
                      ),
                    ),
                    if (order != null) ...[
                      const SizedBox(height: AppSpacing.sm),
                      SecondaryButton(
                        label: 'View Verified Receipt',
                        icon: Icons.receipt_long_outlined,
                        isExpanded: true,
                        onPressed: () => context.push(
                          UserRoutePaths.teacherPaymentReceiptPath(
                            order.orderId,
                          ),
                        ),
                      ),
                    ],
                  ] else if (unlockState.phase ==
                      TeacherUnlockPhase.blockedUnauthorized) ...[
                    AppOutlinedButton(
                      label: 'Re-check Authorization',
                      icon: Icons.refresh_outlined,
                      isExpanded: true,
                      isLoading: unlockState.isBusy,
                      onPressed: unlockState.isBusy ? null : controller.load,
                    ),
                  ] else ...[
                    if (order == null &&
                        (unlockState.match?.isStatusEligibleForUnlock ?? false))
                      Padding(
                        padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                        child: AppOutlinedButton(
                          label: 'Fetch Server Unlock Fee',
                          icon: Icons.receipt_long_outlined,
                          isExpanded: true,
                          isLoading: unlockState.phase ==
                              TeacherUnlockPhase.creatingOrder,
                          onPressed: unlockState.isBusy
                              ? null
                              : controller.preparePaymentOrder,
                        ),
                      ),
                    PrimaryButton(
                      label: order != null
                          ? 'Pay ${order.formattedAmount} with Razorpay'
                          : 'Unlock Parent Contact',
                      icon: Icons.lock_open_outlined,
                      isExpanded: true,
                      isLoading: unlockState.isBusy,
                      onPressed: unlockState.isBusy ||
                              (!(unlockState.match?.isStatusEligibleForUnlock ??
                                      false) &&
                                  order == null)
                          ? null
                          : controller.startUnlockCheckout,
                    ),
                    if (order != null) ...[
                      const SizedBox(height: AppSpacing.sm),
                      SecondaryButton(
                        label: 'Check Payment Status',
                        icon: Icons.verified_outlined,
                        isExpanded: true,
                        isLoading: unlockState.phase ==
                            TeacherUnlockPhase.verifyingPayment,
                        onPressed: unlockState.isBusy
                            ? null
                            : controller.verifyAndRefreshStatus,
                      ),
                    ],
                  ],
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
