import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hometutorly_auth/hometutorly_auth.dart';
import 'package:hometutorly_core/hometutorly_core.dart';
import 'package:hometutorly_design_system/hometutorly_design_system.dart';
import 'package:hometutorly_routing/hometutorly_routing.dart';

import '../../../app/router/user_router.dart';
import '../../../shared/widgets/user_shell_scaffold.dart';
import '../application/teacher_providers.dart';
import '../domain/teacher_models.dart';
import 'widgets/teacher_verification_components.dart';

/// Live Teacher Home Dashboard displaying verification status, Supabase-backed
/// statistics, onboarding readiness progress, recent opportunities, and matches.
class TeacherHomeScreen extends ConsumerWidget {
  /// Creates a [TeacherHomeScreen].
  const TeacherHomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentAppUserProvider);
    final statsAsync = ref.watch(teacherDashboardStatsProvider);
    final displayName = user?.fullName.trim().isNotEmpty == true
        ? user!.fullName.trim()
        : 'Teacher';

    return UserShellScaffold(
      title: 'Teacher Home',
      roleLabel: 'Teacher',
      activeRoutePath: UserRoutePaths.teacherHome,
      onRefresh: () async {
        ref.invalidate(teacherDashboardStatsProvider);
        await ref.read(teacherDashboardStatsProvider.future);
      },
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppHeroBanner(
            eyebrow: 'Tutor Portal',
            title: 'Teacher Dashboard',
            subtitle:
                'Welcome back, $displayName. Track verification, tuition leads, and assigned matches.',
            accentColor: AppColors.secondary,
            leading: AppAvatar(
              label: displayName,
              size: 48,
              backgroundColor: context.appTheme.infoSurface,
              foregroundColor: AppColors.secondary,
            ),
            trailing: const AppBadge(
              label: 'Tutor Portal',
              variant: AppBadgeVariant.info,
            ),
            footer: Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                PrimaryButton(
                  label: 'Onboarding Wizard',
                  icon: Icons.checklist_outlined,
                  onPressed: () =>
                      context.push(UserRoutePaths.teacherOnboarding),
                ),
                SecondaryButton(
                  label: 'Browse Tuitions',
                  icon: Icons.explore_outlined,
                  onPressed: () =>
                      context.go(UserRoutePaths.teacherOpportunities),
                ),
                AppOutlinedButton(
                  label: 'Verification & Docs',
                  icon: Icons.verified_user_outlined,
                  onPressed: () =>
                      context.push(UserRoutePaths.teacherDocuments),
                ),
                AppOutlinedButton(
                  label: 'Matched Students',
                  icon: Icons.handshake_outlined,
                  onPressed: () => context.go(UserRoutePaths.teacherMatches),
                ),
                AppOutlinedButton(
                  label: 'Messages',
                  icon: Icons.chat_bubble_outline,
                  onPressed: () => context.push(UserRoutePaths.teacherMessages),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          statsAsync.when(
            loading: () => const AppSkeletonList(),
            error: (error, _) {
              if (error is ConfigurationException) {
                return AppCard(
                  title: 'Backend Session Unavailable',
                  subtitle: 'Connect Supabase to load live Teacher statistics',
                  child: Text(
                    error.message,
                    style: AppTypography.bodySmall,
                  ),
                );
              }
              return AppErrorState(
                title: 'Unable to Load Teacher Dashboard',
                message: error is TeacherApiException
                    ? error.message
                    : 'Could not load live Teacher dashboard statistics.',
                onRetry: () => ref.invalidate(teacherDashboardStatsProvider),
              );
            },
            data: (stats) => _DashboardStatsBody(stats: stats),
          ),
        ],
      ),
    );
  }
}

class _DashboardStatsBody extends StatelessWidget {
  const _DashboardStatsBody({required this.stats});

  final TeacherDashboardStats stats;

  @override
  Widget build(BuildContext context) {
    final full = stats.fullProfile;
    final profile = full.profile;
    final themeExt = context.appTheme;
    final scheme = Theme.of(context).colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TeacherVerificationBanner(
          status: profile.verificationStatus,
          hasDocuments: full.documents.isNotEmpty,
          rejectionReason: profile.rejectionReason,
          verifiedAt: profile.verifiedAt,
          actionLabel: 'Manage Verification',
          onAction: () => context.push(UserRoutePaths.teacherDocuments),
        ),
        const SizedBox(height: AppSpacing.lg),
        AppCard(
          title: 'Onboarding Readiness',
          subtitle:
              'Complete every section to strengthen your verification & matching profile',
          trailing: TextButton(
            onPressed: () => context.push(UserRoutePaths.teacherOnboarding),
            child: const Text('Continue Setup'),
          ),
          child: AppCompletionBar(
            label: 'Sections completed',
            completed: full.completedChecklistCount,
            total: TeacherFullProfile.totalChecklistCount,
            accentColor: full.completedChecklistCount >=
                    TeacherFullProfile.totalChecklistCount
                ? themeExt.success
                : scheme.primary,
          ),
        ),
        const SizedBox(height: AppSpacing.xl),
        const AppSectionHeader(
          title: 'Performance Overview',
          subtitle: 'Real-time counts from your Teacher account',
        ),
        const SizedBox(height: AppSpacing.md),
        LayoutBuilder(
          builder: (context, constraints) {
            final crossCount = constraints.maxWidth >= 720 ? 4 : 2;
            const spacing = AppSpacing.md;
            final cardWidth =
                (constraints.maxWidth - spacing * (crossCount - 1)) /
                    crossCount;

            return Wrap(
              spacing: spacing,
              runSpacing: spacing,
              children: [
                SizedBox(
                  width: cardWidth,
                  child: AppStatCard(
                    label: 'Open Tuitions',
                    value: '${stats.openOpportunitiesCount}',
                    subtitle: 'No Parent PII shown',
                    icon: Icons.explore_outlined,
                    accentColor: AppColors.secondary,
                    onTap: () =>
                        context.go(UserRoutePaths.teacherOpportunities),
                  ),
                ),
                SizedBox(
                  width: cardWidth,
                  child: AppStatCard(
                    label: 'Assigned Matches',
                    value: '${stats.assignedMatchesCount}',
                    subtitle: '${stats.unlockedMatchesCount} unlocked',
                    icon: Icons.handshake_outlined,
                    accentColor: themeExt.success,
                    onTap: () => context.go(UserRoutePaths.teacherMatches),
                  ),
                ),
                SizedBox(
                  width: cardWidth,
                  child: AppStatCard(
                    label: 'Readiness',
                    value:
                        '${full.completedChecklistCount}/${TeacherFullProfile.totalChecklistCount}',
                    subtitle: 'Profile checklist',
                    icon: Icons.task_alt_outlined,
                    accentColor: scheme.primary,
                    onTap: () => context.push(UserRoutePaths.teacherOnboarding),
                  ),
                ),
                SizedBox(
                  width: cardWidth,
                  child: AppStatCard(
                    label: 'Unread Alerts',
                    value: '${stats.unreadNotificationsCount}',
                    subtitle: full.publishedReviewsCount > 0 &&
                            full.averageRating != null
                        ? '${full.averageRating!.toStringAsFixed(1)}★ (${full.publishedReviewsCount})'
                        : 'Account notifications',
                    icon: Icons.notifications_outlined,
                    accentColor: themeExt.warning,
                    onTap: () =>
                        context.push(UserRoutePaths.teacherNotifications),
                  ),
                ),
              ],
            );
          },
        ),
        const SizedBox(height: AppSpacing.xl),
        AppCard(
          elevated: true,
          title: 'Recent Open Tuition Opportunities',
          subtitle: stats.recentOpportunities.isEmpty
              ? 'No open tuition requirements currently'
              : 'Latest ${stats.recentOpportunities.length} open requirement(s)',
          trailing: TextButton(
            onPressed: () => context.go(UserRoutePaths.teacherOpportunities),
            child: const Text('Browse All'),
          ),
          child: stats.recentOpportunities.isEmpty
              ? AppEmptyState(
                  icon: Icons.explore_off_outlined,
                  title: 'No Open Opportunities Right Now',
                  message:
                      'Open Parent tuition requirements will appear here once posted.',
                  actionLabel: 'Complete Your Profile',
                  onAction: () =>
                      context.push(UserRoutePaths.teacherOnboarding),
                )
              : Column(
                  children: [
                    for (final item in stats.recentOpportunities) ...[
                      AppMenuTile(
                        icon: Icons.menu_book_outlined,
                        accentColor: AppColors.secondary,
                        title:
                            '${item.studentGrade}${item.board != null ? ' · ${item.board}' : ''}',
                        subtitle: item.subjects.isNotEmpty
                            ? item.subjects.join(', ')
                            : 'Subjects flexible',
                        trailing: item.mode != null
                            ? AppBadge(
                                label: item.mode!,
                                variant: AppBadgeVariant.info,
                              )
                            : null,
                        onTap: () => context.push(
                          UserRoutePaths.teacherOpportunityDetailPath(item.id),
                        ),
                      ),
                      if (item != stats.recentOpportunities.last)
                        const Divider(),
                    ],
                  ],
                ),
        ),
        const SizedBox(height: AppSpacing.lg),
        AppCard(
          title: 'Recent Assigned Matches',
          subtitle: stats.recentMatches.isEmpty
              ? 'No assigned matches yet'
              : 'Latest ${stats.recentMatches.length} assigned match(es)',
          trailing: TextButton(
            onPressed: () => context.go(UserRoutePaths.teacherMatches),
            child: const Text('View Matches'),
          ),
          child: stats.recentMatches.isEmpty
              ? const AppEmptyState(
                  icon: Icons.handshake_outlined,
                  title: 'No Matches Yet',
                  message:
                      'Matches assigned by coordinators appear here when ready for review or contact unlock.',
                )
              : Column(
                  children: [
                    for (final match in stats.recentMatches) ...[
                      AppMenuTile(
                        icon: match.isUnlocked
                            ? Icons.lock_open_outlined
                            : Icons.lock_outline,
                        accentColor: match.isUnlocked
                            ? themeExt.success
                            : themeExt.warning,
                        title: match.studentGrade?.trim().isNotEmpty == true
                            ? 'Grade ${match.studentGrade!}${match.board != null ? ' · ${match.board}' : ''}'
                            : 'Assigned Match',
                        subtitle: match.subjects.isNotEmpty
                            ? match.subjects.join(', ')
                            : 'Status: ${match.status}',
                        trailing: AppBadge(
                          label: match.isUnlocked ? 'Unlocked' : match.status,
                          variant: match.isUnlocked
                              ? AppBadgeVariant.success
                              : AppBadgeVariant.info,
                        ),
                        onTap: () => context.push(
                          UserRoutePaths.teacherMatchUnlockPath(match.matchId),
                        ),
                      ),
                      if (match != stats.recentMatches.last) const Divider(),
                    ],
                  ],
                ),
        ),
      ],
    );
  }
}
