import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hometutorly_design_system/hometutorly_design_system.dart';
import 'package:hometutorly_routing/hometutorly_routing.dart';

import '../../../app/router/user_router.dart';
import '../../../shared/widgets/user_shell_scaffold.dart';
import '../application/teacher_providers.dart';
import '../domain/teacher_models.dart';

/// Displays open Parent tuition requirements (`status = 'open'`) strictly
/// excluding Parent contact identity and street address under RLS & privacy.
class TeacherOpportunitiesScreen extends ConsumerStatefulWidget {
  /// Creates a [TeacherOpportunitiesScreen].
  const TeacherOpportunitiesScreen({super.key});

  @override
  ConsumerState<TeacherOpportunitiesScreen> createState() =>
      _TeacherOpportunitiesScreenState();
}

class _TeacherOpportunitiesScreenState
    extends ConsumerState<TeacherOpportunitiesScreen> {
  final _subjectController = TextEditingController();
  final _gradeController = TextEditingController();
  final _minBudgetController = TextEditingController();
  String? _modeFilter;
  bool _syncedInitial = false;

  @override
  void dispose() {
    _subjectController.dispose();
    _gradeController.dispose();
    _minBudgetController.dispose();
    super.dispose();
  }

  void _applyFilters() {
    final minBudgetText = _minBudgetController.text.trim();
    final minBudget =
        minBudgetText.isEmpty ? null : double.tryParse(minBudgetText);
    ref.read(teacherOpportunityFilterProvider.notifier).state =
        TeacherOpportunityFilter(
      subjectQuery: _subjectController.text.trim().isEmpty
          ? null
          : _subjectController.text.trim(),
      gradeQuery: _gradeController.text.trim().isEmpty
          ? null
          : _gradeController.text.trim(),
      mode: _modeFilter,
      minBudget: minBudget,
    );
  }

  void _clearFilters() {
    _subjectController.clear();
    _gradeController.clear();
    _minBudgetController.clear();
    setState(() => _modeFilter = null);
    ref.read(teacherOpportunityFilterProvider.notifier).state =
        const TeacherOpportunityFilter();
  }

  @override
  Widget build(BuildContext context) {
    final filter = ref.watch(teacherOpportunityFilterProvider);
    if (!_syncedInitial) {
      _syncedInitial = true;
      _subjectController.text = filter.subjectQuery ?? '';
      _gradeController.text = filter.gradeQuery ?? '';
      _minBudgetController.text = filter.minBudget?.toStringAsFixed(0) ?? '';
      _modeFilter = filter.mode;
    }

    final opportunitiesAsync = ref.watch(teacherOpportunitiesProvider(filter));
    final themeExt = context.appTheme;

    return UserShellScaffold(
      title: 'Tuition Opportunities',
      roleLabel: 'Teacher',
      activeRoutePath: UserRoutePaths.teacherOpportunities,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const AppStatusBanner(
            title: 'Parent Contact Privacy & Workflow Notice (C-02)',
            message:
                'Open tuition requirements hide Parent names, phones, and street addresses. Platform matching pairs tutors with open needs until C-02 rules are finalized.',
          ),
          const SizedBox(height: AppSpacing.lg),
          AppHeroBanner(
            eyebrow: 'Tutor Marketplace',
            title: 'Filter Open Tuition Requirements',
            subtitle:
                'Refine opportunities by subject, grade, mode, or monthly budget.',
            accentColor: AppColors.secondary,
            leading: const AppAvatar(
              label: 'Opportunities',
              size: 52,
              backgroundColor: Color(0xFFDCE8FC),
              foregroundColor: AppColors.secondary,
              icon: Icons.explore_rounded,
            ),
            footer: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                LayoutBuilder(
                  builder: (context, constraints) {
                    if (constraints.maxWidth >= 680) {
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
                              controller: _minBudgetController,
                              label: 'Min Budget (INR)',
                              hintText: 'e.g. 3000',
                              keyboardType: TextInputType.number,
                              prefixIcon:
                                  const Icon(Icons.currency_rupee_outlined),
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
                          controller: _minBudgetController,
                          label: 'Min Budget (INR)',
                          hintText: 'e.g. 3000',
                          keyboardType: TextInputType.number,
                          prefixIcon: const Icon(Icons.currency_rupee_outlined),
                        ),
                      ],
                    );
                  },
                ),
                const SizedBox(height: AppSpacing.md),
                Wrap(
                  spacing: AppSpacing.xs,
                  runSpacing: AppSpacing.xs,
                  children: [
                    FilterChip(
                      label: const Text('All Modes'),
                      selected: _modeFilter == null,
                      onSelected: (_) => setState(() => _modeFilter = null),
                    ),
                    for (final mode in const <(String, String)>[
                      ('home', 'Home Tuition'),
                      ('online', 'Online'),
                      ('both', 'Home or Online'),
                    ])
                      FilterChip(
                        label: Text(mode.$2),
                        selected: _modeFilter == mode.$1,
                        onSelected: (_) =>
                            setState(() => _modeFilter = mode.$1),
                      ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.sm,
                  children: [
                    PrimaryButton(
                      label: 'Apply Filters',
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
          opportunitiesAsync.when(
            loading: () => const AppSkeletonList(),
            error: (error, _) => AppErrorState(
              title: 'Unable to Load Opportunities',
              message: error is TeacherApiException
                  ? error.message
                  : 'Could not retrieve open tuition requirements right now.',
              onRetry: () =>
                  ref.invalidate(teacherOpportunitiesProvider(filter)),
            ),
            data: (items) {
              if (items.isEmpty) {
                return AppCard(
                  child: AppEmptyState(
                    icon: Icons.explore_off_outlined,
                    title: filter.hasActiveFilters
                        ? 'No Matching Opportunities'
                        : 'No Open Tuition Requirements',
                    message: filter.hasActiveFilters
                        ? 'Try widening your subject, class, mode, or budget filters.'
                        : 'New open requirements posted by Parents will appear here.',
                    actionLabel: filter.hasActiveFilters
                        ? 'Clear Filters'
                        : 'View My Matches',
                    onAction: filter.hasActiveFilters
                        ? _clearFilters
                        : () => context.go(UserRoutePaths.teacherMatches),
                  ),
                );
              }

              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final item in items) ...[
                    _OpportunityCard(
                      opportunity: item,
                      textSecondary: themeExt.textSecondary,
                      onOpen: () => context.push(
                        UserRoutePaths.teacherOpportunityDetailPath(item.id),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                  ],
                  if (filter.offset > 0 || items.length >= filter.limit)
                    Wrap(
                      spacing: AppSpacing.sm,
                      runSpacing: AppSpacing.sm,
                      alignment: WrapAlignment.spaceBetween,
                      children: [
                        AppOutlinedButton(
                          label: 'Previous Page',
                          onPressed: filter.offset > 0
                              ? () => ref
                                      .read(
                                        teacherOpportunityFilterProvider
                                            .notifier,
                                      )
                                      .state = filter.copyWith(
                                    offset: (filter.offset - filter.limit)
                                        .clamp(0, 1 << 30),
                                  )
                              : null,
                        ),
                        SecondaryButton(
                          label: 'Next Page',
                          onPressed: items.length >= filter.limit
                              ? () => ref
                                      .read(
                                        teacherOpportunityFilterProvider
                                            .notifier,
                                      )
                                      .state = filter.copyWith(
                                    offset: filter.offset + filter.limit,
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

class _OpportunityCard extends StatelessWidget {
  const _OpportunityCard({
    required this.opportunity,
    required this.textSecondary,
    required this.onOpen,
  });

  final TuitionOpportunity opportunity;
  final Color textSecondary;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final subtitleParts = <String>[
      if (opportunity.board != null && opportunity.board!.trim().isNotEmpty)
        opportunity.board!.trim(),
      if (opportunity.sessionsPerWeek != null)
        '${opportunity.sessionsPerWeek} sessions/wk',
      if (opportunity.budgetMin != null || opportunity.budgetMax != null)
        _formatBudget(opportunity.budgetMin, opportunity.budgetMax),
    ];

    return AppCard(
      elevated: true,
      onTap: onOpen,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const AppAvatar(
                label: 'Tuition Requirement',
                size: 46,
                backgroundColor: Color(0xFFDCE8FC),
                foregroundColor: AppColors.secondary,
                icon: Icons.school_rounded,
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      opportunity.studentGrade,
                      style: AppTypography.titleMedium.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (subtitleParts.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        subtitleParts.join(' · '),
                        style: AppTypography.bodySmall.copyWith(
                          color: textSecondary,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              opportunity.mode != null
                  ? AppBadge(
                      label: opportunity.mode!,
                      variant: AppBadgeVariant.info,
                    )
                  : const AppBadge(
                      label: 'Open',
                      variant: AppBadgeVariant.success,
                    ),
            ],
          ),
          if (opportunity.subjects.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.md),
            Wrap(
              spacing: AppSpacing.xs,
              runSpacing: AppSpacing.xs,
              children: [
                for (final subject in opportunity.subjects)
                  Chip(
                    label: Text(subject, style: AppTypography.labelSmall),
                    visualDensity: VisualDensity.compact,
                  ),
              ],
            ),
          ],
          if (opportunity.notes != null &&
              opportunity.notes!.trim().isNotEmpty) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(
              opportunity.notes!.trim(),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.bodySmall.copyWith(color: textSecondary),
            ),
          ],
          const SizedBox(height: AppSpacing.md),
          AppOutlinedButton(
            label: 'View Requirement Details',
            icon: Icons.visibility_outlined,
            onPressed: onOpen,
          ),
        ],
      ),
    );
  }
}

String _formatBudget(double? min, double? max) {
  if (min != null && max != null) {
    return '₹${min.toStringAsFixed(0)}–₹${max.toStringAsFixed(0)}';
  }
  if (min != null) return 'From ₹${min.toStringAsFixed(0)}';
  if (max != null) return 'Up to ₹${max.toStringAsFixed(0)}';
  return 'Flexible';
}
