import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hometutorly_design_system/hometutorly_design_system.dart';
import 'package:hometutorly_routing/hometutorly_routing.dart';

import '../../../app/router/user_router.dart';
import '../../../shared/widgets/user_shell_scaffold.dart';
import '../application/parent_providers.dart';
import '../domain/parent_models.dart';

/// Phase 3H My Requirements screen matching Reference Image 18.
///
/// Strictly uses real `parentRequirementsProvider` rows and existing
/// `RequirementStatus` enum values without inventing counts or fake metrics.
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
    final matchesCount = ref.watch(parentMatchesProvider).maybeWhen(
          data: (m) => m.length,
          orElse: () => null,
        );

    return UserShellScaffold(
      title: 'My Requirements',
      roleLabel: 'Parent',
      activeRoutePath: UserRoutePaths.parentRequirements,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'My Requirements',
                    style: AppTypography.headlineSmall.copyWith(
                      color: AppColors.navy,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.3,
                    ),
                  ),
                  Text(
                    'Manage all your tuition requests in one place.',
                    style: AppTypography.bodySmall.copyWith(
                      color: const Color(0xFF64748B),
                    ),
                  ),
                ],
              ),
              FilledButton.icon(
                onPressed: () =>
                    context.push(UserRoutePaths.parentRequirementNew),
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  shape: const StadiumBorder(),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 10,
                  ),
                ),
                icon: const Icon(Icons.add_rounded, size: 18),
                label: const Text('New Requirement'),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),

          // Filter pills mapped strictly to backend RequirementStatus enum.
          requirementsAsync.maybeWhen(
            data: (all) => SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _StatusFilterPill(
                    label: 'All (${all.length})',
                    selected: _statusFilter == null,
                    onTap: () => setState(() => _statusFilter = null),
                  ),
                  for (final status in RequirementStatus.values) ...[
                    const SizedBox(width: AppSpacing.xs + 2),
                    _StatusFilterPill(
                      label:
                          '${status.displayLabel} (${all.where((r) => r.status == status).length})',
                      selected: _statusFilter == status,
                      onTap: () => setState(() => _statusFilter = status),
                    ),
                  ],
                ],
              ),
            ),
            orElse: () => const SizedBox.shrink(),
          ),
          const SizedBox(height: AppSpacing.md),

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
                      totalMatchesCount: matchesCount,
                      onOpen: () => context.push(
                        UserRoutePaths.parentRequirementDetailPath(req.id),
                      ),
                      onViewMatches: () =>
                          context.push(UserRoutePaths.parentMatches),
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

class _StatusFilterPill extends StatelessWidget {
  const _StatusFilterPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.primary : Colors.white,
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        borderRadius: BorderRadius.circular(999),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: selected ? AppColors.primary : const Color(0xFFE2E8F0),
            ),
          ),
          child: Text(
            label,
            style: AppTypography.labelSmall.copyWith(
              color: selected ? Colors.white : AppColors.navy,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
    );
  }
}

class _RequirementCard extends StatelessWidget {
  const _RequirementCard({
    required this.requirement,
    required this.onOpen,
    required this.onViewMatches,
    this.totalMatchesCount,
  });

  final TuitionRequirement requirement;
  final int? totalMatchesCount;
  final VoidCallback onOpen;
  final VoidCallback onViewMatches;

  @override
  Widget build(BuildContext context) {
    final days = requirement.preferences?.preferredDays ?? const <int>[];
    final daysText = days.isNotEmpty
        ? days.map((d) => weekdayLabel(d).substring(0, 3)).join(', ')
        : null;
    final timeSlot = requirement.preferences?.preferredTimeSlot?.trim();

    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onOpen,
        child: Container(
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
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
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Icon(
                      Icons.menu_book_rounded,
                      color: AppColors.primary,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm + 2),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          requirement.subjects.isNotEmpty
                              ? '${requirement.studentGrade} – ${requirement.subjects.join(', ')}'
                              : requirement.studentGrade,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.titleSmall.copyWith(
                            color: AppColors.navy,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        if (requirement.addressSummary != null &&
                            requirement.addressSummary!.trim().isNotEmpty) ...[
                          const SizedBox(height: 3),
                          Row(
                            children: [
                              const Icon(
                                Icons.location_on_outlined,
                                size: 14,
                                color: AppColors.primary,
                              ),
                              const SizedBox(width: 3),
                              Expanded(
                                child: Text(
                                  requirement.addressSummary!,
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
                  const SizedBox(width: AppSpacing.xs),
                  AppBadge(
                    label: requirement.status.displayLabel,
                    variant: _statusBadgeVariant(requirement.status),
                  ),
                ],
              ),
              if (daysText != null ||
                  (timeSlot != null && timeSlot.isNotEmpty) ||
                  requirement.budgetMin != null ||
                  requirement.budgetMax != null) ...[
                const SizedBox(height: AppSpacing.sm),
                Wrap(
                  spacing: AppSpacing.md,
                  runSpacing: 4,
                  children: [
                    if (daysText != null)
                      _MetaChip(
                        icon: Icons.calendar_today_outlined,
                        text: daysText,
                      ),
                    if (timeSlot != null && timeSlot.isNotEmpty)
                      _MetaChip(icon: Icons.schedule_rounded, text: timeSlot),
                    if (requirement.budgetMin != null ||
                        requirement.budgetMax != null)
                      _MetaChip(
                        icon: Icons.currency_rupee_rounded,
                        text: _formatBudget(
                          requirement.budgetMin,
                          requirement.budgetMax,
                        ),
                      ),
                  ],
                ),
              ],
              if (totalMatchesCount != null) ...[
                const SizedBox(height: AppSpacing.sm),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.people_outline_rounded,
                        color: AppColors.primary,
                        size: 16,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        '$totalMatchesCount total platform match${totalMatchesCount == 1 ? '' : 'es'}',
                        style: AppTypography.labelSmall.copyWith(
                          color: AppColors.navy,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: AppSpacing.md),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: onOpen,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.navy,
                        side: const BorderSide(color: Color(0xFFE2E8F0)),
                        shape: const StadiumBorder(),
                        padding: const EdgeInsets.symmetric(vertical: 10),
                      ),
                      icon: const Icon(
                        Icons.visibility_outlined,
                        color: AppColors.primary,
                        size: 16,
                      ),
                      label: const Text('View Details & Status'),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: onViewMatches,
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        shape: const StadiumBorder(),
                        padding: const EdgeInsets.symmetric(vertical: 10),
                      ),
                      icon: const Icon(Icons.handshake_outlined, size: 16),
                      label: const Text('View Matches'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MetaChip extends StatelessWidget {
  const _MetaChip({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 13.5, color: AppColors.primary),
        const SizedBox(width: 4),
        Text(
          text,
          style: AppTypography.labelSmall.copyWith(
            color: const Color(0xFF475569),
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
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
