import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hometutorly_design_system/hometutorly_design_system.dart';
import 'package:hometutorly_routing/hometutorly_routing.dart';

import '../../../app/router/user_router.dart';
import '../../../shared/widgets/user_shell_scaffold.dart';
import '../application/parent_providers.dart';
import '../domain/parent_models.dart';

/// Displays all tuition requirements owned by the active Parent with status
/// filtering and quick navigation to create or inspect details.
class ParentRequirementsScreen extends ConsumerStatefulWidget {
  /// Creates a [ParentRequirementsScreen].
  const ParentRequirementsScreen({super.key});

  @override
  ConsumerState<ParentRequirementsScreen> createState() =>
      _ParentRequirementsScreenState();
}

class _ParentRequirementsScreenState
    extends ConsumerState<ParentRequirementsScreen> {
  RequirementStatus? _statusFilter;

  @override
  Widget build(BuildContext context) {
    final requirementsAsync = ref.watch(parentRequirementsProvider);
    final themeExt = context.appTheme;

    return UserShellScaffold(
      title: 'My Requirements',
      roleLabel: 'Parent',
      activeRoutePath: UserRoutePaths.parentRequirements,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppHeroBanner(
            eyebrow: 'Learning Requests',
            title: 'Tuition Requirements',
            subtitle:
                'Post student learning needs so verified tutors can be matched.',
            leading: AppAvatar(
              label: 'TR',
              icon: Icons.assignment_outlined,
              size: 46,
              backgroundColor: themeExt.brandSurface,
              foregroundColor: AppColors.primary,
            ),
            footer: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.sm,
                  children: [
                    PrimaryButton(
                      label: 'New Requirement',
                      icon: Icons.add_circle_outline,
                      onPressed: () =>
                          context.push(UserRoutePaths.parentRequirementNew),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.sm,
                  children: [
                    FilterChip(
                      label: const Text('All'),
                      selected: _statusFilter == null,
                      onSelected: (_) => setState(() => _statusFilter = null),
                    ),
                    for (final status in RequirementStatus.values)
                      FilterChip(
                        label: Text(status.displayLabel),
                        selected: _statusFilter == status,
                        onSelected: (_) =>
                            setState(() => _statusFilter = status),
                      ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          requirementsAsync.when(
            loading: () => const AppSkeletonList(),
            error: (error, _) => AppErrorState(
              title: 'Unable to Load Requirements',
              message: error is ParentApiException
                  ? error.message
                  : 'Could not retrieve your tuition requirements.',
              onRetry: () => ref.invalidate(parentRequirementsProvider),
            ),
            data: (requirements) {
              final filtered = _statusFilter == null
                  ? requirements
                  : requirements
                      .where((item) => item.status == _statusFilter)
                      .toList();

              if (requirements.isEmpty) {
                return AppCard(
                  child: AppEmptyState(
                    icon: Icons.assignment_outlined,
                    title: 'No Tuition Requirements Yet',
                    message:
                        'Create your first tuition requirement to specify class, subjects, mode, schedule, and budget.',
                    actionLabel: 'Create Requirement',
                    onAction: () =>
                        context.push(UserRoutePaths.parentRequirementNew),
                  ),
                );
              }

              if (filtered.isEmpty) {
                return AppCard(
                  child: AppEmptyState(
                    icon: Icons.filter_alt_off_outlined,
                    title: 'No ${_statusFilter!.displayLabel} Requirements',
                    message:
                        'None of your requirements currently have status "${_statusFilter!.displayLabel}".',
                    actionLabel: 'Show All Requirements',
                    onAction: () => setState(() => _statusFilter = null),
                  ),
                );
              }

              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final req in filtered) ...[
                    _RequirementCard(
                      requirement: req,
                      textSecondary: themeExt.textSecondary,
                      onOpen: () => context.push(
                        UserRoutePaths.parentRequirementDetailPath(req.id),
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

class _RequirementCard extends StatelessWidget {
  const _RequirementCard({
    required this.requirement,
    required this.textSecondary,
    required this.onOpen,
  });

  final TuitionRequirement requirement;
  final Color textSecondary;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final subtitleParts = <String>[
      if (requirement.board != null && requirement.board!.trim().isNotEmpty)
        requirement.board!.trim(),
      if (requirement.preferences?.mode != null)
        'Mode: ${requirement.preferences!.mode!}',
      if (requirement.sessionsPerWeek != null)
        '${requirement.sessionsPerWeek} sessions/wk',
    ];

    return AppCard(
      title: requirement.studentGrade,
      subtitle: subtitleParts.isEmpty ? null : subtitleParts.join(' · '),
      trailing: AppBadge(
        label: requirement.status.displayLabel,
        variant: _statusBadgeVariant(requirement.status),
      ),
      onTap: onOpen,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (requirement.subjects.isNotEmpty) ...[
            Wrap(
              spacing: AppSpacing.xs,
              runSpacing: AppSpacing.xs,
              children: [
                for (final subject in requirement.subjects)
                  Chip(
                    label: Text(subject, style: AppTypography.labelSmall),
                    visualDensity: VisualDensity.compact,
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
          ],
          if (requirement.budgetMin != null || requirement.budgetMax != null)
            Text(
              'Budget: ${_formatBudget(requirement.budgetMin, requirement.budgetMax)}',
              style: AppTypography.bodySmall.copyWith(color: textSecondary),
            ),
          if (requirement.addressSummary != null &&
              requirement.addressSummary!.trim().isNotEmpty) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(
              requirement.addressSummary!,
              style: AppTypography.bodySmall.copyWith(color: textSecondary),
            ),
          ],
          const SizedBox(height: AppSpacing.md),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              AppOutlinedButton(
                label: 'View Details & Status',
                icon: Icons.visibility_outlined,
                onPressed: onOpen,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

AppBadgeVariant _statusBadgeVariant(RequirementStatus status) {
  return switch (status) {
    RequirementStatus.open => AppBadgeVariant.success,
    RequirementStatus.draft => AppBadgeVariant.info,
    RequirementStatus.matched => AppBadgeVariant.brand,
    RequirementStatus.paused => AppBadgeVariant.warning,
    RequirementStatus.closed => AppBadgeVariant.error,
  };
}

String _formatBudget(double? min, double? max) {
  if (min != null && max != null) {
    return '₹${min.toStringAsFixed(0)} – ₹${max.toStringAsFixed(0)}';
  }
  if (min != null) return 'From ₹${min.toStringAsFixed(0)}';
  if (max != null) return 'Up to ₹${max.toStringAsFixed(0)}';
  return 'Flexible';
}
