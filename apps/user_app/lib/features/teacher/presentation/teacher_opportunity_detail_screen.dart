import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hometutorly_design_system/hometutorly_design_system.dart';
import 'package:hometutorly_routing/hometutorly_routing.dart';

import '../../../app/router/user_router.dart';
import '../../../shared/widgets/user_shell_scaffold.dart';
import '../application/teacher_providers.dart';
import '../domain/teacher_models.dart';

/// Displays non-PII details of a single `open` tuition requirement while
/// respecting `C-02` fail-closed matching boundaries and RLS contact privacy.
class TeacherOpportunityDetailScreen extends ConsumerWidget {
  /// Creates a [TeacherOpportunityDetailScreen].
  const TeacherOpportunityDetailScreen({
    required this.requirementId,
    super.key,
  });

  /// Target `public.tuition_requirements.id`.
  final String requirementId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final detailAsync =
        ref.watch(teacherOpportunityDetailProvider(requirementId));

    return UserShellScaffold(
      title: 'Opportunity Details',
      roleLabel: 'Teacher',
      activeRoutePath: UserRoutePaths.teacherOpportunities,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            alignment: WrapAlignment.spaceBetween,
            children: [
              AppOutlinedButton(
                label: 'All Opportunities',
                icon: Icons.arrow_back_outlined,
                onPressed: () => context.canPop()
                    ? context.pop()
                    : context.go(UserRoutePaths.teacherOpportunities),
              ),
              SecondaryButton(
                label: 'Check My Matches',
                icon: Icons.handshake_outlined,
                onPressed: () => context.go(UserRoutePaths.teacherMatches),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          detailAsync.when(
            loading: () => const AppSkeletonList(),
            error: (error, _) => AppErrorState(
              title: 'Opportunity Unavailable',
              message: error is TeacherApiException
                  ? error.message
                  : 'This tuition requirement is no longer open or unavailable.',
              onRetry: () => ref.invalidate(
                teacherOpportunityDetailProvider(requirementId),
              ),
            ),
            data: (item) => _OpportunityDetailBody(opportunity: item),
          ),
        ],
      ),
    );
  }
}

class _OpportunityDetailBody extends StatelessWidget {
  const _OpportunityDetailBody({required this.opportunity});

  final TuitionOpportunity opportunity;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const AppStatusBanner(
          title: 'Matching & Privacy Policy (C-02)',
          message:
              'Direct self-applying or match initiation by tutors is disabled pending C-02 approval. Parent identity and contact stay hidden until assigned and unlocked.',
        ),
        const SizedBox(height: AppSpacing.lg),
        AppCard(
          elevated: true,
          title: opportunity.studentGrade,
          subtitle: opportunity.board != null && opportunity.board!.isNotEmpty
              ? 'Curriculum: ${opportunity.board}'
              : 'Curriculum flexible',
          trailing: const AppBadge(
            label: 'Open Requirement',
            variant: AppBadgeVariant.success,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (opportunity.subjects.isNotEmpty) ...[
                const Text(
                  'Subjects Requested',
                  style: AppTypography.labelLarge,
                ),
                const SizedBox(height: AppSpacing.xs),
                Wrap(
                  spacing: AppSpacing.xs,
                  runSpacing: AppSpacing.xs,
                  children: [
                    for (final s in opportunity.subjects) Chip(label: Text(s)),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
              ],
              _DetailLine(
                label: 'Mode',
                value: opportunity.mode ?? 'Not specified',
              ),
              _DetailLine(
                label: 'Frequency',
                value: opportunity.sessionsPerWeek != null
                    ? '${opportunity.sessionsPerWeek} sessions / week'
                    : 'Flexible',
              ),
              _DetailLine(
                label: 'Preferred Days',
                value: opportunity.preferredDays.isEmpty
                    ? 'Flexible'
                    : opportunity.preferredDays
                        .map(teacherWeekdayLabel)
                        .join(', '),
              ),
              if (opportunity.preferredTimeSlot != null &&
                  opportunity.preferredTimeSlot!.isNotEmpty)
                _DetailLine(
                  label: 'Time Slot',
                  value: opportunity.preferredTimeSlot!,
                ),
              if (opportunity.preferredGender != null &&
                  opportunity.preferredGender!.isNotEmpty)
                _DetailLine(
                  label: 'Tutor Gender Pref',
                  value: opportunity.preferredGender!,
                ),
              if (opportunity.preferredLanguage != null &&
                  opportunity.preferredLanguage!.isNotEmpty)
                _DetailLine(
                  label: 'Language Pref',
                  value: opportunity.preferredLanguage!,
                ),
              _DetailLine(
                label: 'Budget Range',
                value: _formatBudget(
                  opportunity.budgetMin,
                  opportunity.budgetMax,
                ),
              ),
              if (opportunity.notes != null &&
                  opportunity.notes!.trim().isNotEmpty)
                _DetailLine(
                  label: 'Learning Notes',
                  value: opportunity.notes!.trim(),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _DetailLine extends StatelessWidget {
  const _DetailLine({required this.label, required this.value});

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
            width: 132,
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

String _formatBudget(double? min, double? max) {
  if (min != null && max != null) {
    return '₹${min.toStringAsFixed(0)} – ₹${max.toStringAsFixed(0)}';
  }
  if (min != null) return 'From ₹${min.toStringAsFixed(0)}';
  if (max != null) return 'Up to ₹${max.toStringAsFixed(0)}';
  return 'Flexible';
}
