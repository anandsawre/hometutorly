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

/// Phase 3 Saved Tutors screen matching Reference Image 13.
///
/// NOTE: The frozen V1.6.3 database schema does not include a `saved_tutors`
/// table. Bookmarks are therefore scoped safely to the current session via
/// [savedTutorIdsProvider] and surfaced transparently to the user.
class ParentSavedTutorsScreen extends ConsumerStatefulWidget {
  /// Creates a [ParentSavedTutorsScreen].
  const ParentSavedTutorsScreen({super.key});

  @override
  ConsumerState<ParentSavedTutorsScreen> createState() =>
      _ParentSavedTutorsScreenState();
}

class _ParentSavedTutorsScreenState
    extends ConsumerState<ParentSavedTutorsScreen> {
  final _searchController = TextEditingController();
  String _selectedSubject = 'All';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final savedIds = ref.watch(savedTutorIdsProvider);
    final teachersAsync = ref.watch(
      approvedTeachersProvider(const TeacherSearchFilter(limit: 50)),
    );
    final query = _searchController.text.trim().toLowerCase();

    return UserShellScaffold(
      title: 'Saved Tutors',
      roleLabel: 'Parent',
      activeRoutePath: UserRoutePaths.parentFindTeachers,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(
                Icons.favorite_border_rounded,
                color: AppColors.primary,
                size: 24,
              ),
              const SizedBox(width: AppSpacing.xs + 2),
              Expanded(
                child: Text(
                  'Saved Tutors',
                  style: AppTypography.headlineSmall.copyWith(
                    color: AppColors.navy,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.3,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            'Your shortlisted tutors for quick access and comparison.',
            style: AppTypography.bodySmall.copyWith(
              color: const Color(0xFF64748B),
            ),
          ),
          const SizedBox(height: AppSpacing.md),

          // Honest schema disclosure banner.
          const AppStatusBanner(
            title: 'Session Shortlist',
            message:
                'Saved tutors are stored for your current session. Persistent server-side bookmarking requires a dedicated database table in a future approved schema release.',
          ),
          const SizedBox(height: AppSpacing.md),

          Phase3PillSearchField(
            controller: _searchController,
            hintText: 'Search in saved tutors...',
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: AppSpacing.sm + 2),

          teachersAsync.when(
            loading: () => const AppSkeletonList(),
            error: (error, _) => AppErrorState(
              title: 'Unable to Load Tutors',
              message: error is ParentApiException
                  ? error.message
                  : 'Could not retrieve tutor profiles right now.',
              onRetry: () => ref.invalidate(
                approvedTeachersProvider(const TeacherSearchFilter(limit: 50)),
              ),
            ),
            data: (allTeachers) {
              final savedTutors = allTeachers
                  .where((t) => savedIds.contains(t.teacherId))
                  .toList(growable: false);

              final subjectChips = <String>{
                'All',
                for (final t in savedTutors)
                  for (final s in t.subjects) s.subjectName,
              }.toList(growable: false);

              final filtered = savedTutors.where((t) {
                final matchesQuery = query.isEmpty ||
                    t.fullName.toLowerCase().contains(query) ||
                    (t.baseCity?.toLowerCase().contains(query) ?? false) ||
                    t.subjects.any(
                      (s) => s.subjectName.toLowerCase().contains(query),
                    );
                final matchesSubject = _selectedSubject == 'All' ||
                    t.subjects.any((s) => s.subjectName == _selectedSubject);
                return matchesQuery && matchesSubject;
              }).toList(growable: false);

              if (savedTutors.isEmpty) {
                return AppCard(
                  child: AppEmptyState(
                    icon: Icons.favorite_border_rounded,
                    title: 'No Saved Tutors Yet',
                    message:
                        'Tap the heart icon on any approved tutor profile to shortlist them here for quick access.',
                    actionLabel: 'Find Tutors',
                    onAction: () =>
                        context.go(UserRoutePaths.parentFindTeachers),
                  ),
                );
              }

              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        for (final chip in subjectChips) ...[
                          ChoiceChip(
                            label: Text(chip),
                            selected: _selectedSubject == chip,
                            selectedColor: AppColors.primary,
                            labelStyle: AppTypography.labelSmall.copyWith(
                              color: _selectedSubject == chip
                                  ? Colors.white
                                  : AppColors.navy,
                              fontWeight: FontWeight.w700,
                            ),
                            onSelected: (_) =>
                                setState(() => _selectedSubject = chip),
                          ),
                          const SizedBox(width: AppSpacing.xs),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  if (filtered.isEmpty)
                    const AppCard(
                      child: AppEmptyState(
                        icon: Icons.search_off_rounded,
                        title: 'No Matching Saved Tutors',
                        message:
                            'Try clearing your search query or switching subject filters.',
                      ),
                    )
                  else
                    for (final tutor in filtered) ...[
                      _SavedTutorCard(
                        tutor: tutor,
                        onUnsave: () => ref
                            .read(savedTutorIdsProvider.notifier)
                            .remove(tutor.teacherId),
                        onViewProfile: () => context.push(
                          UserRoutePaths.parentTeacherDetailPath(
                            tutor.teacherId,
                          ),
                        ),
                        onMessage: () =>
                            context.go(UserRoutePaths.parentMessages),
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

class _SavedTutorCard extends StatelessWidget {
  const _SavedTutorCard({
    required this.tutor,
    required this.onUnsave,
    required this.onViewProfile,
    required this.onMessage,
  });

  final ApprovedTeacherListing tutor;
  final VoidCallback onUnsave;
  final VoidCallback onViewProfile;
  final VoidCallback onMessage;

  @override
  Widget build(BuildContext context) {
    final subjectsText = tutor.subjects.isNotEmpty
        ? tutor.subjects.map((s) => s.subjectName).toSet().take(3).join(', ')
        : 'Approved Tutor';

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: Colors.white,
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
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Phase3TutorAvatar(
            name: tutor.fullName,
            size: 68,
            verified: tutor.isAcceptingStudents,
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
                        tutor.fullName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.titleSmall.copyWith(
                          color: AppColors.navy,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Remove from saved tutors',
                      onPressed: onUnsave,
                      visualDensity: VisualDensity.compact,
                      icon: const Icon(
                        Icons.favorite_rounded,
                        color: AppColors.primary,
                        size: 20,
                      ),
                    ),
                  ],
                ),
                Text(
                  subjectsText,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.bodySmall.copyWith(
                    color: const Color(0xFF475569),
                  ),
                ),
                if (tutor.baseCity != null &&
                    tutor.baseCity!.trim().isNotEmpty) ...[
                  const SizedBox(height: 3),
                  Row(
                    children: [
                      const Icon(
                        Icons.location_on_outlined,
                        size: 14,
                        color: AppColors.primary,
                      ),
                      const SizedBox(width: 2),
                      Text(
                        '${tutor.baseCity} · ${tutor.serviceRadiusKm} km',
                        style: AppTypography.labelSmall.copyWith(
                          color: const Color(0xFF64748B),
                        ),
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: AppSpacing.sm),
                Wrap(
                  spacing: AppSpacing.xs + 2,
                  runSpacing: AppSpacing.xs,
                  children: [
                    OutlinedButton.icon(
                      onPressed: onMessage,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.navy,
                        side: const BorderSide(color: Color(0xFFE2E8F0)),
                        shape: const StadiumBorder(),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                      ),
                      icon: const Icon(
                        Icons.chat_bubble_outline_rounded,
                        color: AppColors.primary,
                        size: 15,
                      ),
                      label: const Text('Message'),
                    ),
                    FilledButton(
                      onPressed: onViewProfile,
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        shape: const StadiumBorder(),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 6,
                        ),
                      ),
                      child: const Text('View Profile'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
