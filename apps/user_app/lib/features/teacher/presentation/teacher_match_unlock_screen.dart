import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hometutorly_design_system/hometutorly_design_system.dart';
import 'package:hometutorly_routing/hometutorly_routing.dart';

import '../../../app/router/user_router.dart';
import '../../../shared/widgets/user_shell_scaffold.dart';
import '../application/teacher_unlock_controller.dart';
import '../domain/teacher_unlock_models.dart';

/// Displays one assigned match and coordinates the server-authoritative
/// Razorpay Contact Unlock payment and verification workflow (Steps A–E).
class TeacherMatchUnlockScreen extends ConsumerStatefulWidget {
  /// Creates a [TeacherMatchUnlockScreen] for [matchId].
  const TeacherMatchUnlockScreen({
    required this.matchId,
    super.key,
  });

  /// Target match UUID (`public.matches.id`).
  final String matchId;

  @override
  ConsumerState<TeacherMatchUnlockScreen> createState() =>
      _TeacherMatchUnlockScreenState();
}

class _TeacherMatchUnlockScreenState
    extends ConsumerState<TeacherMatchUnlockScreen> {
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

    return UserShellScaffold(
      title: 'Unlock Contact',
      roleLabel: 'Teacher',
      activeRoutePath: UserRoutePaths.teacherMatches,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              AppOutlinedButton(
                label: 'All Matches',
                icon: Icons.arrow_back_outlined,
                onPressed: () {
                  if (context.canPop()) {
                    context.pop();
                  } else {
                    context.go(UserRoutePaths.teacherMatches);
                  }
                },
              ),
              const Spacer(),
              AppOutlinedButton(
                label: 'Refresh',
                icon: Icons.refresh_outlined,
                onPressed: unlockState.isBusy ? null : controller.load,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          _buildBody(context, unlockState, controller),
        ],
      ),
    );
  }

  Widget _buildBody(
    BuildContext context,
    TeacherUnlockState state,
    TeacherUnlockController controller,
  ) {
    if (state.phase == TeacherUnlockPhase.loading && state.match == null) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: AppSpacing.xxl),
        child: AppLoader(
          message: 'Loading match and payment verification state...',
        ),
      );
    }

    if (state.phase == TeacherUnlockPhase.blockedUnauthorized) {
      return AppCard(
        title: 'Access Restricted',
        subtitle: 'Authorization or verification requirement not met',
        trailing: const AppBadge(
          label: 'Blocked',
          variant: AppBadgeVariant.warning,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              state.errorMessage ??
                  'You are not authorized to unlock parent contacts on this match.',
              style: AppTypography.bodyMedium,
            ),
            const SizedBox(height: AppSpacing.lg),
            AppOutlinedButton(
              label: 'Retry Check',
              isExpanded: true,
              onPressed: state.isBusy ? null : controller.load,
            ),
          ],
        ),
      );
    }

    if (state.phase == TeacherUnlockPhase.error && state.match == null) {
      return AppErrorState(
        title: 'Unable to Load Match',
        message: state.errorMessage ?? 'Unable to load match unlock details.',
        onRetry: controller.load,
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (state.match != null) ...[
          _MatchSummaryCard(match: state.match!),
          const SizedBox(height: AppSpacing.lg),
        ],
        if (state.phase == TeacherUnlockPhase.unlocked &&
            state.unlockedContact != null) ...[
          _UnlockedContactCard(contact: state.unlockedContact!),
          if (state.activeOrder != null) ...[
            const SizedBox(height: AppSpacing.md),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                AppOutlinedButton(
                  label: 'View Verified Receipt',
                  icon: Icons.receipt_long_outlined,
                  onPressed: () => context.push(
                    UserRoutePaths.teacherPaymentReceiptPath(
                      state.activeOrder!.orderId,
                    ),
                  ),
                ),
                AppOutlinedButton(
                  label: 'Payment Details',
                  icon: Icons.payments_outlined,
                  onPressed: () => context.push(
                    UserRoutePaths.teacherPaymentDetailPath(
                      state.activeOrder!.orderId,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ] else if (state.phase == TeacherUnlockPhase.manualReviewRequired)
          _ManualReviewCard(state: state, controller: controller)
        else ...[
          _PaymentActionCard(state: state, controller: controller),
          if (state.activeOrder != null) ...[
            const SizedBox(height: AppSpacing.md),
            AppOutlinedButton(
              label: 'View Detailed Processing Status',
              icon: Icons.timeline_outlined,
              isExpanded: true,
              onPressed: () => context.push(
                UserRoutePaths.teacherMatchProcessingPath(widget.matchId),
              ),
            ),
          ],
        ],
      ],
    );
  }
}

class _MatchSummaryCard extends StatelessWidget {
  const _MatchSummaryCard({required this.match});

  final TeacherMatchSummary match;

  @override
  Widget build(BuildContext context) {
    final themeExt = context.appTheme;
    final rawGrade = match.studentGrade?.trim() ?? '';
    final gradeTitle = rawGrade.isEmpty
        ? 'Tuition Requirement Match'
        : rawGrade.toLowerCase().startsWith('class') ||
                rawGrade.toLowerCase().startsWith('grade')
            ? rawGrade
            : 'Grade $rawGrade';

    return AppCard(
      title: gradeTitle,
      subtitle: match.board != null && match.board!.trim().isNotEmpty
          ? 'Board: ${match.board!}'
          : 'Match ID: ${match.matchId}',
      trailing: AppBadge(
        label: match.isUnlocked ? 'Unlocked' : _humanizeStatus(match.status),
        variant:
            match.isUnlocked ? AppBadgeVariant.success : AppBadgeVariant.info,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (match.subjects.isNotEmpty) ...[
            Text(
              'Subjects: ${match.subjects.join(', ')}',
              style: AppTypography.bodyMedium,
            ),
            const SizedBox(height: AppSpacing.xs),
          ],
          if (match.sessionsPerWeek != null) ...[
            Text(
              'Schedule: ${match.sessionsPerWeek} sessions / week',
              style: AppTypography.bodySmall.copyWith(
                color: themeExt.textSecondary,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
          ],
          if (match.notes != null && match.notes!.trim().isNotEmpty) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(
              match.notes!.trim(),
              style: AppTypography.bodySmall.copyWith(
                color: themeExt.textSecondary,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _UnlockedContactCard extends StatelessWidget {
  const _UnlockedContactCard({required this.contact});

  final UnlockedParentContact contact;

  @override
  Widget build(BuildContext context) {
    final themeExt = context.appTheme;

    return AppCard(
      title: 'Parent Contact Unlocked',
      subtitle: 'Verified via server payment capture & unlock record',
      trailing: const AppBadge(
        label: 'Verified',
        variant: AppBadgeVariant.success,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _ContactDetailRow(
            icon: Icons.person_outline,
            label: 'Parent Name',
            value: contact.parentFullName.isNotEmpty
                ? contact.parentFullName
                : 'Verified Parent',
          ),
          const SizedBox(height: AppSpacing.md),
          _ContactDetailRow(
            icon: Icons.phone_outlined,
            label: 'Phone Number',
            value: contact.parentPhone?.trim().isNotEmpty == true
                ? contact.parentPhone!
                : 'Not available',
          ),
          if (contact.locationLabel.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.md),
            _ContactDetailRow(
              icon: Icons.location_on_outlined,
              label: 'Location',
              value: contact.locationLabel,
            ),
          ],
          const SizedBox(height: AppSpacing.md),
          Text(
            'Full residential address and coordinates remain withheld under platform privacy rules.',
            style: AppTypography.bodySmall.copyWith(
              color: themeExt.textTertiary,
            ),
          ),
        ],
      ),
    );
  }
}

class _ContactDetailRow extends StatelessWidget {
  const _ContactDetailRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final themeExt = context.appTheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: AppDimensions.iconMd, color: themeExt.textSecondary),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: AppTypography.labelSmall.copyWith(
                  color: themeExt.textSecondary,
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
        ),
      ],
    );
  }
}

class _ManualReviewCard extends StatelessWidget {
  const _ManualReviewCard({
    required this.state,
    required this.controller,
  });

  final TeacherUnlockState state;
  final TeacherUnlockController controller;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      title: 'Payment Under Manual Review',
      subtitle: 'Automatic unlock held for billing reconciliation',
      trailing: const AppBadge(
        label: 'Manual Review',
        variant: AppBadgeVariant.warning,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            state.errorMessage ??
                'Payment activity requires manual admin verification before parent contact can be unlocked.',
            style: AppTypography.bodyMedium,
          ),
          const SizedBox(height: AppSpacing.lg),
          AppOutlinedButton(
            label: 'Check Payment Status',
            icon: Icons.sync_outlined,
            isExpanded: true,
            isLoading: state.isBusy,
            onPressed: state.isBusy ? null : controller.verifyAndRefreshStatus,
          ),
        ],
      ),
    );
  }
}

class _PaymentActionCard extends StatelessWidget {
  const _PaymentActionCard({
    required this.state,
    required this.controller,
  });

  final TeacherUnlockState state;
  final TeacherUnlockController controller;

  @override
  Widget build(BuildContext context) {
    final themeExt = context.appTheme;
    final order = state.activeOrder;
    final isEligible = state.match?.isStatusEligibleForUnlock ?? false;

    return AppCard(
      title: 'Unlock Parent Contact',
      subtitle: order != null
          ? 'Server order fee: ${order.formattedAmount} (${order.currency})'
          : 'Authoritative fee is retrieved from the server when preparing your order.',
      trailing: AppBadge(
        label: _phaseBadgeLabel(state.phase),
        variant: _phaseBadgeVariant(state.phase),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (order != null) ...[
            _OrderInfoBox(order: order),
            const SizedBox(height: AppSpacing.md),
          ] else ...[
            Text(
              'Parent phone and location stay protected until Razorpay payment capture and server unlock are confirmed.',
              style: AppTypography.bodySmall.copyWith(
                color: themeExt.textSecondary,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
          ],
          if (state.statusMessage != null) ...[
            Text(
              state.statusMessage!,
              style: AppTypography.bodySmall.copyWith(
                color: themeExt.info,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
          ],
          if (state.errorMessage != null) ...[
            Text(
              state.errorMessage!,
              style: AppTypography.bodySmall.copyWith(
                color: themeExt.error,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
          ],
          if (order == null && isEligible) ...[
            AppOutlinedButton(
              label: 'Fetch Server Unlock Fee',
              icon: Icons.receipt_long_outlined,
              isExpanded: true,
              isLoading: state.phase == TeacherUnlockPhase.creatingOrder,
              onPressed: state.isBusy ? null : controller.preparePaymentOrder,
            ),
            const SizedBox(height: AppSpacing.sm),
          ],
          PrimaryButton(
            label: order != null
                ? 'Pay ${order.formattedAmount} with Razorpay'
                : 'Unlock Parent Contact',
            icon: Icons.lock_open_outlined,
            isExpanded: true,
            isLoading: state.isBusy,
            onPressed: state.isBusy || (!isEligible && order == null)
                ? null
                : controller.startUnlockCheckout,
          ),
          if (order != null) ...[
            const SizedBox(height: AppSpacing.sm),
            SecondaryButton(
              label: 'Check Payment Status',
              icon: Icons.verified_outlined,
              isExpanded: true,
              isLoading: state.phase == TeacherUnlockPhase.verifyingPayment,
              onPressed:
                  state.isBusy ? null : controller.verifyAndRefreshStatus,
            ),
          ],
        ],
      ),
    );
  }

  static String _phaseBadgeLabel(TeacherUnlockPhase phase) {
    return switch (phase) {
      TeacherUnlockPhase.orderReadyForCheckout => 'Order Ready',
      TeacherUnlockPhase.checkoutInProgress => 'Checkout Open',
      TeacherUnlockPhase.verifyingPayment => 'Verifying',
      TeacherUnlockPhase.pendingReconciliation => 'Pending Confirmation',
      TeacherUnlockPhase.paymentCancelled => 'Cancelled',
      TeacherUnlockPhase.paymentFailed => 'Payment Failed',
      TeacherUnlockPhase.error => 'Action Needed',
      _ => 'Locked',
    };
  }

  static AppBadgeVariant _phaseBadgeVariant(TeacherUnlockPhase phase) {
    return switch (phase) {
      TeacherUnlockPhase.orderReadyForCheckout => AppBadgeVariant.info,
      TeacherUnlockPhase.verifyingPayment ||
      TeacherUnlockPhase.pendingReconciliation =>
        AppBadgeVariant.warning,
      TeacherUnlockPhase.paymentFailed ||
      TeacherUnlockPhase.paymentCancelled ||
      TeacherUnlockPhase.error =>
        AppBadgeVariant.error,
      _ => AppBadgeVariant.brand,
    };
  }
}

class _OrderInfoBox extends StatelessWidget {
  const _OrderInfoBox({required this.order});

  final PaymentOrderSummary order;

  @override
  Widget build(BuildContext context) {
    final themeExt = context.appTheme;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: themeExt.infoSurface,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: themeExt.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                'Unlock Fee: ${order.formattedAmount}',
                style: AppTypography.titleSmall.copyWith(
                  color: themeExt.textPrimary,
                ),
              ),
              const Spacer(),
              AppBadge(
                label: order.status.wireValue,
                variant: AppBadgeVariant.info,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Order ID: ${order.orderId}',
            style: AppTypography.bodySmall.copyWith(
              color: themeExt.textSecondary,
            ),
          ),
          if (order.gatewayOrderId != null)
            Text(
              'Razorpay Order: ${order.gatewayOrderId}',
              style: AppTypography.bodySmall.copyWith(
                color: themeExt.textSecondary,
              ),
            ),
          Text(
            'Expires: ${order.expiresAt.toIso8601String()}',
            style: AppTypography.bodySmall.copyWith(
              color: themeExt.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

String _humanizeStatus(String raw) {
  return raw
      .split('_')
      .where((part) => part.isNotEmpty)
      .map((part) => '${part[0].toUpperCase()}${part.substring(1)}')
      .join(' ');
}
