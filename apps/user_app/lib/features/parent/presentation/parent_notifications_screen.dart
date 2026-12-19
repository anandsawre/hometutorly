import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hometutorly_design_system/hometutorly_design_system.dart';
import 'package:hometutorly_routing/hometutorly_routing.dart';

import '../../../app/router/user_router.dart';
import '../../../shared/widgets/user_shell_scaffold.dart';
import '../application/parent_providers.dart';
import '../domain/parent_models.dart';

/// Parent notification feed backed by `public.notifications`, respecting
/// `trg_notifications_guard` (`read_at`-only client updates).
class ParentNotificationsScreen extends ConsumerWidget {
  /// Creates a [ParentNotificationsScreen].
  const ParentNotificationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notificationsAsync = ref.watch(parentNotificationsProvider);
    final actions = ref.read(parentActionsControllerProvider);
    final themeExt = context.appTheme;

    return UserShellScaffold(
      title: 'Notifications',
      roleLabel: 'Parent',
      activeRoutePath: UserRoutePaths.parentHome,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            alignment: WrapAlignment.spaceBetween,
            children: [
              AppOutlinedButton(
                label: 'Back to Dashboard',
                icon: Icons.arrow_back_outlined,
                onPressed: () => context.canPop()
                    ? context.pop()
                    : context.go(UserRoutePaths.parentHome),
              ),
              AppOutlinedButton(
                label: 'Refresh',
                icon: Icons.refresh_outlined,
                onPressed: () => ref.invalidate(parentNotificationsProvider),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          notificationsAsync.when(
            loading: () => const AppSkeletonList(),
            error: (error, _) => AppErrorState(
              title: 'Unable to Load Notifications',
              message: error is ParentApiException
                  ? error.message
                  : 'Notifications could not be retrieved right now.',
              onRetry: () => ref.invalidate(parentNotificationsProvider),
            ),
            data: (items) {
              if (items.isEmpty) {
                return const AppCard(
                  child: AppEmptyState(
                    icon: Icons.notifications_none_outlined,
                    title: 'All Caught Up',
                    message:
                        'You do not have any platform or match notifications right now.',
                  ),
                );
              }

              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final item in items) ...[
                    AppCard(
                      title: item.title,
                      subtitle: item.type,
                      trailing: item.isUnread
                          ? const AppBadge(label: 'Unread')
                          : const AppBadge(
                              label: 'Read',
                              variant: AppBadgeVariant.success,
                            ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            item.body,
                            style: AppTypography.bodyMedium.copyWith(
                              color: themeExt.textPrimary,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.md),
                          Wrap(
                            spacing: AppSpacing.sm,
                            runSpacing: AppSpacing.xs,
                            children: [
                              if (item.isUnread)
                                AppOutlinedButton(
                                  label: 'Mark Read',
                                  icon: Icons.done_outlined,
                                  onPressed: () =>
                                      actions.markNotificationRead(item.id),
                                ),
                              TextButton.icon(
                                icon: const Icon(Icons.delete_outline),
                                label: const Text('Dismiss'),
                                onPressed: () =>
                                    actions.deleteNotification(item.id),
                              ),
                            ],
                          ),
                        ],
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
