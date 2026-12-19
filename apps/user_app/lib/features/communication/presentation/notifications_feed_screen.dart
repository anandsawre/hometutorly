import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hometutorly_design_system/hometutorly_design_system.dart';
import 'package:hometutorly_routing/hometutorly_routing.dart';

import '../../../app/router/user_router.dart';
import '../../../shared/widgets/user_shell_scaffold.dart';
import '../application/communication_providers.dart';
import '../domain/communication_models.dart';

/// Shared notifications feed presentation used across both Parent and Teacher roles.
///
/// Respects `trg_notifications_guard`: client updates touch ONLY `read_at`.
class NotificationsFeedContent extends StatelessWidget {
  /// Creates a [NotificationsFeedContent].
  const NotificationsFeedContent({
    required this.items,
    required this.filter,
    required this.onFilterChanged,
    required this.onToggleRead,
    required this.onMarkAllRead,
    required this.onDelete,
    super.key,
    this.allowMarkUnread = true,
    this.isBusy = false,
    this.errorBannerMessage,
  });

  /// All user-owned notifications before filter projection.
  final List<PlatformNotificationItem> items;

  /// Active filter chip (`all`, `unread`, `read`).
  final NotificationFeedFilter filter;

  /// Filter selection callback.
  final ValueChanged<NotificationFeedFilter> onFilterChanged;

  /// Callback toggling read/unread state (`read_at`).
  final ValueChanged<PlatformNotificationItem> onToggleRead;

  /// Callback marking all unread notifications as read.
  final VoidCallback onMarkAllRead;

  /// Callback deleting an owned notification row.
  final ValueChanged<PlatformNotificationItem> onDelete;

  /// Whether toggling an already-read notification back to unread is wired.
  final bool allowMarkUnread;

  /// True while an action is running.
  final bool isBusy;

  /// Optional inline action error message.
  final String? errorBannerMessage;

  @override
  Widget build(BuildContext context) {
    final themeExt = context.appTheme;
    final unreadCount = items.where((i) => i.isUnread).length;
    final visibleItems = switch (filter) {
      NotificationFeedFilter.all => items,
      NotificationFeedFilter.unread =>
        items.where((i) => i.isUnread).toList(growable: false),
      NotificationFeedFilter.read =>
        items.where((i) => !i.isUnread).toList(growable: false),
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppCard(
          elevated: true,
          title: 'Notifications Feed',
          subtitle: unreadCount > 0
              ? '$unreadCount unread notification(s)'
              : 'All notifications read',
          trailing: AppBadge(
            label: '$unreadCount Unread',
            variant: unreadCount > 0
                ? AppBadgeVariant.warning
                : AppBadgeVariant.success,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                spacing: AppSpacing.xs,
                runSpacing: AppSpacing.xs,
                children: [
                  for (final option in NotificationFeedFilter.values)
                    ChoiceChip(
                      label: Text(option.label),
                      selected: filter == option,
                      onSelected: (_) => onFilterChanged(option),
                    ),
                ],
              ),
              if (unreadCount > 0) ...[
                const SizedBox(height: AppSpacing.md),
                SecondaryButton(
                  label: 'Mark All Read',
                  icon: Icons.done_all_outlined,
                  isLoading: isBusy,
                  onPressed: isBusy ? null : onMarkAllRead,
                ),
              ],
            ],
          ),
        ),
        if (errorBannerMessage != null) ...[
          const SizedBox(height: AppSpacing.md),
          AppStatusBanner(
            message: errorBannerMessage!,
            variant: AppBadgeVariant.error,
          ),
        ],
        const SizedBox(height: AppSpacing.lg),
        if (visibleItems.isEmpty)
          AppCard(
            child: AppEmptyState(
              icon: Icons.notifications_none_outlined,
              title: items.isEmpty ? 'All Caught Up' : 'No Matching Alerts',
              message: items.isEmpty
                  ? 'You do not have any platform or match notifications right now.'
                  : 'Try switching the filter chip to view other notifications.',
            ),
          )
        else ...[
          for (final item in visibleItems) ...[
            AppCard(
              title: item.title,
              subtitle: item.createdAt != null
                  ? '${item.type} · ${formatCommunicationTimestamp(item.createdAt!)}'
                  : item.type,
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
                          onPressed: isBusy ? null : () => onToggleRead(item),
                        )
                      else if (allowMarkUnread)
                        AppOutlinedButton(
                          label: 'Mark Unread',
                          icon: Icons.mark_chat_unread_outlined,
                          onPressed: isBusy ? null : () => onToggleRead(item),
                        ),
                      TextButton.icon(
                        icon: const Icon(Icons.delete_outline),
                        label: const Text('Dismiss'),
                        onPressed: isBusy ? null : () => onDelete(item),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
          ],
        ],
      ],
    );
  }
}

/// Teacher Notifications Feed (`/teacher/notifications`) powered by
/// [notificationsFeedProvider] with unread/read toggle, bulk mark-read, & delete.
class TeacherNotificationsScreen extends ConsumerStatefulWidget {
  /// Creates a [TeacherNotificationsScreen].
  const TeacherNotificationsScreen({super.key});

  @override
  ConsumerState<TeacherNotificationsScreen> createState() =>
      _TeacherNotificationsScreenState();
}

class _TeacherNotificationsScreenState
    extends ConsumerState<TeacherNotificationsScreen> {
  @override
  void initState() {
    super.initState();
    Future<void>.microtask(
      () => ref.read(notificationsFeedProvider.notifier).load(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(notificationsFeedProvider);
    final controller = ref.read(notificationsFeedProvider.notifier);

    return UserShellScaffold(
      title: 'Notifications',
      roleLabel: 'Teacher',
      activeRoutePath: UserRoutePaths.teacherHome,
      onRefresh: controller.refresh,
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
                    : context.go(UserRoutePaths.teacherHome),
              ),
              AppOutlinedButton(
                label: 'Refresh',
                icon: Icons.refresh_outlined,
                onPressed: controller.refresh,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          if (state.isLoading)
            const AppSkeletonList()
          else if (state.isConfigurationMissing)
            AppCard(
              title: 'Notifications Unavailable',
              subtitle: 'Connect Supabase to view Teacher notifications',
              child: Text(
                state.errorMessage ??
                    'Supabase must initialize before reading notifications.',
                style: AppTypography.bodySmall,
              ),
            )
          else if (state.errorMessage != null && state.items.isEmpty)
            AppErrorState(
              title: 'Unable to Load Notifications',
              message: state.errorMessage!,
              onRetry: controller.load,
            )
          else
            NotificationsFeedContent(
              items: state.items,
              filter: state.filter,
              isBusy: state.isBusy,
              errorBannerMessage: state.errorMessage,
              onFilterChanged: controller.setFilter,
              onToggleRead: (item) => controller.setReadState(
                notificationId: item.id,
                markRead: item.isUnread,
              ),
              onMarkAllRead: controller.markAllRead,
              onDelete: (item) => controller.deleteNotification(item.id),
            ),
        ],
      ),
    );
  }
}
