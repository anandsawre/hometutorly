import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hometutorly_design_system/hometutorly_design_system.dart';
import 'package:hometutorly_routing/hometutorly_routing.dart';

import '../../../app/router/user_router.dart';
import '../../../shared/widgets/user_shell_scaffold.dart';
import '../application/parent_providers.dart';
import '../domain/parent_models.dart';

/// Displays assigned tutor matches for the signed-in Parent along with
/// match statuses while respecting pending `C-02` transition boundaries.
class ParentMatchesScreen extends ConsumerWidget {
  /// Creates a [ParentMatchesScreen].
  const ParentMatchesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final matchesAsync = ref.watch(parentMatchesProvider);
    final themeExt = context.appTheme;

    return UserShellScaffold(
      title: 'Matched Teachers',
      roleLabel: 'Parent',
      activeRoutePath: UserRoutePaths.parentRequirements,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            alignment: WrapAlignment.spaceBetween,
            children: [
              AppOutlinedButton(
                label: 'Back to Dashboard',
                icon: Icons.arrow_back_outlined,
                onPressed: () => context.canPop()
                    ? context.pop()
                    : context.go(UserRoutePaths.parentHome),
              ),
              SecondaryButton(
                label: 'Find Teachers',
                icon: Icons.search_outlined,
                onPressed: () => context.go(UserRoutePaths.parentFindTeachers),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          const AppStatusBanner(
            title: 'Participant Actions Pending Approval (C-02)',
            message:
                'Match status updates are controlled by platform operations. Direct Parent/Teacher match transitions remain disabled pending C-02 approval.',
          ),
          const SizedBox(height: AppSpacing.lg),
          matchesAsync.when(
            loading: () => const AppSkeletonList(),
            error: (error, _) => AppErrorState(
              title: 'Unable to Load Matches',
              message: error is ParentApiException
                  ? error.message
                  : 'Could not retrieve your matched teachers right now.',
              onRetry: () => ref.invalidate(parentMatchesProvider),
            ),
            data: (matches) {
              if (matches.isEmpty) {
                return AppCard(
                  child: AppEmptyState(
                    icon: Icons.handshake_outlined,
                    title: 'No Matches Yet',
                    message:
                        'When a verified tutor is paired with one of your open tuition requirements, it will appear here.',
                    actionLabel: 'Browse Approved Tutors',
                    onAction: () =>
                        context.go(UserRoutePaths.parentFindTeachers),
                  ),
                );
              }

              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final match in matches) ...[
                    _MatchSummaryCard(
                      match: match,
                      textSecondary: themeExt.textSecondary,
                      onOpen: () => context.push(
                        UserRoutePaths.parentMatchDetailPath(match.matchId),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                  ],
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _MatchSummaryCard extends StatelessWidget {
  const _MatchSummaryCard({
    required this.match,
    required this.textSecondary,
    required this.onOpen,
  });

  final ParentMatchSummary match;
  final Color textSecondary;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final teacherName = match.teacherSummary?.fullName.trim().isNotEmpty == true
        ? match.teacherSummary!.fullName
        : 'Assigned Tutor';
    final requirementLabel = match.requirementGrade?.trim().isNotEmpty == true
        ? match.requirementGrade!
        : 'Tuition Requirement';

    final themeExt = context.appTheme;
    return AppCard(
      elevated: true,
      onTap: onOpen,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppAvatar(
                label: teacherName,
                size: 46,
                backgroundColor: themeExt.infoSurface,
                foregroundColor: AppColors.secondary,
                verified: match.status == 'active' ||
                    match.status == 'contact_unlocked',
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      teacherName,
                      style: AppTypography.titleMedium.copyWith(
                        color: themeExt.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      match.requirementSubjects.isNotEmpty
                          ? '$requirementLabel · ${match.requirementSubjects.join(', ')}'
                          : requirementLabel,
                      style: AppTypography.bodySmall.copyWith(
                        color: textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              AppBadge(
                label: _formatMatchStatus(match.status),
                variant: _matchStatusVariant(match.status),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Wrap(
            spacing: AppSpacing.md,
            runSpacing: AppSpacing.xs,
            children: [
              if (match.teacherSummary?.baseCity != null &&
                  match.teacherSummary!.baseCity!.isNotEmpty)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.location_on_outlined,
                      size: 15,
                      color: textSecondary,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      'Base City: ${match.teacherSummary!.baseCity}',
                      style: AppTypography.bodySmall.copyWith(
                        color: textSecondary,
                      ),
                    ),
                  ],
                ),
              if (match.matchScore != null)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.auto_awesome_outlined,
                      size: 15,
                      color: AppColors.accent,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      'Match Score: ${match.matchScore!.toStringAsFixed(1)}',
                      style: AppTypography.bodySmall.copyWith(
                        color: textSecondary,
                      ),
                    ),
                  ],
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          AppOutlinedButton(
            label: 'View Match & Status History',
            icon: Icons.timeline_outlined,
            onPressed: onOpen,
          ),
        ],
      ),
    );
  }
}

String _formatMatchStatus(String status) {
  return switch (status) {
    'proposed' => 'Proposed',
    'parent_interested' => 'Parent Interested',
    'teacher_accepted' => 'Teacher Accepted',
    'contact_unlocked' => 'Contact Unlocked',
    'active' => 'Active',
    'rejected' => 'Rejected',
    'cancelled' => 'Cancelled',
    'completed' => 'Completed',
    _ => status,
  };
}

AppBadgeVariant _matchStatusVariant(String status) {
  return switch (status) {
    'active' || 'contact_unlocked' || 'completed' => AppBadgeVariant.success,
    'proposed' ||
    'parent_interested' ||
    'teacher_accepted' =>
      AppBadgeVariant.brand,
    'rejected' || 'cancelled' => AppBadgeVariant.error,
    _ => AppBadgeVariant.info,
  };
}
