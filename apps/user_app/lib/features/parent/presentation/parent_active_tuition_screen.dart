import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hometutorly_design_system/hometutorly_design_system.dart';
import 'package:hometutorly_routing/hometutorly_routing.dart';

import '../../../app/router/user_router.dart';
import '../../../shared/widgets/user_shell_scaffold.dart';
import '../application/parent_providers.dart';
import '../domain/parent_models.dart';
import 'widgets/parent_phase3_components.dart';

/// Phase 3H Active Tuition Dashboard matching Reference Image 24.
///
/// Strictly grounded in the frozen V1.6.3 database schema:
/// - Lists only genuine `active` or `contact_unlocked` matches from
///   `parentMatchesProvider`.
/// - Shows honest unavailable states for attendance tracking, learning
///   progress charts, recurring parent tuition payments, and study material
///   sharing because those tables do not exist in the frozen 30-table schema.
class ParentActiveTuitionScreen extends ConsumerWidget {
  /// Creates a [ParentActiveTuitionScreen].
  const ParentActiveTuitionScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final matchesAsync = ref.watch(parentMatchesProvider);

    return UserShellScaffold(
      title: 'Active Tuition',
      roleLabel: 'Parent',
      activeRoutePath: UserRoutePaths.parentRequirements,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(
                Icons.calendar_today_rounded,
                color: AppColors.primary,
                size: 22,
              ),
              const SizedBox(width: AppSpacing.xs + 2),
              Expanded(
                child: Text(
                  'Active Tuition',
                  style: AppTypography.headlineSmall.copyWith(
                    color: AppColors.navy,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.3,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            'Manage your ongoing home tuition matches.',
            style: AppTypography.bodySmall.copyWith(
              color: const Color(0xFF64748B),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          matchesAsync.when(
            loading: () => const AppSkeletonList(),
            error: (error, _) => AppErrorState(
              title: 'Unable to Load Active Tuition',
              message: error is ParentApiException
                  ? error.message
                  : 'Could not retrieve active tuition matches right now.',
              onRetry: () => ref.invalidate(parentMatchesProvider),
            ),
            data: (matches) {
              final active = matches
                  .where(
                    (m) =>
                        m.status == 'active' || m.status == 'contact_unlocked',
                  )
                  .toList(growable: false);

              if (active.isEmpty) {
                return AppCard(
                  child: AppEmptyState(
                    icon: Icons.school_outlined,
                    title: 'No Active Tuition Yet',
                    message:
                        'Confirmed or active matches from your tuition requirements will appear here automatically.',
                    actionLabel: 'View My Matches',
                    onAction: () => context.push(UserRoutePaths.parentMatches),
                  ),
                );
              }

              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final match in active) ...[
                    _ActiveTuitionCard(
                      match: match,
                      onOpenMatch: () => context.push(
                        UserRoutePaths.parentMatchDetailPath(match.matchId),
                      ),
                      onMessage: () =>
                          context.go(UserRoutePaths.parentMessages),
                    ),
                    const SizedBox(height: AppSpacing.md),
                  ],
                  const AppCard(
                    title: 'Attendance, Progress & Payments',
                    subtitle: 'Backend support status',
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _UnavailableRow(
                          icon: Icons.fact_check_outlined,
                          title: 'Attendance Tracking',
                          note: 'No attendance table in current V1.6.3 schema.',
                        ),
                        Divider(height: AppSpacing.md),
                        _UnavailableRow(
                          icon: Icons.trending_up_rounded,
                          title: 'Learning Progress',
                          note:
                              'Academic progress tracking is not yet supported.',
                        ),
                        Divider(height: AppSpacing.md),
                        _UnavailableRow(
                          icon: Icons.payments_outlined,
                          title: 'Recurring Tuition Fee Ledger',
                          note:
                              'Parent tuition fee schedules are not stored in the current schema.',
                        ),
                        Divider(height: AppSpacing.md),
                        _UnavailableRow(
                          icon: Icons.folder_outlined,
                          title: 'Study Material Sharing',
                          note: 'Use Messages for approved match discussions.',
                        ),
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _ActiveTuitionCard extends StatelessWidget {
  const _ActiveTuitionCard({
    required this.match,
    required this.onOpenMatch,
    required this.onMessage,
  });

  final ParentMatchSummary match;
  final VoidCallback onOpenMatch;
  final VoidCallback onMessage;

  @override
  Widget build(BuildContext context) {
    final tutorName = match.teacherSummary?.fullName.trim().isNotEmpty == true
        ? match.teacherSummary!.fullName
        : 'Assigned Tutor';

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFF3E4EA)),
        boxShadow: [
          BoxShadow(
            color: AppColors.navy.withValues(alpha: 0.05),
            blurRadius: 14,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Phase3TutorAvatar(
                name: tutorName,
                size: 64,
                verified: true,
              ),
              const SizedBox(width: AppSpacing.md - 2),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      tutorName,
                      style: AppTypography.titleSmall.copyWith(
                        color: AppColors.navy,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    if (match.requirementGrade != null)
                      Text(
                        match.requirementSubjects.isNotEmpty
                            ? '${match.requirementGrade} · ${match.requirementSubjects.join(', ')}'
                            : match.requirementGrade!,
                        style: AppTypography.bodySmall.copyWith(
                          color: const Color(0xFF475569),
                        ),
                      ),
                  ],
                ),
              ),
              AppBadge(
                label: match.status == 'active'
                    ? 'Active Tuition'
                    : 'Contact Unlocked',
                variant: AppBadgeVariant.success,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: onMessage,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.navy,
                    side: const BorderSide(color: Color(0xFFE2E8F0)),
                    shape: const StadiumBorder(),
                  ),
                  icon: const Icon(
                    Icons.chat_bubble_outline_rounded,
                    color: AppColors.primary,
                    size: 16,
                  ),
                  label: const Text('Message'),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: FilledButton(
                  onPressed: onOpenMatch,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    shape: const StadiumBorder(),
                  ),
                  child: const Text('View Match'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _UnavailableRow extends StatelessWidget {
  const _UnavailableRow({
    required this.icon,
    required this.title,
    required this.note,
  });

  final IconData icon;
  final String title;
  final String note;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: const Color(0xFF64748B)),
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
              Text(
                note,
                style: AppTypography.bodySmall.copyWith(
                  color: const Color(0xFF64748B),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
