import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hometutorly_auth/hometutorly_auth.dart';
import 'package:hometutorly_core/hometutorly_core.dart';
import 'package:hometutorly_design_system/hometutorly_design_system.dart';
import 'package:hometutorly_routing/hometutorly_routing.dart';

import '../../../app/router/user_router.dart';
import '../../../shared/widgets/user_shell_scaffold.dart';
import '../application/parent_providers.dart';
import '../domain/parent_models.dart';

/// Live home dashboard for the active Parent role.
class ParentHomeScreen extends ConsumerWidget {
  /// Creates a [ParentHomeScreen].
  const ParentHomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentAppUserProvider);
    final summaryAsync = ref.watch(parentDashboardProvider);
    final displayName = user?.fullName.trim().isNotEmpty == true
        ? user!.fullName.trim()
        : 'Parent';

    return UserShellScaffold(
      title: 'Parent Home',
      roleLabel: 'Parent',
      activeRoutePath: UserRoutePaths.parentHome,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppCard(
            elevated: true,
            title: 'Parent Dashboard',
            subtitle: 'Welcome back, $displayName',
            trailing: const AppBadge(label: 'Verified Portal'),
            child: Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                PrimaryButton(
                  label: 'Post Tuition Requirement',
                  icon: Icons.add_circle_outline,
                  onPressed: () =>
                      context.push(UserRoutePaths.parentRequirementNew),
                ),
                SecondaryButton(
                  label: 'Browse Tutors',
                  icon: Icons.search_outlined,
                  onPressed: () =>
                      context.go(UserRoutePaths.parentFindTeachers),
                ),
                AppOutlinedButton(
                  label: 'Matched Teachers',
                  icon: Icons.handshake_outlined,
                  onPressed: () => context.push(UserRoutePaths.parentMatches),
                ),
                AppOutlinedButton(
                  label: 'Notifications',
                  icon: Icons.notifications_outlined,
                  onPressed: () =>
                      context.push(UserRoutePaths.parentNotifications),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          summaryAsync.when(
            loading: () => const AppSkeletonList(),
            error: (error, _) {
              if (error is ConfigurationException) {
                return AppCard(
                  title: 'Backend Session Unavailable',
                  subtitle: 'Connect Supabase to load live Parent metrics',
                  child: Text(
                    error.message,
                    style: AppTypography.bodySmall,
                  ),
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
            data: (summary) => _DashboardContent(summary: summary),
          ),
        ],
      ),
    );
  }
}

class _DashboardContent extends StatelessWidget {
  const _DashboardContent({required this.summary});

  final ParentDashboardSummary summary;

  @override
  Widget build(BuildContext context) {
    final themeExt = context.appTheme;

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
          const SizedBox(height: AppSpacing.lg),
        ],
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
                  child: _MetricTile(
                    label: 'Open Requests',
                    value: '${summary.openRequirementsCount}',
                    subtitle: '${summary.requirementsCount} total',
                    icon: Icons.assignment_outlined,
                    onTap: () => context.go(UserRoutePaths.parentRequirements),
                  ),
                ),
                SizedBox(
                  width: cardWidth,
                  child: _MetricTile(
                    label: 'Approved Tutors',
                    value: '${summary.approvedTeachersCount}',
                    subtitle: 'Accepting students',
                    icon: Icons.school_outlined,
                    onTap: () => context.go(UserRoutePaths.parentFindTeachers),
                  ),
                ),
                SizedBox(
                  width: cardWidth,
                  child: _MetricTile(
                    label: 'Matches',
                    value: '${summary.matchesCount}',
                    subtitle: 'View statuses',
                    icon: Icons.handshake_outlined,
                    onTap: () => context.push(UserRoutePaths.parentMatches),
                  ),
                ),
                SizedBox(
                  width: cardWidth,
                  child: _MetricTile(
                    label: 'Unread Alerts',
                    value: '${summary.unreadNotificationsCount}',
                    subtitle: 'Notifications',
                    icon: Icons.notifications_active_outlined,
                    onTap: () =>
                        context.push(UserRoutePaths.parentNotifications),
                  ),
                ),
              ],
            );
          },
        ),
        const SizedBox(height: AppSpacing.lg),
        AppCard(
          title: 'Recent Tuition Requirements',
          subtitle: summary.recentRequirements.isEmpty
              ? 'No requirements posted yet'
              : 'Latest ${summary.recentRequirements.length} requirement(s)',
          trailing: TextButton(
            onPressed: () => context.go(UserRoutePaths.parentRequirements),
            child: const Text('View All'),
          ),
          child: summary.recentRequirements.isEmpty
              ? AppEmptyState(
                  icon: Icons.assignment_add,
                  title: 'No Requirements Yet',
                  message:
                      'Post your student grade, preferred subjects, schedule, and budget to match verified home tutors.',
                  actionLabel: 'Create Requirement',
                  onAction: () =>
                      context.push(UserRoutePaths.parentRequirementNew),
                )
              : Column(
                  children: [
                    for (final req in summary.recentRequirements) ...[
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(
                          'Grade ${req.studentGrade}${req.board != null ? ' • ${req.board}' : ''}',
                          style: AppTypography.titleSmall,
                        ),
                        subtitle: Text(
                          req.subjects.isNotEmpty
                              ? req.subjects.join(', ')
                              : 'No subjects listed',
                          style: AppTypography.bodySmall.copyWith(
                            color: themeExt.textSecondary,
                          ),
                        ),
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
                      if (req != summary.recentRequirements.last)
                        const Divider(),
                    ],
                  ],
                ),
        ),
        const SizedBox(height: AppSpacing.lg),
        AppCard(
          title: 'Recent Notifications',
          subtitle: '${summary.unreadNotificationsCount} unread',
          trailing: TextButton(
            onPressed: () => context.push(UserRoutePaths.parentNotifications),
            child: const Text('Open All'),
          ),
          child: summary.recentNotifications.isEmpty
              ? const AppEmptyState(
                  icon: Icons.notifications_none_outlined,
                  title: 'No Notifications',
                  message:
                      'Match updates and account alerts will appear here automatically.',
                )
              : Column(
                  children: [
                    for (final note in summary.recentNotifications) ...[
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: Icon(
                          note.isUnread
                              ? Icons.mark_email_unread_outlined
                              : Icons.notifications_outlined,
                          color: note.isUnread
                              ? Theme.of(context).colorScheme.primary
                              : themeExt.textSecondary,
                        ),
                        title:
                            Text(note.title, style: AppTypography.titleSmall),
                        subtitle: Text(
                          note.body,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.bodySmall.copyWith(
                            color: themeExt.textSecondary,
                          ),
                        ),
                        trailing: note.isUnread
                            ? const AppBadge(
                                label: 'New',
                              )
                            : null,
                        onTap: () =>
                            context.push(UserRoutePaths.parentNotifications),
                      ),
                      if (note != summary.recentNotifications.last)
                        const Divider(),
                    ],
                  ],
                ),
        ),
      ],
    );
  }
}

class _MetricTile extends StatelessWidget {
  const _MetricTile({
    required this.label,
    required this.value,
    required this.subtitle,
    required this.icon,
    required this.onTap,
  });

  final String label;
  final String value;
  final String subtitle;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final themeExt = context.appTheme;

    return AppCard(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                icon,
                size: AppDimensions.iconMd,
                color: Theme.of(context).colorScheme.primary,
              ),
              const Spacer(),
              Text(
                value,
                style: AppTypography.headlineSmall.copyWith(
                  color: themeExt.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            label,
            style:
                AppTypography.titleSmall.copyWith(color: themeExt.textPrimary),
          ),
          Text(
            subtitle,
            style: AppTypography.bodySmall.copyWith(
              color: themeExt.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}
