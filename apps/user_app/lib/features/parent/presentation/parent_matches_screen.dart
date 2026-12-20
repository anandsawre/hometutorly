import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hometutorly_design_system/hometutorly_design_system.dart';
import 'package:hometutorly_routing/hometutorly_routing.dart';

import '../../../app/router/user_router.dart';
import '../../../shared/widgets/user_shell_scaffold.dart';
import '../application/parent_phase3_providers.dart';
import '../application/parent_providers.dart';
import '../domain/parent_models.dart';
import 'widgets/parent_phase3_components.dart';

enum _MatchSortMode {
  recent('Default Order'),
  city('City (A–Z)');

  const _MatchSortMode(this.label);
  final String label;
}

/// Phase 3 Matched Tutors screen matching Reference Image 10.
///
/// Strictly preserves:
/// - Only tutors actually returned by `parentMatchesProvider`.
/// - No invented ranking scores or recommendation formulas.
/// - Pending `C-02` participant transition boundaries.
/// - No private contact PII exposure before authorized contact unlock.
class ParentMatchesScreen extends ConsumerStatefulWidget {
  /// Creates a [ParentMatchesScreen].
  const ParentMatchesScreen({super.key});

  @override
  ConsumerState<ParentMatchesScreen> createState() =>
      _ParentMatchesScreenState();
}

class _ParentMatchesScreenState extends ConsumerState<ParentMatchesScreen> {
  _MatchSortMode _sortMode = _MatchSortMode.recent;
  String? _statusFilter;

  void _toggleCompare(String teacherId) {
    final ok = ref.read(compareTutorIdsProvider.notifier).toggle(teacherId);
    if (!ok && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'You can compare up to ${CompareTutorIdsNotifier.maxSelected} tutors at once.',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final matchesAsync = ref.watch(parentMatchesProvider);
    final selectedIds = ref.watch(compareTutorIdsProvider);

    return UserShellScaffold(
      title: 'Matched Tutors',
      roleLabel: 'Parent',
      activeRoutePath: UserRoutePaths.parentRequirements,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header row with count.
          matchesAsync.maybeWhen(
            data: (matches) => Row(
              children: [
                const Icon(
                  Icons.people_alt_outlined,
                  color: AppColors.primary,
                  size: 24,
                ),
                const SizedBox(width: AppSpacing.xs + 2),
                Expanded(
                  child: Text(
                    'Matched Tutors (${matches.length})',
                    style: AppTypography.headlineSmall.copyWith(
                      color: AppColors.navy,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.3,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Saved Tutors',
                  onPressed: () =>
                      context.push(UserRoutePaths.parentSavedTutors),
                  icon: const Icon(
                    Icons.favorite_border_rounded,
                    color: AppColors.primary,
                  ),
                ),
              ],
            ),
            orElse: () => Text(
              'Matched Tutors',
              style: AppTypography.headlineSmall.copyWith(
                color: AppColors.navy,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            'Tutors paired with your tuition requirements by the platform.',
            style: AppTypography.bodySmall.copyWith(
              color: const Color(0xFF64748B),
            ),
          ),
          const SizedBox(height: AppSpacing.md),

          // Filter + Sort + Compare action bar matching Ref 10.
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              PopupMenuButton<String?>(
                tooltip: 'Filter by match status',
                onSelected: (value) => setState(() => _statusFilter = value),
                itemBuilder: (context) => const [
                  PopupMenuItem<String?>(
                    child: Text('All Statuses'),
                  ),
                  PopupMenuItem<String?>(
                    value: 'proposed',
                    child: Text('Proposed'),
                  ),
                  PopupMenuItem<String?>(
                    value: 'contact_unlocked',
                    child: Text('Contact Unlocked'),
                  ),
                  PopupMenuItem<String?>(
                    value: 'active',
                    child: Text('Active'),
                  ),
                ],
                child: _ActionPill(
                  icon: Icons.filter_list_rounded,
                  label: _statusFilter == null
                      ? 'Filter'
                      : _formatMatchStatus(_statusFilter!),
                  active: _statusFilter != null,
                ),
              ),
              PopupMenuButton<_MatchSortMode>(
                tooltip: 'Sort matched tutors',
                onSelected: (value) => setState(() => _sortMode = value),
                itemBuilder: (context) => [
                  for (final mode in _MatchSortMode.values)
                    PopupMenuItem<_MatchSortMode>(
                      value: mode,
                      child: Text(mode.label),
                    ),
                ],
                child: _ActionPill(
                  icon: Icons.swap_vert_rounded,
                  label: 'Sort: ${_sortMode.label}',
                ),
              ),
              InkWell(
                borderRadius: BorderRadius.circular(999),
                onTap: () => context.push(UserRoutePaths.parentCompareTutors),
                child: _ActionPill(
                  icon: Icons.compare_arrows_rounded,
                  label: 'Compare (${selectedIds.length})',
                  active: selectedIds.isNotEmpty,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),

          // C-02 pending transition notice preserved verbatim in intent.
          const AppStatusBanner(
            title: 'Participant Actions Pending Approval (C-02)',
            message:
                'Match status updates are controlled by platform operations. Direct Parent/Teacher match transitions remain disabled pending C-02 approval.',
          ),
          const SizedBox(height: AppSpacing.md),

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
              var filtered = _statusFilter == null
                  ? List<ParentMatchSummary>.from(matches)
                  : matches
                      .where((m) => m.status == _statusFilter)
                      .toList(growable: false);

              if (_sortMode == _MatchSortMode.city) {
                filtered = List<ParentMatchSummary>.from(filtered)
                  ..sort((a, b) {
                    final ac = a.teacherSummary?.baseCity ?? 'zzz';
                    final bc = b.teacherSummary?.baseCity ?? 'zzz';
                    return ac.toLowerCase().compareTo(bc.toLowerCase());
                  });
              }

              if (filtered.isEmpty) {
                return AppCard(
                  child: AppEmptyState(
                    icon: Icons.handshake_outlined,
                    title: 'No Matches Yet',
                    message: _statusFilter != null
                        ? 'No matches found for the selected status filter.'
                        : 'When a verified tutor is paired with one of your open tuition requirements, it will appear here.',
                    actionLabel: _statusFilter != null
                        ? 'Clear Filter'
                        : 'Browse Approved Tutors',
                    onAction: _statusFilter != null
                        ? () => setState(() => _statusFilter = null)
                        : () => context.go(UserRoutePaths.parentFindTeachers),
                  ),
                );
              }

              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final match in filtered) ...[
                    _MatchTutorCard(
                      match: match,
                      isSelected: match.teacherSummary?.teacherId != null &&
                          selectedIds.contains(
                            match.teacherSummary!.teacherId,
                          ),
                      onToggleSelect: match.teacherSummary?.teacherId != null
                          ? () =>
                              _toggleCompare(match.teacherSummary!.teacherId)
                          : null,
                      onOpenMatch: () => context.push(
                        UserRoutePaths.parentMatchDetailPath(match.matchId),
                      ),
                      onChat: () => context.go(UserRoutePaths.parentMessages),
                    ),
                    const SizedBox(height: AppSpacing.md),
                  ],
                  if (selectedIds.isNotEmpty) ...[
                    const SizedBox(height: AppSpacing.xs),
                    _CompareSelectionBar(
                      selectedCount: selectedIds.length,
                      onClear: () =>
                          ref.read(compareTutorIdsProvider.notifier).clear(),
                      onCompare: () =>
                          context.push(UserRoutePaths.parentCompareTutors),
                    ),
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

class _ActionPill extends StatelessWidget {
  const _ActionPill({
    required this.icon,
    required this.label,
    this.active = false,
  });

  final IconData icon;
  final String label;
  final bool active;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: active ? AppColors.surface : Colors.white,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: active ? AppColors.primary : const Color(0xFFE2E8F0),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            size: 16,
            color: active ? AppColors.primary : AppColors.navy,
          ),
          const SizedBox(width: 5),
          Text(
            label,
            style: AppTypography.labelSmall.copyWith(
              color: active ? AppColors.primary : AppColors.navy,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _MatchTutorCard extends StatelessWidget {
  const _MatchTutorCard({
    required this.match,
    required this.isSelected,
    required this.onOpenMatch,
    required this.onChat,
    this.onToggleSelect,
  });

  final ParentMatchSummary match;
  final bool isSelected;
  final VoidCallback? onToggleSelect;
  final VoidCallback onOpenMatch;
  final VoidCallback onChat;

  @override
  Widget build(BuildContext context) {
    final teacherName = match.teacherSummary?.fullName.trim().isNotEmpty == true
        ? match.teacherSummary!.fullName
        : 'Assigned Tutor';
    final requirementLabel = match.requirementGrade?.trim().isNotEmpty == true
        ? match.requirementGrade!
        : 'Tuition Requirement';
    final isVerified =
        match.status == 'active' || match.status == 'contact_unlocked';
    final city = match.teacherSummary?.baseCity?.trim();

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isSelected ? AppColors.primary : const Color(0xFFF1E4EA),
          width: isSelected ? 1.5 : 1.0,
        ),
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
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (onToggleSelect != null)
                Padding(
                  padding: const EdgeInsets.only(right: 6, top: 4),
                  child: SizedBox(
                    width: 24,
                    height: 24,
                    child: Checkbox(
                      value: isSelected,
                      activeColor: AppColors.primary,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(6),
                      ),
                      onChanged: (_) => onToggleSelect!(),
                    ),
                  ),
                ),
              Phase3TutorAvatar(
                name: teacherName,
                size: 68,
                verified: isVerified,
              ),
              const SizedBox(width: AppSpacing.md - 2),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            teacherName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.titleSmall.copyWith(
                              color: AppColors.navy,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        AppBadge(
                          label: _formatMatchStatus(match.status),
                          variant: _matchStatusVariant(match.status),
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      match.requirementSubjects.isNotEmpty
                          ? '$requirementLabel · ${match.requirementSubjects.join(', ')}'
                          : requirementLabel,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.bodySmall.copyWith(
                        color: const Color(0xFF475569),
                      ),
                    ),
                    if (city != null && city.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          const Icon(
                            Icons.location_on_outlined,
                            size: 14,
                            color: AppColors.primary,
                          ),
                          const SizedBox(width: 3),
                          Flexible(
                            child: Text(
                              city,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTypography.labelSmall.copyWith(
                                color: const Color(0xFF64748B),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm + 2),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.xs,
            alignment: WrapAlignment.end,
            children: [
              OutlinedButton.icon(
                onPressed: onChat,
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.navy,
                  side: const BorderSide(color: Color(0xFFE2E8F0)),
                  shape: const StadiumBorder(),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  textStyle: AppTypography.labelSmall.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                icon: const Icon(
                  Icons.chat_bubble_outline_rounded,
                  color: AppColors.primary,
                  size: 16,
                ),
                label: const Text('Chat'),
              ),
              FilledButton(
                onPressed: onOpenMatch,
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  shape: const StadiumBorder(),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  textStyle: AppTypography.labelSmall.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                child: const Text('View Match'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CompareSelectionBar extends StatelessWidget {
  const _CompareSelectionBar({
    required this.selectedCount,
    required this.onClear,
    required this.onCompare,
  });

  final int selectedCount;
  final VoidCallback onClear;
  final VoidCallback onCompare;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm + 2,
      ),
      decoration: BoxDecoration(
        color: AppColors.navy,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: AppColors.navy.withValues(alpha: 0.2),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$selectedCount Tutor${selectedCount == 1 ? '' : 's'} Selected',
                  style: AppTypography.labelLarge.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                TextButton(
                  onPressed: onClear,
                  style: TextButton.styleFrom(
                    foregroundColor: const Color(0xFFFBCFE8),
                    padding: EdgeInsets.zero,
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: const Text('Clear selection'),
                ),
              ],
            ),
          ),
          FilledButton.icon(
            onPressed: onCompare,
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              shape: const StadiumBorder(),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            ),
            icon: const Icon(Icons.balance_rounded, size: 18),
            label: const Text('Compare Tutors'),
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
