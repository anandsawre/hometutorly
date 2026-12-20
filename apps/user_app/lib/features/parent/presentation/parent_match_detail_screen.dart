import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hometutorly_design_system/hometutorly_design_system.dart';
import 'package:hometutorly_routing/hometutorly_routing.dart';

import '../../../app/router/user_router.dart';
import '../../../shared/widgets/user_shell_scaffold.dart';
import '../application/parent_providers.dart';
import '../domain/parent_models.dart';

/// Read-only detail & immutable status timeline view for one Parent match.
class ParentMatchDetailScreen extends ConsumerWidget {
  /// Creates a [ParentMatchDetailScreen].
  const ParentMatchDetailScreen({
    required this.matchId,
    super.key,
  });

  /// Target `public.matches.id`.
  final String matchId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final detailAsync = ref.watch(parentMatchDetailProvider(matchId));

    return UserShellScaffold(
      title: 'Match Details',
      roleLabel: 'Parent',
      activeRoutePath: UserRoutePaths.parentRequirements,
      body: detailAsync.when(
        loading: () => const AppSkeletonList(),
        error: (error, _) => AppErrorState(
          title: 'Match Not Found',
          message: error is ParentApiException
              ? error.message
              : 'Could not load this match record right now.',
          onRetry: () => ref.invalidate(parentMatchDetailProvider(matchId)),
        ),
        data: (match) => _MatchDetailBody(match: match),
      ),
    );
  }
}

class _MatchDetailBody extends StatelessWidget {
  const _MatchDetailBody({required this.match});

  final ParentMatchSummary match;

  @override
  Widget build(BuildContext context) {
    final themeExt = context.appTheme;
    final teacher = match.teacherSummary;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          alignment: WrapAlignment.spaceBetween,
          children: [
            AppOutlinedButton(
              label: 'All Matches',
              icon: Icons.arrow_back_outlined,
              onPressed: () => context.canPop()
                  ? context.pop()
                  : context.go(UserRoutePaths.parentMatches),
            ),
            SecondaryButton(
              label: 'View Requirement',
              icon: Icons.assignment_outlined,
              onPressed: () => context.push(
                UserRoutePaths.parentRequirementDetailPath(match.requirementId),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.lg),
        const AppStatusBanner(
          title: 'Read-Only Match Status (C-02)',
          message:
              'Direct Parent/Teacher match transitions are disabled until C-02 approval. Teacher personal contact details remain protected.',
        ),
        const SizedBox(height: AppSpacing.lg),
        AppCard(
          elevated: true,
          title: teacher?.fullName ?? 'Assigned Tutor',
          subtitle: match.requirementGrade != null
              ? 'Requirement: ${match.requirementGrade}'
              : null,
          trailing: AppBadge(
            label: _formatMatchStatus(match.status),
            variant: _matchStatusVariant(match.status),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (match.requirementSubjects.isNotEmpty)
                _DetailRow(
                  label: 'Subjects',
                  value: match.requirementSubjects.join(', '),
                ),
              if (teacher?.headline != null &&
                  teacher!.headline!.trim().isNotEmpty)
                _DetailRow(
                  label: 'Tutor Headline',
                  value: teacher.headline!.trim(),
                ),
              if (teacher?.baseCity != null &&
                  teacher!.baseCity!.trim().isNotEmpty)
                _DetailRow(
                  label: 'Base City',
                  value: '${teacher.baseCity} · ${teacher.serviceRadiusKm} km',
                ),
              if (match.matchScore != null)
                _DetailRow(
                  label: 'Match Score',
                  value: match.matchScore!.toStringAsFixed(1),
                ),
              if (teacher != null) ...[
                const SizedBox(height: AppSpacing.sm),
                PrimaryButton(
                  label: 'View Public Tutor Profile',
                  icon: Icons.person_outline,
                  onPressed: () => context.push(
                    UserRoutePaths.parentTeacherDetailPath(match.teacherId),
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        AppCard(
          title: 'Match Status History',
          subtitle: 'Immutable status audit timeline',
          child: match.history.isEmpty
              ? Text(
                  'No status history transitions recorded yet.',
                  style: AppTypography.bodySmall.copyWith(
                    color: themeExt.textSecondary,
                  ),
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (final entry in match.history) ...[
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(
                            Icons.radio_button_checked,
                            size: 16,
                            color: AppColors.primary,
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  entry.fromStatus == null
                                      ? _formatMatchStatus(entry.toStatus)
                                      : '${_formatMatchStatus(entry.fromStatus!)} → ${_formatMatchStatus(entry.toStatus)}',
                                  style: AppTypography.labelLarge,
                                ),
                                if (entry.reason != null &&
                                    entry.reason!.trim().isNotEmpty) ...[
                                  const SizedBox(height: AppSpacing.xxs),
                                  Text(
                                    entry.reason!.trim(),
                                    style: AppTypography.bodySmall.copyWith(
                                      color: themeExt.textSecondary,
                                    ),
                                  ),
                                ],
                                if (entry.createdAt != null) ...[
                                  const SizedBox(height: AppSpacing.xxs),
                                  Text(
                                    _formatHistoryTimestamp(entry.createdAt!),
                                    style: AppTypography.labelSmall.copyWith(
                                      color: themeExt.textTertiary,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.md),
                    ],
                  ],
                ),
        ),
      ],
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.label, required this.value});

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
            width: 120,
            child: Text(
              label,
              style: AppTypography.labelMedium.copyWith(
                color: themeExt.textSecondary,
              ),
            ),
          ),
          Expanded(child: Text(value, style: AppTypography.bodyMedium)),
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

String _formatHistoryTimestamp(DateTime timestamp) {
  const months = <String>[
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
  final local = timestamp.toLocal();
  final day = local.day.toString().padLeft(2, '0');
  final month = months[local.month - 1];
  final hour = local.hour.toString().padLeft(2, '0');
  final minute = local.minute.toString().padLeft(2, '0');
  return '$day $month ${local.year}, $hour:$minute';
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
