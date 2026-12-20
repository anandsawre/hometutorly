import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hometutorly_auth/hometutorly_auth.dart';
import 'package:hometutorly_core/hometutorly_core.dart';
import 'package:hometutorly_design_system/hometutorly_design_system.dart';
import 'package:hometutorly_models/hometutorly_models.dart';
import 'package:hometutorly_routing/hometutorly_routing.dart';

import '../../../app/router/user_router.dart';
import '../../../shared/widgets/user_shell_scaffold.dart';
import '../application/parent_providers.dart';
import '../domain/parent_models.dart';
import 'widgets/parent_phase3_components.dart';

/// Phase 3 Parent Home Dashboard matching Reference Image 09 while strictly
/// sourcing all counts, locations, requirements, and tutors from existing
/// Supabase-backed providers.
class ParentHomeScreen extends ConsumerStatefulWidget {
  /// Creates a [ParentHomeScreen].
  const ParentHomeScreen({super.key});

  @override
  ConsumerState<ParentHomeScreen> createState() => _ParentHomeScreenState();
}

class _ParentHomeScreenState extends ConsumerState<ParentHomeScreen> {
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _openSearch() {
    final query = _searchController.text.trim();
    ref.read(teacherSearchFilterProvider.notifier).state = TeacherSearchFilter(
      subject: query.isEmpty ? null : query,
    );
    context.go(UserRoutePaths.parentFindTeachers);
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(currentAppUserProvider);
    final summaryAsync = ref.watch(parentDashboardProvider);
    final addressesAsync = ref.watch(parentAddressesProvider);
    final recommendedAsync = ref.watch(
      approvedTeachersProvider(const TeacherSearchFilter(limit: 4)),
    );

    final displayName = user?.fullName.trim().isNotEmpty == true
        ? user!.fullName.trim()
        : 'Parent';

    final primaryLocation = addressesAsync.maybeWhen(
      data: (list) {
        if (list.isEmpty) return null;
        final primary = list.firstWhere(
          (a) => a.isPrimary,
          orElse: () => list.first,
        );
        final city = primary.city.trim();
        final state = primary.state.trim();
        if (city.isEmpty) return null;
        return state.isNotEmpty ? '$city, $state' : city;
      },
      orElse: () => null,
    );

    return UserShellScaffold(
      title: 'Parent Home',
      roleLabel: 'Parent',
      activeRoutePath: UserRoutePaths.parentHome,
      onRefresh: () async {
        ref
          ..invalidate(parentDashboardProvider)
          ..invalidate(parentAddressesProvider)
          ..invalidate(
            approvedTeachersProvider(const TeacherSearchFilter(limit: 4)),
          );
        await ref.read(parentDashboardProvider.future);
      },
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Greeting row + Location selector pill matching Ref 09.
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AppAvatar(
                    label: displayName,
                    size: 46,
                    verified: true,
                  ),
                  const SizedBox(width: AppSpacing.sm + 2),
                  Flexible(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Hello, $displayName',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.titleMedium.copyWith(
                            color: AppColors.navy,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.3,
                          ),
                        ),
                        Text(
                          'Parent Account',
                          style: AppTypography.bodySmall.copyWith(
                            color: const Color(0xFF64748B),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              _LocationPillButton(
                label: primaryLocation ?? 'Add Location',
                onTap: () => context.push(
                  primaryLocation == null
                      ? UserRoutePaths.parentAddressSetup
                      : UserRoutePaths.parentAddresses,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),

          // Rounded pill search bar with filter button.
          Phase3PillSearchField(
            controller: _searchController,
            hintText: 'Find tutors, subjects or classes',
            onSubmitted: (_) => _openSearch(),
            onFilterTap: _openSearch,
          ),
          const SizedBox(height: AppSpacing.md),

          // Promotional pink hero banner using Phase 1 studio illustration.
          _ParentHeroPromoBanner(
            onPostRequirement: () =>
                context.push(UserRoutePaths.parentRequirementNew),
          ),
          const SizedBox(height: AppSpacing.md),

          // Four Quick Actions matching Ref 09.
          LayoutBuilder(
            builder: (context, constraints) {
              final columns = constraints.maxWidth >= 600 ? 4 : 4;
              const spacing = AppSpacing.sm;
              final tileWidth =
                  (constraints.maxWidth - spacing * (columns - 1)) / columns;
              return Row(
                children: [
                  SizedBox(
                    width: tileWidth,
                    child: Phase3QuickActionTile(
                      icon: Icons.add_box_rounded,
                      label: 'Post\nRequirement',
                      backgroundColor: const Color(0xFFFFEEF4),
                      iconColor: AppColors.primary,
                      onTap: () =>
                          context.push(UserRoutePaths.parentRequirementNew),
                    ),
                  ),
                  const SizedBox(width: spacing),
                  SizedBox(
                    width: tileWidth,
                    child: Phase3QuickActionTile(
                      icon: Icons.search_rounded,
                      label: 'Find\nTutors',
                      backgroundColor: const Color(0xFFEDF4FF),
                      iconColor: AppColors.secondary,
                      onTap: () =>
                          context.go(UserRoutePaths.parentFindTeachers),
                    ),
                  ),
                  const SizedBox(width: spacing),
                  SizedBox(
                    width: tileWidth,
                    child: Phase3QuickActionTile(
                      icon: Icons.bookmark_outline_rounded,
                      label: 'Saved\nTutors',
                      backgroundColor: const Color(0xFFFFF8E6),
                      iconColor: const Color(0xFFD97706),
                      onTap: () =>
                          context.push(UserRoutePaths.parentSavedTutors),
                    ),
                  ),
                  const SizedBox(width: spacing),
                  SizedBox(
                    width: tileWidth,
                    child: Phase3QuickActionTile(
                      icon: Icons.chat_bubble_outline_rounded,
                      label: 'Messages',
                      backgroundColor: const Color(0xFFF4EEFF),
                      iconColor: const Color(0xFF6D28D9),
                      onTap: () => context.go(UserRoutePaths.parentMessages),
                    ),
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: AppSpacing.lg),

          // Real server-backed Activity & Recent Requirements.
          summaryAsync.when(
            loading: () => const AppSkeletonList(),
            error: (error, _) {
              if (error is ConfigurationException) {
                return AppCard(
                  title: 'Backend Session Unavailable',
                  subtitle: 'Connect Supabase to load live Parent metrics',
                  child: Text(error.message, style: AppTypography.bodySmall),
                );
              }
              return AppErrorState(
                title: 'Unable to Load Dashboard',
                message: error is ParentApiException
                    ? error.message
                    : 'Could not load Parent dashboard metrics right now.',
                onRetry: () => ref.invalidate(parentDashboardProvider),
              );
            },
            data: (summary) => _DashboardActivitySection(summary: summary),
          ),
          const SizedBox(height: AppSpacing.lg),

          // Approved / Recommended Tutors preview from live backend query.
          Phase3SectionHeading(
            title: 'Approved Tutors for You',
            actionLabel: 'View All',
            onAction: () => context.go(UserRoutePaths.parentFindTeachers),
          ),
          const SizedBox(height: AppSpacing.sm),
          recommendedAsync.when(
            loading: () => const AppSkeletonList(itemCount: 2),
            error: (_, __) => AppCard(
              child: Text(
                'Approved tutor previews could not be loaded right now.',
                style: AppTypography.bodySmall.copyWith(
                  color: const Color(0xFF64748B),
                ),
              ),
            ),
            data: (teachers) {
              if (teachers.isEmpty) {
                return AppCard(
                  child: AppEmptyState(
                    icon: Icons.school_outlined,
                    title: 'No Approved Tutors Yet',
                    message:
                        'Verified tutors accepting students will appear here automatically.',
                    actionLabel: 'Post Requirement',
                    onAction: () =>
                        context.push(UserRoutePaths.parentRequirementNew),
                  ),
                );
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final teacher in teachers.take(3)) ...[
                    _RecommendedTutorPreviewCard(
                      teacher: teacher,
                      onViewProfile: () => context.push(
                        UserRoutePaths.parentTeacherDetailPath(
                          teacher.teacherId,
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm + 2),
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

class _LocationPillButton extends StatelessWidget {
  const _LocationPillButton({
    required this.label,
    required this.onTap,
  });

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        borderRadius: BorderRadius.circular(999),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: const Color(0xFFF3E4EA)),
            boxShadow: [
              BoxShadow(
                color: AppColors.navy.withValues(alpha: 0.04),
                blurRadius: 10,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.location_on_rounded,
                color: AppColors.primary,
                size: 16,
              ),
              const SizedBox(width: 4),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 140),
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.labelSmall.copyWith(
                    color: AppColors.navy,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 2),
              const Icon(
                Icons.keyboard_arrow_down_rounded,
                color: AppColors.primary,
                size: 16,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ParentHeroPromoBanner extends StatelessWidget {
  const _ParentHeroPromoBanner({required this.onPostRequirement});

  final VoidCallback onPostRequirement;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(22),
      child: InkWell(
        borderRadius: BorderRadius.circular(22),
        onTap: onPostRequirement,
        child: Container(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.md + 2,
            AppSpacing.md,
            AppSpacing.xs,
            AppSpacing.md,
          ),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            gradient: const LinearGradient(
              colors: [
                Color(0xFFFFF0F6),
                Color(0xFFFFE2EE),
              ],
            ),
            border: Border.all(color: const Color(0xFFFAD3E3)),
          ),
          child: Row(
            children: [
              Expanded(
                flex: 11,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    RichText(
                      text: TextSpan(
                        style: AppTypography.titleLarge.copyWith(
                          fontWeight: FontWeight.w800,
                          height: 1.15,
                          letterSpacing: -0.4,
                          fontSize: 19,
                        ),
                        children: const [
                          TextSpan(
                            text: 'Find the Right\n',
                            style: TextStyle(color: AppColors.navy),
                          ),
                          TextSpan(
                            text: 'Home Tutor\n',
                            style: TextStyle(color: AppColors.primary),
                          ),
                          TextSpan(
                            text: 'for Your Child',
                            style: TextStyle(color: AppColors.navy),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    const _BannerBullet(label: 'Verified Tutors'),
                    const SizedBox(height: 3),
                    const _BannerBullet(label: 'Near Your Location'),
                    const SizedBox(height: 3),
                    const _BannerBullet(label: 'All Classes & Subjects'),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                flex: 10,
                child: Image.asset(
                  'assets/images/onboarding_1_hero.png',
                  height: 128,
                  fit: BoxFit.contain,
                  errorBuilder: (_, __, ___) => const SizedBox(height: 100),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BannerBullet extends StatelessWidget {
  const _BannerBullet({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(
          Icons.check_circle_rounded,
          color: AppColors.primary,
          size: 14,
        ),
        const SizedBox(width: 5),
        Flexible(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.labelSmall.copyWith(
              color: AppColors.navy,
              fontWeight: FontWeight.w600,
              fontSize: 11.5,
            ),
          ),
        ),
      ],
    );
  }
}

class _DashboardActivitySection extends StatelessWidget {
  const _DashboardActivitySection({required this.summary});

  final ParentDashboardSummary summary;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (summary.addressCount == 0) ...[
          AppStatusBanner(
            variant: AppBadgeVariant.warning,
            title: 'Service Address Required',
            message:
                'Add at least one home or preferred locality address before posting a tuition requirement.',
            actionLabel: 'Add Address Now',
            onAction: () => context.push(UserRoutePaths.parentAddressSetup),
          ),
          const SizedBox(height: AppSpacing.md),
        ],
        Phase3SectionHeading(
          title: 'Your Activity',
          actionLabel: 'View All',
          onAction: () => context.go(UserRoutePaths.parentRequirements),
        ),
        const SizedBox(height: AppSpacing.sm),
        Row(
          children: [
            Expanded(
              child: Phase3ActivityTile(
                icon: Icons.assignment_outlined,
                value: '${summary.openRequirementsCount}',
                label: 'Open\nRequests',
                backgroundColor: const Color(0xFFFFEEF4),
                iconColor: AppColors.primary,
                onTap: () => context.go(UserRoutePaths.parentRequirements),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Phase3ActivityTile(
                icon: Icons.handshake_outlined,
                value: '${summary.matchesCount}',
                label: 'Matched\nTutors',
                backgroundColor: const Color(0xFFEDF4FF),
                iconColor: AppColors.secondary,
                onTap: () => context.push(UserRoutePaths.parentMatches),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Phase3ActivityTile(
                icon: Icons.school_outlined,
                value: '${summary.approvedTeachersCount}',
                label: 'Approved\nTutors',
                backgroundColor: const Color(0xFFECFDF3),
                iconColor: const Color(0xFF15803D),
                onTap: () => context.go(UserRoutePaths.parentFindTeachers),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Phase3ActivityTile(
                icon: Icons.notifications_outlined,
                value: '${summary.unreadNotificationsCount}',
                label: 'Unread\nAlerts',
                backgroundColor: const Color(0xFFF4EEFF),
                iconColor: const Color(0xFF6D28D9),
                onTap: () => context.push(UserRoutePaths.parentNotifications),
              ),
            ),
          ],
        ),
        if (summary.recentRequirements.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.lg),
          Phase3SectionHeading(
            title: 'Recent Tuition Requirements',
            actionLabel: 'Manage',
            onAction: () => context.go(UserRoutePaths.parentRequirements),
          ),
          const SizedBox(height: AppSpacing.sm),
          AppCard(
            elevated: true,
            child: Column(
              children: [
                for (final req in summary.recentRequirements) ...[
                  AppMenuTile(
                    icon: Icons.menu_book_outlined,
                    accentColor: req.status == RequirementStatus.open
                        ? const Color(0xFF15803D)
                        : AppColors.secondary,
                    title:
                        'Grade ${req.studentGrade}${req.board != null ? ' • ${req.board}' : ''}',
                    subtitle: req.subjects.isNotEmpty
                        ? req.subjects.join(', ')
                        : 'No subjects listed',
                    trailing: AppBadge(
                      label: req.status.displayLabel,
                      variant: req.status == RequirementStatus.open
                          ? AppBadgeVariant.success
                          : AppBadgeVariant.info,
                    ),
                    onTap: () => context.push(
                      UserRoutePaths.parentRequirementDetailPath(req.id),
                    ),
                  ),
                  if (req != summary.recentRequirements.last) const Divider(),
                ],
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _RecommendedTutorPreviewCard extends StatelessWidget {
  const _RecommendedTutorPreviewCard({
    required this.teacher,
    required this.onViewProfile,
  });

  final ApprovedTeacherListing teacher;
  final VoidCallback onViewProfile;

  String? get _rateText {
    final min = teacher.hourlyRateMin;
    final max = teacher.hourlyRateMax;
    if (min == null && max == null) return null;
    if (min != null && max != null && min != max) {
      return '₹${min.toStringAsFixed(0)}–${max.toStringAsFixed(0)}/hr';
    }
    return '₹${(min ?? max)!.toStringAsFixed(0)}/hr';
  }

  @override
  Widget build(BuildContext context) {
    final rate = _rateText;
    final subtitle = teacher.headline?.trim().isNotEmpty == true
        ? teacher.headline!.trim()
        : (teacher.subjects.isNotEmpty
            ? teacher.subjects.map((s) => s.subjectName).toSet().join(', ')
            : 'Approved Educator');

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md - 2),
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
        children: [
          Phase3TutorAvatar(
            name: teacher.fullName,
            size: 68,
            showCornerCheck: teacher.isAcceptingStudents,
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
                        teacher.fullName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.titleSmall.copyWith(
                          color: AppColors.navy,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    if (rate != null) ...[
                      const SizedBox(width: AppSpacing.xs),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          rate,
                          style: AppTypography.labelSmall.copyWith(
                            color: AppColors.primary,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.bodySmall.copyWith(
                    color: const Color(0xFF64748B),
                  ),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    if (teacher.baseCity != null &&
                        teacher.baseCity!.trim().isNotEmpty)
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.location_on_outlined,
                            size: 14,
                            color: AppColors.primary,
                          ),
                          const SizedBox(width: 2),
                          Text(
                            '${teacher.baseCity} · ${teacher.serviceRadiusKm} km',
                            style: AppTypography.labelSmall.copyWith(
                              color: const Color(0xFF475569),
                            ),
                          ),
                        ],
                      ),
                    SizedBox(
                      height: 30,
                      child: FilledButton(
                        onPressed: onViewProfile,
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          shape: const StadiumBorder(),
                          textStyle: AppTypography.labelSmall.copyWith(
                            fontWeight: FontWeight.w700,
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
        ],
      ),
    );
  }
}
