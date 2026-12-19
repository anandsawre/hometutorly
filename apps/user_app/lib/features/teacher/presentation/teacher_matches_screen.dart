import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hometutorly_design_system/hometutorly_design_system.dart';
import 'package:hometutorly_routing/hometutorly_routing.dart';

import '../../../app/router/user_router.dart';
import '../../../shared/widgets/user_shell_scaffold.dart';
import '../application/teacher_providers.dart';
import '../application/teacher_unlock_controller.dart';
import '../domain/teacher_models.dart';
import '../domain/teacher_unlock_models.dart';

enum _TeacherMatchFilter {
  all('All'),
  ready('Ready to Unlock'),
  unlocked('Unlocked');

  const _TeacherMatchFilter(this.label);

  final String label;
}

/// Displays matched tuition requirements assigned to the authenticated Teacher,
/// immutable match history (`match_status_history`), fail-closed `C-02` notice,
/// and entry points into the Razorpay contact unlock workflow.
class TeacherMatchesScreen extends ConsumerStatefulWidget {
  /// Creates a [TeacherMatchesScreen].
  const TeacherMatchesScreen({super.key});

  @override
  ConsumerState<TeacherMatchesScreen> createState() =>
      _TeacherMatchesScreenState();
}

class _TeacherMatchesScreenState extends ConsumerState<TeacherMatchesScreen> {
  _TeacherMatchFilter _filter = _TeacherMatchFilter.all;

  @override
  Widget build(BuildContext context) {
    final overviewAsync = ref.watch(teacherUnlockOverviewProvider);

    return UserShellScaffold(
      title: 'Matched Tuitions',
      roleLabel: 'Teacher',
      activeRoutePath: UserRoutePaths.teacherMatches,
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
                onPressed: () {
                  if (context.canPop()) {
                    context.pop();
                  } else {
                    context.go(UserRoutePaths.teacherHome);
                  }
                },
              ),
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
            data: (overview) => _MatchesContent(
              overview: overview,
              filter: _filter,
              onFilterChanged: (next) => setState(() => _filter = next),
            ),
          ),
        ],
      ),
    );
  }
}

class _MatchesContent extends StatelessWidget {
  const _MatchesContent({
    required this.overview,
    required this.filter,
    required this.onFilterChanged,
  });

  final TeacherUnlockOverview overview;
  final _TeacherMatchFilter filter;
  final ValueChanged<_TeacherMatchFilter> onFilterChanged;

  @override
  Widget build(BuildContext context) {
    final themeExt = context.appTheme;
    final visibleMatches = switch (filter) {
      _TeacherMatchFilter.all => overview.matches,
      _TeacherMatchFilter.ready => overview.matches
          .where((m) => !m.isUnlocked && m.isStatusEligibleForUnlock)
          .toList(),
      _TeacherMatchFilter.unlocked =>
        overview.matches.where((m) => m.isUnlocked).toList(),
    };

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
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Current status: ${overview.verificationStatus.name}. '
                  'Complete verification review before initiating contact unlock payments.',
                  style: AppTypography.bodySmall.copyWith(
                    color: themeExt.textSecondary,
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Align(
                  alignment: Alignment.centerLeft,
                  child: AppOutlinedButton(
                    label: 'Open Verification & Documents',
                    icon: Icons.verified_user_outlined,
                    onPressed: () =>
                        context.push(UserRoutePaths.teacherDocuments),
                  ),
                ),
              ],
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
        else ...[
          const AppStatusBanner(
            title: 'Match Actions Policy (C-02)',
            message:
                'Direct Accept/Reject transitions by Teachers are disabled pending C-02 business approval. Use Unlock Contact to verify payment and access Parent contact details.',
          ),
          const SizedBox(height: AppSpacing.md),
          Wrap(
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xs,
            children: [
              for (final option in _TeacherMatchFilter.values)
                FilterChip(
                  label: Text(option.label),
                  selected: filter == option,
                  onSelected: (_) => onFilterChanged(option),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          if (visibleMatches.isEmpty)
            AppCard(
              child: AppEmptyState(
                icon: Icons.filter_alt_off_outlined,
                title: 'No ${filter.label} Matches',
                message: 'No assigned matches fit this status filter.',
                actionLabel: 'Show All Matches',
                onAction: () => onFilterChanged(_TeacherMatchFilter.all),
              ),
            )
          else
            for (final match in visibleMatches) ...[
              _MatchListCard(
                match: match,
                isApprovedTeacher: overview.isApprovedTeacher,
              ),
              const SizedBox(height: AppSpacing.md),
            ],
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

  Future<void> _showHistoryDialog(BuildContext context) async {
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => _MatchHistoryDialog(matchId: match.matchId),
    );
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
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              PrimaryButton(
                label:
                    match.isUnlocked ? 'View Parent Contact' : 'Unlock Contact',
                icon: match.isUnlocked
                    ? Icons.contact_phone_outlined
                    : Icons.lock_open_outlined,
                onPressed: () => context.push(
                  UserRoutePaths.teacherMatchUnlockPath(match.matchId),
                ),
              ),
              AppOutlinedButton(
                label: 'Status History',
                icon: Icons.timeline_outlined,
                onPressed: () => _showHistoryDialog(context),
              ),
            ],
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

class _MatchHistoryDialog extends ConsumerWidget {
  const _MatchHistoryDialog({required this.matchId});

  final String matchId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final historyAsync = ref.watch(teacherMatchHistoryProvider(matchId));

    return AlertDialog(
      title: const Text('Match Status History'),
      content: SizedBox(
        width: 360,
        child: historyAsync.when(
          loading: () => const SizedBox(
            height: 80,
            child: Center(child: CircularProgressIndicator()),
          ),
          error: (error, _) => Text(
            error is TeacherApiException
                ? error.message
                : 'Unable to load status timeline.',
            style: AppTypography.bodySmall,
          ),
          data: (entries) {
            if (entries.isEmpty) {
              return const Text(
                'No transition audit entries recorded for this match yet.',
                style: AppTypography.bodySmall,
              );
            }
            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final entry in entries) ...[
                  Text(
                    entry.fromStatus == null
                        ? entry.toStatus
                        : '${entry.fromStatus} → ${entry.toStatus}',
                    style: AppTypography.labelLarge,
                  ),
                  if (entry.reason != null && entry.reason!.trim().isNotEmpty)
                    Text(
                      entry.reason!.trim(),
                      style: AppTypography.bodySmall,
                    ),
                  const SizedBox(height: AppSpacing.sm),
                ],
              ],
            );
          },
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Close'),
        ),
      ],
    );
  }
}
