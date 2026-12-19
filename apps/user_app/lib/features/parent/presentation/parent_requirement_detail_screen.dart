import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hometutorly_core/hometutorly_core.dart';
import 'package:hometutorly_design_system/hometutorly_design_system.dart';
import 'package:hometutorly_routing/hometutorly_routing.dart';

import '../../../app/router/user_router.dart';
import '../../../shared/widgets/user_shell_scaffold.dart';
import '../application/parent_providers.dart';
import '../domain/parent_models.dart';

/// Displays full details, lifecycle status transitions, edit action, and
/// draft-only deletion for one Parent tuition requirement.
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

  @override
  Widget build(BuildContext context) {
    final detailAsync =
        ref.watch(parentRequirementDetailProvider(widget.requirementId));

    return UserShellScaffold(
      title: 'Requirement Details',
      roleLabel: 'Parent',
      activeRoutePath: UserRoutePaths.parentRequirements,
      body: detailAsync.when(
        loading: () => const AppSkeletonList(),
        error: (error, _) => AppErrorState(
          title: 'Requirement Not Found',
          message: error is ParentApiException
              ? error.message
              : 'Could not retrieve details for this tuition requirement.',
          onRetry: () => ref.invalidate(
            parentRequirementDetailProvider(widget.requirementId),
          ),
        ),
        data: (req) => _buildContent(context, req),
      ),
    );
  }

  Widget _buildContent(BuildContext context, TuitionRequirement req) {
    final prefs = req.preferences;
    final statusBanner = switch (req.status) {
      RequirementStatus.draft => const AppStatusBanner(
          title: 'Saved as Draft',
          message:
              'Drafts are visible only to you until you publish them as Open.',
        ),
      RequirementStatus.open => const AppStatusBanner(
          variant: AppBadgeVariant.success,
          title: 'Open Requirement',
          message:
              'Visible for matching operations. You can edit details, pause, or close anytime.',
        ),
      RequirementStatus.matched => const AppStatusBanner(
          variant: AppBadgeVariant.brand,
          title: 'Matched',
          message:
              'A teacher match is associated with this requirement. Review your Matches screen for history.',
        ),
      RequirementStatus.paused => const AppStatusBanner(
          variant: AppBadgeVariant.warning,
          title: 'Paused',
          message:
              'Temporarily paused. Reopen this requirement when ready to continue matching.',
        ),
      RequirementStatus.closed => const AppStatusBanner(
          variant: AppBadgeVariant.error,
          title: 'Closed',
          message: 'This requirement is closed.',
        ),
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          alignment: WrapAlignment.spaceBetween,
          children: [
            AppOutlinedButton(
              label: 'All Requirements',
              icon: Icons.arrow_back_outlined,
              onPressed: () => context.canPop()
                  ? context.pop()
                  : context.go(UserRoutePaths.parentRequirements),
            ),
            SecondaryButton(
              label: 'Matched Teachers',
              icon: Icons.handshake_outlined,
              onPressed: () => context.push(UserRoutePaths.parentMatches),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.lg),
        if (_errorMessage != null) ...[
          AppStatusBanner(
            variant: AppBadgeVariant.error,
            message: _errorMessage!,
          ),
          const SizedBox(height: AppSpacing.md),
        ],
        statusBanner,
        const SizedBox(height: AppSpacing.lg),
        AppCard(
          elevated: true,
          title: req.studentGrade,
          subtitle: req.board != null && req.board!.isNotEmpty
              ? 'Board: ${req.board}'
              : 'Any board',
          trailing: AppBadge(
            label: req.status.displayLabel,
            variant: switch (req.status) {
              RequirementStatus.open => AppBadgeVariant.success,
              RequirementStatus.draft => AppBadgeVariant.info,
              RequirementStatus.matched => AppBadgeVariant.brand,
              RequirementStatus.paused => AppBadgeVariant.warning,
              RequirementStatus.closed => AppBadgeVariant.error,
            },
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Subjects', style: AppTypography.labelLarge),
              const SizedBox(height: AppSpacing.xs),
              Wrap(
                spacing: AppSpacing.xs,
                runSpacing: AppSpacing.xs,
                children: [
                  for (final subject in req.subjects)
                    Chip(label: Text(subject)),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              _DetailLine(
                label: 'Mode',
                value: prefs?.mode ?? 'Not specified',
              ),
              _DetailLine(
                label: 'Frequency',
                value: req.sessionsPerWeek != null
                    ? '${req.sessionsPerWeek} sessions / week'
                    : 'Flexible',
              ),
              _DetailLine(
                label: 'Preferred Days',
                value: prefs == null || prefs.preferredDays.isEmpty
                    ? 'Flexible'
                    : prefs.preferredDays.map(weekdayLabel).join(', '),
              ),
              if (prefs?.preferredTimeSlot != null &&
                  prefs!.preferredTimeSlot!.isNotEmpty)
                _DetailLine(
                  label: 'Time Slot',
                  value: prefs.preferredTimeSlot!,
                ),
              if (prefs?.preferredGender != null &&
                  prefs!.preferredGender!.isNotEmpty)
                _DetailLine(
                  label: 'Tutor Gender',
                  value: prefs.preferredGender!,
                ),
              if (prefs?.preferredLanguage != null &&
                  prefs!.preferredLanguage!.isNotEmpty)
                _DetailLine(
                  label: 'Language',
                  value: prefs.preferredLanguage!,
                ),
              _DetailLine(
                label: 'Budget Range',
                value: _formatBudget(req.budgetMin, req.budgetMax),
              ),
              if (req.addressSummary != null && req.addressSummary!.isNotEmpty)
                _DetailLine(
                  label: 'Service Address',
                  value: req.addressSummary!,
                ),
              if (req.notes != null && req.notes!.isNotEmpty)
                _DetailLine(label: 'Notes', value: req.notes!),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        AppCard(
          title: 'Manage Requirement',
          child: Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              if (req.status != RequirementStatus.closed)
                SecondaryButton(
                  label: 'Edit Requirement',
                  icon: Icons.edit_outlined,
                  onPressed: _isUpdating
                      ? null
                      : () => context.push(
                            UserRoutePaths.parentRequirementEditPath(req.id),
                          ),
                ),
              if (req.status == RequirementStatus.draft ||
                  req.status == RequirementStatus.paused)
                PrimaryButton(
                  label: req.status == RequirementStatus.draft
                      ? 'Publish Requirement'
                      : 'Reopen Requirement',
                  isLoading: _isUpdating,
                  onPressed: () => _updateStatus(RequirementStatus.open),
                ),
              if (req.status == RequirementStatus.open ||
                  req.status == RequirementStatus.matched)
                AppOutlinedButton(
                  label: 'Pause Requirement',
                  onPressed: _isUpdating
                      ? null
                      : () => _updateStatus(RequirementStatus.paused),
                ),
              if (req.status != RequirementStatus.closed &&
                  req.status != RequirementStatus.draft)
                AppOutlinedButton(
                  label: 'Close Requirement',
                  onPressed: _isUpdating
                      ? null
                      : () => _updateStatus(RequirementStatus.closed),
                ),
              if (req.status == RequirementStatus.draft)
                AppOutlinedButton(
                  label: 'Delete Draft',
                  icon: Icons.delete_outline,
                  onPressed: _isUpdating ? null : _deleteDraft,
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
