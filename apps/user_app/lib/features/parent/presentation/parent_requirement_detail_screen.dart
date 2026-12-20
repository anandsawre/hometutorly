import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hometutorly_core/hometutorly_core.dart';
import 'package:hometutorly_design_system/hometutorly_design_system.dart';
import 'package:hometutorly_routing/hometutorly_routing.dart';

import '../../../app/router/user_router.dart';
import '../../authentication/presentation/widgets/home_tutorly_entry_components.dart';
import '../../authentication/presentation/widgets/phase_2_auth_payment_components.dart';
import '../application/parent_phase3_providers.dart';
import '../application/parent_providers.dart';
import '../domain/parent_models.dart';

enum _RequirementDetailTab { details, matchedTutors, messages, activity }

/// Phase 4A pixel-faithful native Flutter implementation of Ref 19
/// (`19_Requirement_Details(1).webp`).
///
/// Strictly preserves:
/// - Route `/parent/requirements/:reqId` and Parent RBAC.
/// - Real backend data via `parentRequirementDetailProvider` &
///   `parentMatchesProvider` (zero fabricated counts, views, messages, dates,
///   or fees).
/// - Existing authorized status transitions (`draft -> open`, `open/matched ->
///   paused`, `paused -> open`, `-> closed`, and draft deletion).
class ParentRequirementDetailScreen extends ConsumerStatefulWidget {
  /// Creates a [ParentRequirementDetailScreen].
  const ParentRequirementDetailScreen({
    required this.requirementId,
    super.key,
  });

  /// Target `tuition_requirements.id`.
  final String requirementId;

  @override
  ConsumerState<ParentRequirementDetailScreen> createState() =>
      _ParentRequirementDetailScreenState();
}

class _ParentRequirementDetailScreenState
    extends ConsumerState<ParentRequirementDetailScreen> {
  _RequirementDetailTab _activeTab = _RequirementDetailTab.details;
  bool _isUpdating = false;
  String? _errorMessage;

  Future<void> _updateStatus(RequirementStatus nextStatus) async {
    if (nextStatus == RequirementStatus.closed) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Close Tuition Requirement?'),
          content: const Text(
            'Closing this requirement stops further matching updates for it. Do you want to continue?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Close Requirement'),
            ),
          ],
        ),
      );
      if (confirmed != true || !mounted) return;
    }

    setState(() {
      _isUpdating = true;
      _errorMessage = null;
    });
    try {
      await ref
          .read(parentActionsControllerProvider)
          .updateRequirementStatus(widget.requirementId, nextStatus);
    } on AppException catch (error) {
      if (mounted) setState(() => _errorMessage = error.message);
    } finally {
      if (mounted) setState(() => _isUpdating = false);
    }
  }

  Future<void> _deleteDraft() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete Draft Requirement?'),
        content: const Text(
          'Only draft requirements can be permanently deleted. This action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Delete Draft'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() {
      _isUpdating = true;
      _errorMessage = null;
    });
    try {
      await ref
          .read(parentActionsControllerProvider)
          .deleteDraftRequirement(widget.requirementId);
      if (mounted) {
        context.go(UserRoutePaths.parentRequirements);
      }
    } on AppException catch (error) {
      if (mounted) {
        setState(() {
          _isUpdating = false;
          _errorMessage = error.message;
        });
      }
    }
  }

  void _navigateBack() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(UserRoutePaths.parentRequirements);
    }
  }

  @override
  Widget build(BuildContext context) {
    final detailAsync =
        ref.watch(parentRequirementDetailProvider(widget.requirementId));
    final matchesAsync = ref.watch(parentMatchesProvider);
    final savedCount = ref.watch(savedTutorIdsProvider).length;

    final reqMatches = matchesAsync.maybeWhen(
      data: (list) => list
          .where((m) => m.requirementId == widget.requirementId)
          .toList(growable: false),
      orElse: () => const <ParentMatchSummary>[],
    );

    return Scaffold(
      backgroundColor: Colors.white,
      body: Stack(
        children: [
          // Soft top pink wash matching Ref 19.
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: 150,
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      const Color(0xFFFFE6F0).withValues(alpha: 0.65),
                      Colors.white.withValues(alpha: 0),
                    ],
                  ),
                ),
              ),
            ),
          ),
          // Decorative bottom pink wave matching Ref 19.
          const Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: EntryBottomCornerWave(height: 52),
          ),
          SafeArea(
            child: Column(
              children: [
                // Top branded navigation header matching Ref 19.
                Phase2BrandAppBar(
                  onBack: _navigateBack,
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        tooltip: 'Saved Tutors',
                        onPressed: () =>
                            context.push(UserRoutePaths.parentSavedTutors),
                        icon: const Icon(
                          Icons.favorite_border_rounded,
                          color: AppColors.primary,
                          size: 22,
                        ),
                      ),
                      PopupMenuButton<String>(
                        tooltip: 'More options',
                        icon: const Icon(
                          Icons.more_vert_rounded,
                          color: AppColors.primary,
                          size: 22,
                        ),
                        onSelected: (value) {
                          if (value == 'all') {
                            context.go(UserRoutePaths.parentRequirements);
                          } else if (value == 'edit') {
                            context.push(
                              UserRoutePaths.parentRequirementEditPath(
                                widget.requirementId,
                              ),
                            );
                          }
                        },
                        itemBuilder: (context) => const [
                          PopupMenuItem<String>(
                            value: 'all',
                            child: Text('All Requirements'),
                          ),
                          PopupMenuItem<String>(
                            value: 'edit',
                            child: Text('Edit Requirement'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: detailAsync.when(
                    loading: () => const Padding(
                      padding: EdgeInsets.all(AppSpacing.lg),
                      child: AppSkeletonList(),
                    ),
                    error: (error, _) => Padding(
                      padding: const EdgeInsets.all(AppSpacing.lg),
                      child: AppErrorState(
                        title: 'Requirement Not Found',
                        message: error is ParentApiException
                            ? error.message
                            : 'Could not retrieve details for this tuition requirement.',
                        onRetry: () => ref.invalidate(
                          parentRequirementDetailProvider(widget.requirementId),
                        ),
                      ),
                    ),
                    data: (req) => _buildContent(
                      context,
                      req,
                      reqMatches: reqMatches,
                      savedCount: savedCount,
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

  Widget _buildContent(
    BuildContext context,
    TuitionRequirement req, {
    required List<ParentMatchSummary> reqMatches,
    required int savedCount,
  }) {
    final prefs = req.preferences;
    final titleText = req.subjects.isNotEmpty
        ? '${req.studentGrade} – ${req.subjects.join(', ')}'
        : req.studentGrade;

    final sortedDays = (prefs?.preferredDays ?? const <int>[]).toList()..sort();
    final shortDays = sortedDays.isNotEmpty
        ? sortedDays.map((d) => weekdayLabel(d).substring(0, 3)).join(', ')
        : 'Flexible';
    final timeSlotText = prefs?.preferredTimeSlot?.trim().isNotEmpty == true
        ? prefs!.preferredTimeSlot!.trim()
        : 'Flexible';

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.xs,
        AppSpacing.md,
        AppSpacing.xl + 10,
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Heading block matching Ref 19.
              Text(
                'Requirement Details',
                style: AppTypography.headlineSmall.copyWith(
                  color: AppColors.navy,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.4,
                  fontSize: 23,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                'Complete details and tutor activity for this request.',
                style: AppTypography.bodySmall.copyWith(
                  color: const Color(0xFF475569),
                  fontSize: 13,
                ),
              ),
              const SizedBox(height: AppSpacing.md - 2),

              if (_errorMessage != null) ...[
                AppStatusBanner(
                  variant: AppBadgeVariant.error,
                  message: _errorMessage!,
                ),
                const SizedBox(height: AppSpacing.sm),
              ],

              // Requirement summary card + 4-column statistics strip.
              _SummaryCardWithStats(
                req: req,
                titleText: titleText,
                shortDays: shortDays,
                timeSlotText: timeSlotText,
                matchedCount: reqMatches.length,
                savedCount: savedCount,
              ),
              const SizedBox(height: AppSpacing.md),

              // 4-tab pill navigation bar matching Ref 19.
              _FourTabBar(
                activeTab: _activeTab,
                matchedCount: reqMatches.length,
                onSelect: (tab) => setState(() => _activeTab = tab),
              ),
              const SizedBox(height: AppSpacing.md - 2),

              // Active tab panel.
              switch (_activeTab) {
                _RequirementDetailTab.details => _RequirementInfoCard(
                    req: req,
                    shortDays: shortDays,
                    timeSlotText: timeSlotText,
                    onEdit: req.status != RequirementStatus.closed &&
                            !_isUpdating
                        ? () => context.push(
                              UserRoutePaths.parentRequirementEditPath(req.id),
                            )
                        : null,
                  ),
                _RequirementDetailTab.matchedTutors => _MatchedTutorsTabPanel(
                    matches: reqMatches,
                    onOpenMatch: (matchId) => context.push(
                      UserRoutePaths.parentMatchDetailPath(matchId),
                    ),
                    onBrowseTutors: () =>
                        context.go(UserRoutePaths.parentFindTeachers),
                  ),
                _RequirementDetailTab.messages => _MessagesTabPanel(
                    onOpenMessages: () =>
                        context.go(UserRoutePaths.parentMessages),
                  ),
                _RequirementDetailTab.activity => _ActivityTabPanel(
                    req: req,
                    matchesCount: reqMatches.length,
                  ),
              },
              const SizedBox(height: AppSpacing.lg),

              // Two large bottom pill action buttons matching Ref 19.
              _BottomActionRow(
                req: req,
                isUpdating: _isUpdating,
                onEdit: () => context.push(
                  UserRoutePaths.parentRequirementEditPath(req.id),
                ),
                onPause: () => _updateStatus(RequirementStatus.paused),
                onClose: () => _updateStatus(RequirementStatus.closed),
                onPublishOrReopen: () => _updateStatus(RequirementStatus.open),
                onDeleteDraft: _deleteDraft,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SummaryCardWithStats extends StatelessWidget {
  const _SummaryCardWithStats({
    required this.req,
    required this.titleText,
    required this.shortDays,
    required this.timeSlotText,
    required this.matchedCount,
    required this.savedCount,
  });

  final TuitionRequirement req;
  final String titleText;
  final String shortDays;
  final String timeSlotText;
  final int matchedCount;
  final int savedCount;

  @override
  Widget build(BuildContext context) {
    final locationText = req.addressSummary?.trim().isNotEmpty == true
        ? req.addressSummary!.trim()
        : 'Location not specified';

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md - 2),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFF3E4EA)),
        boxShadow: [
          BoxShadow(
            color: AppColors.navy.withValues(alpha: 0.05),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Pink tinted books tile matching Ref 19.
              Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  color: const Color(0xFFFFEEF4),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(
                  Icons.auto_stories_outlined,
                  color: AppColors.primary,
                  size: 26,
                ),
              ),
              const SizedBox(width: AppSpacing.sm + 2),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            titleText,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.titleSmall.copyWith(
                              color: AppColors.navy,
                              fontWeight: FontWeight.w800,
                              fontSize: 15,
                              height: 1.2,
                            ),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        _StatusDotPill(status: req.status),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        const Icon(
                          Icons.location_on_rounded,
                          color: AppColors.primary,
                          size: 14,
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            locationText,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.labelSmall.copyWith(
                              color: const Color(0xFF475569),
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Wrap(
                      spacing: AppSpacing.md,
                      runSpacing: 2,
                      children: [
                        _MiniIconText(
                          icon: Icons.calendar_today_outlined,
                          text: shortDays,
                        ),
                        _MiniIconText(
                          icon: Icons.schedule_rounded,
                          text: timeSlotText,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm + 4),
          // 4-column soft-pink statistics strip matching Ref 19.
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.xs,
              vertical: AppSpacing.sm,
            ),
            decoration: BoxDecoration(
              color: const Color(0xFFFFF4F8),
              borderRadius: BorderRadius.circular(14),
            ),
            child: IntrinsicHeight(
              child: Row(
                children: [
                  Expanded(
                    child: _StatCell(
                      icon: Icons.people_outline_rounded,
                      value: '$matchedCount',
                      label: 'Matched\nTutors',
                    ),
                  ),
                  const _StatDivider(),
                  const Expanded(
                    child: _StatCell(
                      icon: Icons.chat_bubble_outline_rounded,
                      value: '—',
                      label: 'New\nMessages',
                    ),
                  ),
                  const _StatDivider(),
                  Expanded(
                    child: _StatCell(
                      icon: Icons.bookmark_border_rounded,
                      value: '$savedCount',
                      label: 'Saved\nTutors',
                    ),
                  ),
                  const _StatDivider(),
                  const Expanded(
                    child: _StatCell(
                      icon: Icons.visibility_outlined,
                      value: '—',
                      label: 'Total\nViews',
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusDotPill extends StatelessWidget {
  const _StatusDotPill({required this.status});

  final RequirementStatus status;

  @override
  Widget build(BuildContext context) {
    final (bg, fg, label) = switch (status) {
      RequirementStatus.open => (
          const Color(0xFFDCFCE7),
          const Color(0xFF15803D),
          'Active',
        ),
      RequirementStatus.matched => (
          const Color(0xFFFFEEF4),
          AppColors.primary,
          'Matched',
        ),
      RequirementStatus.paused => (
          const Color(0xFFFEF3C7),
          const Color(0xFFB45309),
          'Paused',
        ),
      RequirementStatus.closed => (
          const Color(0xFFFEE2E2),
          const Color(0xFFDC2626),
          'Closed',
        ),
      RequirementStatus.draft => (
          const Color(0xFFE0ECFF),
          AppColors.secondary,
          'Draft',
        ),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: fg, shape: BoxShape.circle),
          ),
          const SizedBox(width: 4),
          Text(
            label,
            style: AppTypography.labelSmall.copyWith(
              color: fg,
              fontWeight: FontWeight.w700,
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }
}

class _MiniIconText extends StatelessWidget {
  const _MiniIconText({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 13, color: AppColors.primary),
        const SizedBox(width: 4),
        Text(
          text,
          style: AppTypography.labelSmall.copyWith(
            color: const Color(0xFF334155),
            fontSize: 11.5,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}

class _StatCell extends StatelessWidget {
  const _StatCell({
    required this.icon,
    required this.value,
    required this.label,
  });

  final IconData icon;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(icon, size: 17, color: AppColors.primary),
        const SizedBox(width: 4),
        Flexible(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                value,
                style: AppTypography.labelLarge.copyWith(
                  color: AppColors.navy,
                  fontWeight: FontWeight.w800,
                  height: 1.0,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                label,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.labelSmall.copyWith(
                  color: const Color(0xFF475569),
                  fontSize: 9.5,
                  height: 1.15,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _StatDivider extends StatelessWidget {
  const _StatDivider();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 1,
      margin: const EdgeInsets.symmetric(horizontal: 2, vertical: 4),
      color: const Color(0xFFF3CEDD),
    );
  }
}

class _FourTabBar extends StatelessWidget {
  const _FourTabBar({
    required this.activeTab,
    required this.matchedCount,
    required this.onSelect,
  });

  final _RequirementDetailTab activeTab;
  final int matchedCount;
  final ValueChanged<_RequirementDetailTab> onSelect;

  @override
  Widget build(BuildContext context) {
    final items = <(_RequirementDetailTab, String)>[
      (_RequirementDetailTab.details, 'Details'),
      (_RequirementDetailTab.matchedTutors, 'Matched Tutors ($matchedCount)'),
      (_RequirementDetailTab.messages, 'Messages'),
      (_RequirementDetailTab.activity, 'Activity'),
    ];

    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: const Color(0xFFEFF2F6)),
      ),
      child: Row(
        children: [
          for (final (tab, label) in items)
            Flexible(
              flex: tab == _RequirementDetailTab.matchedTutors ? 3 : 2,
              child: Material(
                color:
                    activeTab == tab ? AppColors.primary : Colors.transparent,
                borderRadius: BorderRadius.circular(999),
                child: InkWell(
                  borderRadius: BorderRadius.circular(999),
                  onTap: () => onSelect(tab),
                  child: Container(
                    alignment: Alignment.center,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 8,
                    ),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        label,
                        maxLines: 1,
                        style: AppTypography.labelSmall.copyWith(
                          color:
                              activeTab == tab ? Colors.white : AppColors.navy,
                          fontWeight: FontWeight.w700,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _RequirementInfoCard extends StatelessWidget {
  const _RequirementInfoCard({
    required this.req,
    required this.shortDays,
    required this.timeSlotText,
    this.onEdit,
  });

  final TuitionRequirement req;
  final String shortDays;
  final String timeSlotText;
  final VoidCallback? onEdit;

  @override
  Widget build(BuildContext context) {
    final prefs = req.preferences;
    final classSubjects = req.subjects.isNotEmpty
        ? '${req.studentGrade}  •  ${req.subjects.join(', ')}'
        : req.studentGrade;
    final modeLabel = switch (prefs?.mode?.toLowerCase()) {
      'home' => 'Home Tuition',
      'online' => 'Online Tuition',
      'both' => 'Home or Online',
      _ => 'Not specified',
    };
    final genderLabel = switch (prefs?.preferredGender?.toLowerCase()) {
      'male' => 'Male Tutor',
      'female' => 'Female Tutor',
      _ => 'Any (Male/Female)',
    };
    final postedText =
        req.createdAt != null ? _formatDateTime(req.createdAt!) : '—';
    final updatedText =
        req.updatedAt != null ? _formatDate(req.updatedAt!) : '—';

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFF3E4EA)),
        boxShadow: [
          BoxShadow(
            color: AppColors.navy.withValues(alpha: 0.05),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header row with pink icon + title + outlined Edit pill.
          Row(
            children: [
              const Icon(
                Icons.receipt_long_rounded,
                color: AppColors.primary,
                size: 20,
              ),
              const SizedBox(width: AppSpacing.xs + 2),
              Expanded(
                child: Text(
                  'Requirement Information',
                  style: AppTypography.titleSmall.copyWith(
                    color: AppColors.navy,
                    fontWeight: FontWeight.w800,
                    fontSize: 15.5,
                  ),
                ),
              ),
              if (onEdit != null)
                OutlinedButton.icon(
                  onPressed: onEdit,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.navy,
                    side: const BorderSide(color: Color(0xFFF3CEDD)),
                    shape: const StadiumBorder(),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 4,
                    ),
                    minimumSize: const Size(0, 32),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  icon: const Icon(
                    Icons.edit_outlined,
                    size: 14,
                    color: AppColors.primary,
                  ),
                  label: Text(
                    'Edit',
                    style: AppTypography.labelSmall.copyWith(
                      color: AppColors.navy,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),

          // 9 information rows matching Ref 19 verbatim.
          _InfoRow(
            icon: Icons.school_outlined,
            label: 'Class & Subjects',
            value: classSubjects,
          ),
          _InfoRow(
            icon: Icons.location_on_outlined,
            label: 'Location & Area',
            value: req.addressSummary?.trim().isNotEmpty == true
                ? req.addressSummary!.trim()
                : 'Not specified',
          ),
          _InfoRow(
            icon: Icons.calendar_today_outlined,
            label: 'Schedule',
            value: shortDays,
          ),
          _InfoRow(
            icon: Icons.schedule_rounded,
            label: 'Preferred Time',
            value: timeSlotText,
          ),
          _InfoRow(
            icon: Icons.repeat_rounded,
            label: 'Frequency',
            value: req.sessionsPerWeek != null
                ? '${req.sessionsPerWeek} sessions / week'
                : 'Flexible',
          ),
          _InfoRow(
            icon: Icons.currency_rupee_rounded,
            label: 'Expected Fee',
            value: _formatBudget(req.budgetMin, req.budgetMax),
          ),
          _InfoRow(
            icon: Icons.home_outlined,
            label: 'Tuition Type',
            value: modeLabel,
          ),
          _InfoRow(
            icon: Icons.person_outline_rounded,
            label: 'Preferred Tutor',
            value: genderLabel,
          ),
          _InfoRow(
            icon: Icons.edit_note_rounded,
            label: 'Additional Note',
            value: req.notes?.trim().isNotEmpty == true
                ? req.notes!.trim()
                : 'No additional notes provided.',
            showDivider: false,
          ),
          const SizedBox(height: AppSpacing.sm),

          // Posted On / Last Updated footer strip matching Ref 19.
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.sm,
              vertical: AppSpacing.xs + 2,
            ),
            decoration: BoxDecoration(
              color: const Color(0xFFFFF4F8),
              borderRadius: BorderRadius.circular(12),
            ),
            child: IntrinsicHeight(
              child: Row(
                children: [
                  Expanded(
                    flex: 5,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: _MiniIconText(
                        icon: Icons.calendar_today_outlined,
                        text: 'Posted On: $postedText',
                      ),
                    ),
                  ),
                  Container(
                    width: 1,
                    margin: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.xs + 2,
                      vertical: 2,
                    ),
                    color: const Color(0xFFF3CEDD),
                  ),
                  Expanded(
                    flex: 4,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: _MiniIconText(
                        icon: Icons.schedule_rounded,
                        text: 'Last Updated: $updatedText',
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
    this.showDivider = true,
  });

  final IconData icon;
  final String label;
  final String value;
  final bool showDivider;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 7),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, size: 18, color: AppColors.primary),
              const SizedBox(width: AppSpacing.sm),
              SizedBox(
                width: 112,
                child: Text(
                  label,
                  style: AppTypography.labelSmall.copyWith(
                    color: AppColors.navy,
                    fontWeight: FontWeight.w700,
                    fontSize: 12.5,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: Text(
                  value,
                  style: AppTypography.bodySmall.copyWith(
                    color: const Color(0xFF1E293B),
                    fontSize: 12.5,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ),
        if (showDivider) const Divider(height: 1, color: Color(0xFFF1F5F9)),
      ],
    );
  }
}

class _MatchedTutorsTabPanel extends StatelessWidget {
  const _MatchedTutorsTabPanel({
    required this.matches,
    required this.onOpenMatch,
    required this.onBrowseTutors,
  });

  final List<ParentMatchSummary> matches;
  final ValueChanged<String> onOpenMatch;
  final VoidCallback onBrowseTutors;

  @override
  Widget build(BuildContext context) {
    if (matches.isEmpty) {
      return AppCard(
        child: AppEmptyState(
          icon: Icons.people_outline_rounded,
          title: 'No Matched Tutors Yet',
          message:
              'When a verified tutor is matched with this requirement, they will appear here.',
          actionLabel: 'Browse Approved Tutors',
          onAction: onBrowseTutors,
        ),
      );
    }

    return Column(
      children: [
        for (final match in matches) ...[
          AppCard(
            onTap: () => onOpenMatch(match.matchId),
            title: match.teacherSummary?.fullName ?? 'Assigned Tutor',
            subtitle: 'Status: ${match.status}',
            trailing: const Icon(Icons.chevron_right_rounded),
            child: const SizedBox.shrink(),
          ),
          const SizedBox(height: AppSpacing.sm),
        ],
      ],
    );
  }
}

class _MessagesTabPanel extends StatelessWidget {
  const _MessagesTabPanel({required this.onOpenMessages});

  final VoidCallback onOpenMessages;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: AppEmptyState(
        icon: Icons.chat_bubble_outline_rounded,
        title: 'Requirement Messages',
        message:
            'Per-requirement message threads are not linked separately in V1.6.3. Open Messages to view all authorized conversations.',
        actionLabel: 'Open Messages',
        onAction: onOpenMessages,
      ),
    );
  }
}

class _ActivityTabPanel extends StatelessWidget {
  const _ActivityTabPanel({
    required this.req,
    required this.matchesCount,
  });

  final TuitionRequirement req;
  final int matchesCount;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      title: 'Requirement Activity',
      subtitle: 'Status timeline based on verified record timestamps',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _InfoRow(
            icon: Icons.flag_outlined,
            label: 'Current Status',
            value: req.status.displayLabel,
          ),
          _InfoRow(
            icon: Icons.people_outline_rounded,
            label: 'Linked Matches',
            value: '$matchesCount',
          ),
          _InfoRow(
            icon: Icons.calendar_today_outlined,
            label: 'Posted On',
            value: req.createdAt != null
                ? _formatDateTime(req.createdAt!)
                : 'Not recorded',
            showDivider: false,
          ),
        ],
      ),
    );
  }
}

class _BottomActionRow extends StatelessWidget {
  const _BottomActionRow({
    required this.req,
    required this.isUpdating,
    required this.onEdit,
    required this.onPause,
    required this.onClose,
    required this.onPublishOrReopen,
    required this.onDeleteDraft,
  });

  final TuitionRequirement req;
  final bool isUpdating;
  final VoidCallback onEdit;
  final VoidCallback onPause;
  final VoidCallback onClose;
  final VoidCallback onPublishOrReopen;
  final VoidCallback onDeleteDraft;

  @override
  Widget build(BuildContext context) {
    if (req.status == RequirementStatus.closed) {
      return const AppStatusBanner(
        variant: AppBadgeVariant.error,
        title: 'Requirement Closed',
        message: 'This requirement is closed and cannot be modified.',
      );
    }

    if (req.status == RequirementStatus.draft) {
      return Row(
        children: [
          Expanded(
            child: _OutlinedPillAction(
              icon: Icons.delete_outline_rounded,
              label: 'Delete Draft',
              onPressed: isUpdating ? null : onDeleteDraft,
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: _FilledPillAction(
              icon: Icons.check_circle_outline_rounded,
              label: 'Publish Requirement',
              onPressed: isUpdating ? null : onPublishOrReopen,
            ),
          ),
        ],
      );
    }

    if (req.status == RequirementStatus.paused) {
      return Row(
        children: [
          Expanded(
            child: _OutlinedPillAction(
              icon: Icons.edit_outlined,
              label: 'Edit Requirement',
              onPressed: isUpdating ? null : onEdit,
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: _FilledPillAction(
              icon: Icons.play_circle_outline_rounded,
              label: 'Reopen Requirement',
              onPressed: isUpdating ? null : onPublishOrReopen,
            ),
          ),
        ],
      );
    }

    // Open / Matched — exact Ref 19 bottom action pair!
    return Row(
      children: [
        Expanded(
          child: _OutlinedPillAction(
            icon: Icons.pause_circle_outline_rounded,
            label: 'Pause Request',
            onPressed: isUpdating ? null : onPause,
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: _FilledPillAction(
            icon: Icons.check_circle_outline_rounded,
            label: 'Mark as Closed',
            onPressed: isUpdating ? null : onClose,
          ),
        ),
      ],
    );
  }
}

class _OutlinedPillAction extends StatelessWidget {
  const _OutlinedPillAction({
    required this.icon,
    required this.label,
    this.onPressed,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton(
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.navy,
        minimumSize: const Size.fromHeight(50),
        side: const BorderSide(color: AppColors.primary, width: 1.4),
        shape: const StadiumBorder(),
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
      ),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: AppColors.primary, size: 20),
            const SizedBox(width: 6),
            Text(
              label,
              maxLines: 1,
              style: AppTypography.labelLarge.copyWith(
                color: AppColors.navy,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FilledPillAction extends StatelessWidget {
  const _FilledPillAction({
    required this.icon,
    required this.label,
    this.onPressed,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return FilledButton(
      onPressed: onPressed,
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        minimumSize: const Size.fromHeight(50),
        shape: const StadiumBorder(),
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
      ),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: Colors.white, size: 20),
            const SizedBox(width: 6),
            Text(
              label,
              maxLines: 1,
              style: AppTypography.labelLarge.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

String _formatBudget(double? min, double? max) {
  if (min != null && max != null) {
    return '₹${min.toStringAsFixed(0)} – ₹${max.toStringAsFixed(0)} / month';
  }
  if (min != null) return 'From ₹${min.toStringAsFixed(0)} / month';
  if (max != null) return 'Up to ₹${max.toStringAsFixed(0)} / month';
  return 'Flexible';
}

const List<String> _months = <String>[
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

String _formatDate(DateTime dt) {
  final l = dt.toLocal();
  return '${l.day} ${_months[l.month - 1]} ${l.year}';
}

String _formatDateTime(DateTime dt) {
  final l = dt.toLocal();
  final period = l.hour >= 12 ? 'PM' : 'AM';
  final h12 = l.hour % 12 == 0 ? 12 : l.hour % 12;
  final min = l.minute.toString().padLeft(2, '0');
  return '${l.day} ${_months[l.month - 1]} ${l.year}, $h12:$min $period';
}
