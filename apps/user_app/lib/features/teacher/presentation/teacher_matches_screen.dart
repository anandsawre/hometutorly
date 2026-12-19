import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hometutorly_design_system/hometutorly_design_system.dart';
import 'package:hometutorly_routing/hometutorly_routing.dart';

import '../../../app/router/user_router.dart';
import '../../../shared/widgets/user_shell_scaffold.dart';
import '../application/teacher_unlock_controller.dart';
import '../domain/teacher_unlock_models.dart';

/// Displays matched tuition requirements assigned to the authenticated Teacher
/// and entry points into the Razorpay contact unlock workflow.
class TeacherMatchesScreen extends ConsumerWidget {
  /// Creates a [TeacherMatchesScreen].
  const TeacherMatchesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final overviewAsync = ref.watch(teacherUnlockOverviewProvider);

    return UserShellScaffold(
      title: 'Matched Tuitions',
      roleLabel: 'Teacher',
      activeRoutePath: UserRoutePaths.teacherMatches,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              AppOutlinedButton(
                label: 'Back to Dashboard',
                icon: Icons.arrow_back_outlined,
                onPressed: () {
                  if (context.canPop()) {
                    context.pop();
                  } else {
                    context.go(UserRoutePaths.teacherHome);
                  }
                },
              ),
              const Spacer(),
              AppOutlinedButton(
                label: 'Refresh',
                icon: Icons.refresh_outlined,
                onPressed: () => ref.invalidate(teacherUnlockOverviewProvider),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          overviewAsync.when(
            loading: () => const Padding(
              padding: EdgeInsets.symmetric(vertical: AppSpacing.xxl),
              child: AppLoader(message: 'Loading matched requirements...'),
            ),
            error: (error, _) => AppErrorState(
              title: 'Unable to Load Matches',
              message: error is PaymentApiException
                  ? error.message
                  : 'We could not load your assigned matches right now.',
              onRetry: () => ref.invalidate(teacherUnlockOverviewProvider),
            ),
            data: (overview) => _MatchesContent(overview: overview),
          ),
        ],
      ),
    );
  }
}

class _MatchesContent extends StatelessWidget {
  const _MatchesContent({required this.overview});

  final TeacherUnlockOverview overview;

  @override
  Widget build(BuildContext context) {
    final themeExt = context.appTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (!overview.isApprovedTeacher) ...[
          AppCard(
            title: 'Verification Approval Required',
            subtitle:
                'Only approved teachers can unlock parent contact details.',
            trailing: AppBadge(
              label: overview.verificationStatus.name,
              variant: AppBadgeVariant.warning,
            ),
            child: Text(
              'Current status: ${overview.verificationStatus.name}. '
              'Complete verification review before initiating contact unlock payments.',
              style: AppTypography.bodySmall.copyWith(
                color: themeExt.textSecondary,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
        ],
        if (overview.matches.isEmpty)
          const AppCard(
            child: AppEmptyState(
              icon: Icons.assignment_outlined,
              title: 'No Assigned Matches',
              message:
                  'Matched tuition requirements assigned to your teacher account will appear here.',
            ),
          )
        else
          for (final match in overview.matches) ...[
            _MatchListCard(
              match: match,
              isApprovedTeacher: overview.isApprovedTeacher,
            ),
            const SizedBox(height: AppSpacing.md),
          ],
      ],
    );
  }
}

class _MatchListCard extends StatelessWidget {
  const _MatchListCard({
    required this.match,
    required this.isApprovedTeacher,
  });

  final TeacherMatchSummary match;
  final bool isApprovedTeacher;

  AppBadgeVariant _badgeVariant() {
    if (match.isUnlocked) return AppBadgeVariant.success;
    if (match.isStatusEligibleForUnlock) return AppBadgeVariant.info;
    return AppBadgeVariant.warning;
  }

  String _badgeLabel() {
    if (match.isUnlocked) return 'Unlocked';
    if (match.latestOrder?.status.isActiveLock == true) {
      return 'Order Pending';
    }
    return match.status;
  }

  @override
  Widget build(BuildContext context) {
    final themeExt = context.appTheme;
    final title = match.studentGrade?.trim().isNotEmpty == true
        ? 'Grade ${match.studentGrade!}'
        : 'Tuition Match';
    final subtitleParts = <String>[
      if (match.board != null && match.board!.trim().isNotEmpty)
        match.board!.trim(),
      if (match.subjects.isNotEmpty) match.subjects.join(', '),
    ];

    return AppCard(
      title: title,
      subtitle: subtitleParts.isNotEmpty
          ? subtitleParts.join(' • ')
          : 'Match ID: ${match.matchId}',
      trailing: AppBadge(
        label: _badgeLabel(),
        variant: _badgeVariant(),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (match.sessionsPerWeek != null ||
              match.budgetMin != null ||
              match.budgetMax != null) ...[
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.xs,
              children: [
                if (match.sessionsPerWeek != null)
                  AppBadge(
                    label: '${match.sessionsPerWeek} sessions/week',
                  ),
                if (match.budgetMin != null || match.budgetMax != null)
                  AppBadge(
                    label: _formatBudget(match.budgetMin, match.budgetMax),
                    variant: AppBadgeVariant.info,
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
          ],
          Text(
            match.isUnlocked
                ? 'Contact unlocked. Open to view verified parent phone and city.'
                : match.latestOrder?.status.isActiveLock == true
                    ? 'Active server order ready (${match.latestOrder!.formattedAmount}).'
                    : isApprovedTeacher
                        ? 'Parent contact details remain hidden until Razorpay unlock payment is verified.'
                        : 'Unlock unavailable until teacher verification is approved.',
            style: AppTypography.bodySmall.copyWith(
              color: themeExt.textSecondary,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          PrimaryButton(
            label: match.isUnlocked ? 'View Parent Contact' : 'Unlock Contact',
            icon: match.isUnlocked
                ? Icons.contact_phone_outlined
                : Icons.lock_open_outlined,
            isExpanded: true,
            onPressed: () => context.push(
              UserRoutePaths.teacherMatchUnlockPath(match.matchId),
            ),
          ),
        ],
      ),
    );
  }

  static String _formatBudget(double? min, double? max) {
    if (min != null && max != null) {
      return 'Budget ₹${min.toStringAsFixed(0)}–₹${max.toStringAsFixed(0)}';
    }
    if (min != null) {
      return 'Budget from ₹${min.toStringAsFixed(0)}';
    }
    return 'Budget up to ₹${max?.toStringAsFixed(0) ?? '0'}';
  }
}
