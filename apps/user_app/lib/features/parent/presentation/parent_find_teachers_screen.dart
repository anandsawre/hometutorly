import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hometutorly_design_system/hometutorly_design_system.dart';
import 'package:hometutorly_models/hometutorly_models.dart';
import 'package:hometutorly_routing/hometutorly_routing.dart';

import '../../../app/router/user_router.dart';
import '../../../shared/widgets/user_shell_scaffold.dart';
import '../application/parent_providers.dart';
import '../domain/parent_models.dart';

/// Approved Teacher discovery & filter screen backed by `public.list_approved_teachers`.
class ParentFindTeachersScreen extends ConsumerStatefulWidget {
  /// Creates a [ParentFindTeachersScreen].
  const ParentFindTeachersScreen({super.key});

  @override
  ConsumerState<ParentFindTeachersScreen> createState() =>
      _ParentFindTeachersScreenState();
}

class _ParentFindTeachersScreenState
    extends ConsumerState<ParentFindTeachersScreen> {
  final _subjectController = TextEditingController();
  final _gradeController = TextEditingController();
  final _cityController = TextEditingController();
  bool _filtersSynced = false;

  @override
  void dispose() {
    _subjectController.dispose();
    _gradeController.dispose();
    _cityController.dispose();
    super.dispose();
  }

  void _applyFilters() {
    ref.read(teacherSearchFilterProvider.notifier).state = TeacherSearchFilter(
      subject: _subjectController.text.trim().isEmpty
          ? null
          : _subjectController.text.trim(),
      gradeLevel: _gradeController.text.trim().isEmpty
          ? null
          : _gradeController.text.trim(),
      city: _cityController.text.trim().isEmpty
          ? null
          : _cityController.text.trim(),
    );
  }

  void _clearFilters() {
    _subjectController.clear();
    _gradeController.clear();
    _cityController.clear();
    ref.read(teacherSearchFilterProvider.notifier).state =
        const TeacherSearchFilter();
  }

  void _setPageOffset(TeacherSearchFilter current, int nextOffset) {
    ref.read(teacherSearchFilterProvider.notifier).state = current.copyWith(
      offset: nextOffset < 0 ? 0 : nextOffset,
    );
  }

  @override
  Widget build(BuildContext context) {
    final filter = ref.watch(teacherSearchFilterProvider);
    if (!_filtersSynced) {
      _filtersSynced = true;
      _subjectController.text = filter.subject ?? '';
      _gradeController.text = filter.gradeLevel ?? '';
      _cityController.text = filter.city ?? '';
    }

    final teachersAsync = ref.watch(approvedTeachersProvider(filter));
    final themeExt = context.appTheme;

    return UserShellScaffold(
      title: 'Find Teachers',
      roleLabel: 'Parent',
      activeRoutePath: UserRoutePaths.parentFindTeachers,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppHeroBanner(
            eyebrow: 'Tutor Discovery',
            title: 'Discover Approved Tutors',
            subtitle:
                'Search verified teachers by subject, class level, or city. Direct contact stays hidden until match unlock.',
            leading: AppAvatar(
              label: 'FT',
              icon: Icons.person_search_outlined,
              size: 48,
              backgroundColor: themeExt.brandSurface,
              foregroundColor: AppColors.primary,
            ),
            footer: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                LayoutBuilder(
                  builder: (context, constraints) {
                    final wide = constraints.maxWidth >= 680;
                    if (wide) {
                      return Row(
                        children: [
                          Expanded(
                            child: AppTextField(
                              controller: _subjectController,
                              label: 'Subject',
                              hintText: 'e.g. Mathematics',
                              prefixIcon: const Icon(Icons.menu_book_outlined),
                            ),
                          ),
                          const SizedBox(width: AppSpacing.md),
                          Expanded(
                            child: AppTextField(
                              controller: _gradeController,
                              label: 'Class / Grade',
                              hintText: 'e.g. Class 10',
                              prefixIcon: const Icon(Icons.school_outlined),
                            ),
                          ),
                          const SizedBox(width: AppSpacing.md),
                          Expanded(
                            child: AppTextField(
                              controller: _cityController,
                              label: 'City',
                              hintText: 'e.g. Jaipur',
                              prefixIcon:
                                  const Icon(Icons.location_city_outlined),
                            ),
                          ),
                        ],
                      );
                    }
                    return Column(
                      children: [
                        AppTextField(
                          controller: _subjectController,
                          label: 'Subject',
                          hintText: 'e.g. Mathematics',
                          prefixIcon: const Icon(Icons.menu_book_outlined),
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        AppTextField(
                          controller: _gradeController,
                          label: 'Class / Grade',
                          hintText: 'e.g. Class 10',
                          prefixIcon: const Icon(Icons.school_outlined),
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        AppTextField(
                          controller: _cityController,
                          label: 'City',
                          hintText: 'e.g. Jaipur',
                          prefixIcon: const Icon(Icons.location_city_outlined),
                        ),
                      ],
                    );
                  },
                ),
                const SizedBox(height: AppSpacing.md),
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.sm,
                  children: [
                    PrimaryButton(
                      label: 'Search Tutors',
                      icon: Icons.search_outlined,
                      onPressed: _applyFilters,
                    ),
                    if (filter.hasActiveFilters)
                      AppOutlinedButton(
                        label: 'Clear Filters',
                        icon: Icons.filter_alt_off_outlined,
                        onPressed: _clearFilters,
                      ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          teachersAsync.when(
            loading: () => const AppSkeletonList(),
            error: (error, _) => AppErrorState(
              title: 'Unable to Search Tutors',
              message: error is ParentApiException
                  ? error.message
                  : 'Could not retrieve approved teacher listings right now.',
              onRetry: () => ref.invalidate(approvedTeachersProvider(filter)),
            ),
            data: (teachers) {
              if (teachers.isEmpty) {
                return AppCard(
                  child: AppEmptyState(
                    icon: Icons.person_search_outlined,
                    title: filter.hasActiveFilters
                        ? 'No Matching Tutors Found'
                        : 'No Approved Tutors Available Yet',
                    message: filter.hasActiveFilters
                        ? 'Try widening your subject, class level, or city filters.'
                        : 'Verified tutors will appear here once approved and accepting students.',
                    actionLabel: filter.hasActiveFilters
                        ? 'Clear Filters'
                        : 'Post Requirement Instead',
                    onAction: filter.hasActiveFilters
                        ? _clearFilters
                        : () =>
                            context.push(UserRoutePaths.parentRequirementNew),
                  ),
                );
              }

              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final teacher in teachers) ...[
                    _TeacherListingCard(
                      teacher: teacher,
                      textSecondary: themeExt.textSecondary,
                      onViewProfile: () => context.push(
                        UserRoutePaths.parentTeacherDetailPath(
                          teacher.teacherId,
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                  ],
                  if (filter.offset > 0 || teachers.length >= filter.limit)
                    Wrap(
                      spacing: AppSpacing.sm,
                      runSpacing: AppSpacing.sm,
                      alignment: WrapAlignment.spaceBetween,
                      children: [
                        AppOutlinedButton(
                          label: 'Previous Page',
                          onPressed: filter.offset > 0
                              ? () => _setPageOffset(
                                    filter,
                                    filter.offset - filter.limit,
                                  )
                              : null,
                        ),
                        SecondaryButton(
                          label: 'Next Page',
                          onPressed: teachers.length >= filter.limit
                              ? () => _setPageOffset(
                                    filter,
                                    filter.offset + filter.limit,
                                  )
                              : null,
                        ),
                      ],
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

class _TeacherListingCard extends StatelessWidget {
  const _TeacherListingCard({
    required this.teacher,
    required this.textSecondary,
    required this.onViewProfile,
  });

  final ApprovedTeacherListing teacher;
  final Color textSecondary;
  final VoidCallback onViewProfile;

  @override
  Widget build(BuildContext context) {
    final locationText =
        teacher.baseCity != null && teacher.baseCity!.trim().isNotEmpty
            ? '${teacher.baseCity} · ${teacher.serviceRadiusKm} km radius'
            : '${teacher.serviceRadiusKm} km service radius';

    final themeExt = context.appTheme;
    return AppCard(
      elevated: true,
      onTap: onViewProfile,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppAvatar(
                label: teacher.fullName,
                size: 48,
                verified: teacher.isAcceptingStudents,
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      teacher.fullName,
                      style: AppTypography.titleMedium.copyWith(
                        color: themeExt.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      teacher.headline?.trim().isNotEmpty == true
                          ? teacher.headline!
                          : locationText,
                      style: AppTypography.bodySmall.copyWith(
                        color: textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              AppBadge(
                label:
                    teacher.isAcceptingStudents ? 'Approved Tutor' : 'Paused',
                variant: teacher.isAcceptingStudents
                    ? AppBadgeVariant.success
                    : AppBadgeVariant.warning,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Wrap(
            spacing: AppSpacing.md,
            runSpacing: AppSpacing.xs,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.location_on_outlined,
                    size: 15,
                    color: textSecondary,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    locationText,
                    style:
                        AppTypography.bodySmall.copyWith(color: textSecondary),
                  ),
                ],
              ),
              if (teacher.hourlyRateMin != null ||
                  teacher.hourlyRateMax != null)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.currency_rupee,
                      size: 15,
                      color: AppColors.primary,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      'Rate: ${_formatRateRange(teacher.hourlyRateMin, teacher.hourlyRateMax)} / hr',
                      style: AppTypography.labelMedium.copyWith(
                        color: themeExt.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
            ],
          ),
          if (teacher.bio != null && teacher.bio!.trim().isNotEmpty) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(
              teacher.bio!.trim(),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.bodyMedium.copyWith(
                color: themeExt.textSecondary,
              ),
            ),
          ],
          if (teacher.subjects.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: AppSpacing.xs,
              runSpacing: AppSpacing.xs,
              children: [
                for (final subject in teacher.subjects.take(6))
                  Chip(
                    label: Text(
                      '${subject.subjectName} (${subject.gradeLevel})',
                      style: AppTypography.labelSmall,
                    ),
                    visualDensity: VisualDensity.compact,
                  ),
              ],
            ),
          ],
          const SizedBox(height: AppSpacing.md),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              PrimaryButton(
                label: 'View Profile & Qualifications',
                icon: Icons.person_outline,
                onPressed: onViewProfile,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

String _formatRateRange(double? min, double? max) {
  if (min != null && max != null) {
    return '₹${min.toStringAsFixed(0)} – ₹${max.toStringAsFixed(0)}';
  }
  if (min != null) return 'From ₹${min.toStringAsFixed(0)}';
  if (max != null) return 'Up to ₹${max.toStringAsFixed(0)}';
  return 'Negotiable';
}
