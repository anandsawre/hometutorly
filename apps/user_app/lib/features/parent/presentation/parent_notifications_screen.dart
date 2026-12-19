import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hometutorly_design_system/hometutorly_design_system.dart';
import 'package:hometutorly_routing/hometutorly_routing.dart';

import '../../../app/router/user_router.dart';
import '../../../shared/widgets/user_shell_scaffold.dart';
import '../../communication/domain/communication_models.dart';
import '../../communication/presentation/notifications_feed_screen.dart';
import '../application/parent_providers.dart';
import '../domain/parent_models.dart';

/// Parent notification feed backed by `public.notifications`, respecting
/// `trg_notifications_guard` (`read_at`-only client updates) and preserving
/// Milestone 3B [parentNotificationsProvider] integration.
class ParentNotificationsScreen extends ConsumerStatefulWidget {
  /// Creates a [ParentNotificationsScreen].
  const ParentNotificationsScreen({super.key});

  @override
  ConsumerState<ParentNotificationsScreen> createState() =>
      _ParentNotificationsScreenState();
}

class _ParentNotificationsScreenState
    extends ConsumerState<ParentNotificationsScreen> {
  NotificationFeedFilter _filter = NotificationFeedFilter.all;
  bool _isBusy = false;

  Future<void> _markAllRead(
    List<PlatformNotificationItem> items,
    ParentActionsController actions,
  ) async {
    final unread = items.where((item) => item.isUnread).toList();
    if (unread.isEmpty) return;
    setState(() => _isBusy = true);
    try {
      for (final item in unread) {
        await actions.markNotificationRead(item.id);
      }
    } finally {
      if (mounted) {
        setState(() => _isBusy = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final notificationsAsync = ref.watch(parentNotificationsProvider);
    final actions = ref.read(parentActionsControllerProvider);

    return UserShellScaffold(
      title: 'Notifications',
      roleLabel: 'Parent',
      activeRoutePath: UserRoutePaths.parentHome,
      onRefresh: () async {
        ref.invalidate(parentNotificationsProvider);
        await ref.read(parentNotificationsProvider.future);
      },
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
              final mapped = items
                  .map(
                    (n) => PlatformNotificationItem(
                      id: n.id,
                      type: n.type,
                      title: n.title,
                      body: n.body,
                      readAt: n.readAt,
                      createdAt: n.createdAt,
                    ),
                  )
                  .toList(growable: false);

              return NotificationsFeedContent(
                items: mapped,
                filter: _filter,
                allowMarkUnread: false,
                isBusy: _isBusy,
                onFilterChanged: (next) => setState(() => _filter = next),
                onToggleRead: (item) {
                  if (item.isUnread) {
                    actions.markNotificationRead(item.id);
                  }
                },
                onMarkAllRead: () => _markAllRead(mapped, actions),
                onDelete: (item) => actions.deleteNotification(item.id),
              );
            },
          ),
        ],
      ),
    );
  }
}
