import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hometutorly_design_system/hometutorly_design_system.dart';
import 'package:hometutorly_models/hometutorly_models.dart';
import 'package:hometutorly_routing/hometutorly_routing.dart';

import '../../../app/router/user_router.dart';
import '../../../shared/widgets/user_shell_scaffold.dart';
import '../application/parent_phase3_providers.dart';
import '../application/parent_providers.dart';
import '../domain/parent_models.dart';
import 'widgets/parent_phase3_components.dart';

/// Phase 3 Tutor Comparison screen matching Reference Image 12.
///
/// Strictly preserves:
/// - Only compares real tutors returned by `approvedTeachersProvider`.
/// - Zero invented ranking scores or "Best Match" recommendation formulas.
/// - Honest responsive layout: horizontal scroll on mobile, full columns on
///   tablet/desktop.
class ParentCompareTutorsScreen extends ConsumerWidget {
  /// Creates a [ParentCompareTutorsScreen].
  const ParentCompareTutorsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selectedIds = ref.watch(compareTutorIdsProvider);
    final teachersAsync = ref.watch(
      approvedTeachersProvider(const TeacherSearchFilter(limit: 50)),
    );

    return UserShellScaffold(
      title: 'Tutor Comparison',
      roleLabel: 'Parent',
      activeRoutePath: UserRoutePaths.parentFindTeachers,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.balance_rounded,
                    color: AppColors.primary,
                    size: 24,
                  ),
                  const SizedBox(width: AppSpacing.xs + 2),
                  Text(
                    'Tutor Comparison',
                    style: AppTypography.headlineSmall.copyWith(
                      color: AppColors.navy,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.3,
                    ),
                  ),
                ],
              ),
              OutlinedButton.icon(
                onPressed: () => context.go(UserRoutePaths.parentFindTeachers),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.primary,
                  side: const BorderSide(color: AppColors.primary),
                  shape: const StadiumBorder(),
                ),
                icon: const Icon(Icons.add_rounded, size: 18),
                label: const Text('Add Tutor'),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            'Compare selected tutors side by side based on published profile details.',
            style: AppTypography.bodySmall.copyWith(
              color: const Color(0xFF64748B),
            ),
          ),
          const SizedBox(height: AppSpacing.md),

          // Count pill matching Ref 12.
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.sm + 2,
            ),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFFF3E4EA)),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.people_outline_rounded,
                  color: AppColors.primary,
                  size: 20,
                ),
                const SizedBox(width: AppSpacing.xs + 2),
                Expanded(
                  child: Text(
                    'Selected Tutors (${selectedIds.length}/${CompareTutorIdsNotifier.maxSelected})',
                    style: AppTypography.titleSmall.copyWith(
                      color: AppColors.navy,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                if (selectedIds.isNotEmpty)
                  TextButton(
                    onPressed: () =>
                        ref.read(compareTutorIdsProvider.notifier).clear(),
                    child: const Text('Clear'),
                  ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),

          teachersAsync.when(
            loading: () => const AppSkeletonList(),
            error: (error, _) => AppErrorState(
              title: 'Unable to Load Tutors',
              message: error is ParentApiException
                  ? error.message
                  : 'Could not load approved tutors for comparison.',
              onRetry: () => ref.invalidate(
                approvedTeachersProvider(const TeacherSearchFilter(limit: 50)),
              ),
            ),
            data: (allTeachers) {
              final selected = allTeachers
                  .where((t) => selectedIds.contains(t.teacherId))
                  .toList(growable: false);

              if (selected.isEmpty) {
                return AppCard(
                  child: AppEmptyState(
                    icon: Icons.balance_outlined,
                    title: 'No Tutors Selected Yet',
                    message:
                        'Select up to 3 tutors from Find Tutors or Matched Tutors to compare them side by side.',
                    actionLabel: 'Browse Tutors',
                    onAction: () =>
                        context.go(UserRoutePaths.parentFindTeachers),
                  ),
                );
              }

              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _ComparisonTable(
                    tutors: selected,
                    onRemove: (id) =>
                        ref.read(compareTutorIdsProvider.notifier).remove(id),
                    onViewProfile: (id) => context.push(
                      UserRoutePaths.parentTeacherDetailPath(id),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  const AppStatusBanner(
                    title: 'Neutral Side-by-Side Comparison',
                    message:
                        'Tutors are shown without synthetic ranking scores or automated "Best Match" labels. Review published details before connecting.',
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  FilledButton.icon(
                    onPressed: () =>
                        context.push(UserRoutePaths.parentRequirementNew),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      minimumSize: const Size.fromHeight(50),
                      shape: const StadiumBorder(),
                    ),
                    icon: const Icon(Icons.calendar_today_rounded, size: 18),
                    label: const Text('Post Requirement to Connect'),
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

class _ComparisonTable extends StatelessWidget {
  const _ComparisonTable({
    required this.tutors,
    required this.onRemove,
    required this.onViewProfile,
  });

  final List<ApprovedTeacherListing> tutors;
  final ValueChanged<String> onRemove;
  final ValueChanged<String> onViewProfile;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFF3E4EA)),
        boxShadow: [
          BoxShadow(
            color: AppColors.navy.withValues(alpha: 0.05),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: DataTable(
          headingRowHeight: 146,
          dataRowMinHeight: 54,
          dataRowMaxHeight: 78,
          horizontalMargin: 16,
          columnSpacing: 20,
          headingRowColor: WidgetStateProperty.all(const Color(0xFFFFF8FB)),
          columns: [
            const DataColumn(
              label: SizedBox(
                width: 112,
                child: Text(
                  'Attribute',
                  style: TextStyle(
                    color: AppColors.navy,
                    fontWeight: FontWeight.w800,
                    fontSize: 13,
                  ),
                ),
              ),
            ),
            for (final tutor in tutors)
              DataColumn(
                label: SizedBox(
                  width: 156,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Align(
                        alignment: Alignment.topRight,
                        child: InkWell(
                          onTap: () => onRemove(tutor.teacherId),
                          child: const Icon(
                            Icons.close_rounded,
                            size: 16,
                            color: Color(0xFF94A3B8),
                          ),
                        ),
                      ),
                      Phase3TutorAvatar(
                        name: tutor.fullName,
                        size: 52,
                        showCornerCheck: tutor.isAcceptingStudents,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        tutor.fullName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: AppTypography.labelLarge.copyWith(
                          color: AppColors.navy,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
          rows: [
            _row(
              'Headline',
              tutors
                  .map(
                    (t) => t.headline?.trim().isNotEmpty == true
                        ? t.headline!.trim()
                        : '—',
                  )
                  .toList(),
            ),
            _row(
              'Subjects',
              tutors
                  .map(
                    (t) => t.subjects.isNotEmpty
                        ? t.subjects
                            .map((s) => s.subjectName)
                            .toSet()
                            .join(', ')
                        : '—',
                  )
                  .toList(),
            ),
            _row(
              'Classes',
              tutors
                  .map(
                    (t) => t.subjects.isNotEmpty
                        ? t.subjects.map((s) => s.gradeLevel).toSet().join(', ')
                        : '—',
                  )
                  .toList(),
            ),
            _row(
              'Expected Rate',
              tutors.map(_formatRate).toList(),
              highlight: true,
            ),
            _row(
              'Base City',
              tutors
                  .map(
                    (t) => t.baseCity?.trim().isNotEmpty == true
                        ? t.baseCity!.trim()
                        : '—',
                  )
                  .toList(),
            ),
            _row(
              'Service Radius',
              tutors.map((t) => '${t.serviceRadiusKm} km').toList(),
            ),
            _row(
              'Availability',
              tutors
                  .map(
                    (t) => t.isAcceptingStudents
                        ? 'Accepting Students'
                        : 'Currently Full',
                  )
                  .toList(),
            ),
            DataRow(
              cells: [
                const DataCell(
                  Text(
                    'Profile',
                    style: TextStyle(
                      color: AppColors.navy,
                      fontWeight: FontWeight.w700,
                      fontSize: 12.5,
                    ),
                  ),
                ),
                for (final tutor in tutors)
                  DataCell(
                    OutlinedButton(
                      onPressed: () => onViewProfile(tutor.teacherId),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.primary,
                        side: const BorderSide(color: AppColors.primary),
                        shape: const StadiumBorder(),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                      ),
                      child: const Text('View Profile'),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  DataRow _row(String label, List<String> values, {bool highlight = false}) {
    return DataRow(
      color: highlight ? WidgetStateProperty.all(AppColors.surface) : null,
      cells: [
        DataCell(
          Text(
            label,
            style: const TextStyle(
              color: AppColors.navy,
              fontWeight: FontWeight.w700,
              fontSize: 12.5,
            ),
          ),
        ),
        for (final val in values)
          DataCell(
            SizedBox(
              width: 156,
              child: Text(
                val,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color:
                      highlight ? AppColors.primary : const Color(0xFF334155),
                  fontWeight: highlight ? FontWeight.w800 : FontWeight.w500,
                  fontSize: 12.5,
                ),
              ),
            ),
          ),
      ],
    );
  }

  static String _formatRate(ApprovedTeacherListing t) {
    final min = t.hourlyRateMin;
    final max = t.hourlyRateMax;
    if (min == null && max == null) return 'Not listed';
    if (min != null && max != null && min != max) {
      return '₹${min.toStringAsFixed(0)}–${max.toStringAsFixed(0)}/hr';
    }
    return '₹${(min ?? max)!.toStringAsFixed(0)}/hr';
  }
}
