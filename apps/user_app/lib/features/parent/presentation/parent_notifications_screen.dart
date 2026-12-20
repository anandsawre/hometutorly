import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hometutorly_design_system/hometutorly_design_system.dart';
import 'package:hometutorly_routing/hometutorly_routing.dart';

import '../../../app/router/user_router.dart';
import '../../authentication/presentation/widgets/home_tutorly_entry_components.dart';
import '../application/parent_providers.dart';
import '../domain/parent_models.dart';

/// Category filter tabs matching Ref 29 (`All`, `Matches`, `Classes`, `Payments`, `Updates`).
enum _NotificationCategory {
  all('All', Icons.notifications_none_rounded),
  matches('Matches', Icons.people_outline_rounded),
  classes('Classes', Icons.calendar_today_outlined),
  payments('Payments', Icons.credit_card_outlined),
  updates('Updates', Icons.campaign_outlined);

  const _NotificationCategory(this.label, this.icon);

  final String label;
  final IconData icon;
}

/// Ref 29 Parent Notifications screen backed by `public.notifications`,
/// preserving [parentNotificationsProvider] and `trg_notifications_guard`
/// (`read_at`-only client updates).
class ParentNotificationsScreen extends ConsumerStatefulWidget {
  /// Creates a [ParentNotificationsScreen].
  const ParentNotificationsScreen({super.key});

  @override
  ConsumerState<ParentNotificationsScreen> createState() =>
      _ParentNotificationsScreenState();
}

class _ParentNotificationsScreenState
    extends ConsumerState<ParentNotificationsScreen> {
  _NotificationCategory _selectedCategory = _NotificationCategory.all;
  bool _isBusy = false;

  Future<void> _markAllRead(
    List<UserNotificationItem> items,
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

  String? _resolveDestinationRoute(String type) {
    final lower = type.toLowerCase();
    if (lower.contains('match') ||
        lower.contains('tutor') ||
        lower.contains('teacher') ||
        lower.contains('unlock')) {
      return UserRoutePaths.parentMatches;
    }
    if (lower.contains('message') || lower.contains('chat')) {
      return UserRoutePaths.parentMessages;
    }
    if (lower.contains('requirement')) {
      return UserRoutePaths.parentRequirements;
    }
    if (lower.contains('review') || lower.contains('rating')) {
      return UserRoutePaths.parentReviews;
    }
    if (lower.contains('support') || lower.contains('ticket')) {
      return UserRoutePaths.parentSupport;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final notificationsAsync = ref.watch(parentNotificationsProvider);
    final actions = ref.read(parentActionsControllerProvider);
    final allItems = notificationsAsync.valueOrNull ?? const [];
    final unreadCount = allItems.where((n) => n.isUnread).length;

    return Scaffold(
      backgroundColor: Colors.white,
      body: Stack(
        children: [
          const Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: 78,
            child: IgnorePointer(
              child: EntryBottomCornerWave(),
            ),
          ),
          SafeArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Branded top header matching Ref 29 (flex Row prevents overlap at 360px).
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.xs,
                    AppSpacing.xxs,
                    AppSpacing.xs,
                    0,
                  ),
                  child: Row(
                    children: [
                      IconButton(
                        tooltip: 'Back',
                        padding: EdgeInsets.zero,
                        visualDensity: VisualDensity.compact,
                        constraints: const BoxConstraints(
                          minWidth: 36,
                          minHeight: 40,
                        ),
                        icon: const Icon(
                          Icons.arrow_back_rounded,
                          color: AppColors.primary,
                          size: 23,
                        ),
                        onPressed: () {
                          if (context.canPop()) {
                            context.pop();
                          } else {
                            context.go(UserRoutePaths.parentHome);
                          }
                        },
                      ),
                      const Expanded(
                        child: Center(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: HomeTutorlyLogoLockup.horizontal(
                              markSize: 44,
                              fontSize: 19,
                            ),
                          ),
                        ),
                      ),
                      Stack(
                        clipBehavior: Clip.none,
                        children: [
                          IconButton(
                            tooltip: 'Notifications',
                            padding: EdgeInsets.zero,
                            visualDensity: VisualDensity.compact,
                            constraints: const BoxConstraints(
                              minWidth: 34,
                              minHeight: 36,
                            ),
                            icon: const Icon(
                              Icons.notifications_none_rounded,
                              color: AppColors.primary,
                              size: 24,
                            ),
                            onPressed: () =>
                                ref.invalidate(parentNotificationsProvider),
                          ),
                          if (unreadCount > 0)
                            Positioned(
                              right: 6,
                              top: 6,
                              child: Container(
                                width: 8,
                                height: 8,
                                decoration: const BoxDecoration(
                                  color: AppColors.primary,
                                  shape: BoxShape.circle,
                                ),
                              ),
                            ),
                        ],
                      ),
                      PopupMenuButton<String>(
                        tooltip: 'More options',
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(
                          minWidth: 30,
                          minHeight: 36,
                        ),
                        icon: const Icon(
                          Icons.more_vert_rounded,
                          color: AppColors.primary,
                          size: 22,
                        ),
                        onSelected: (value) {
                          if (value == 'refresh') {
                            ref.invalidate(parentNotificationsProvider);
                          } else if (value == 'mark_all') {
                            _markAllRead(allItems, actions);
                          }
                        },
                        itemBuilder: (context) => [
                          const PopupMenuItem<String>(
                            value: 'refresh',
                            child: Text('Refresh'),
                          ),
                          if (unreadCount > 0)
                            const PopupMenuItem<String>(
                              value: 'mark_all',
                              child: Text('Mark All as Read'),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),

                // Page title + subtitle matching Ref 29.
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.md,
                    AppSpacing.xs,
                    AppSpacing.md,
                    AppSpacing.sm,
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.notifications_none_rounded,
                        color: AppColors.primary,
                        size: 32,
                      ),
                      const SizedBox(width: AppSpacing.xs + 2),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Notifications',
                              style: AppTypography.headlineSmall.copyWith(
                                color: AppColors.navy,
                                fontWeight: FontWeight.w800,
                                fontSize: 22,
                                height: 1.1,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'All your tuition updates, messages and important alerts.',
                              style: AppTypography.bodySmall.copyWith(
                                color: const Color(0xFF475569),
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                // 5 horizontally arranged category filter cards with real counts.
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.sm + 4,
                  ),
                  child: _CategoryFilterStrip(
                    items: allItems,
                    selected: _selectedCategory,
                    onSelect: (category) =>
                        setState(() => _selectedCategory = category),
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),

                // Main notification list.
                Expanded(
                  child: notificationsAsync.when(
                    loading: () => const SingleChildScrollView(
                      padding: EdgeInsets.all(AppSpacing.md),
                      child: AppSkeletonList(),
                    ),
                    error: (error, _) => Center(
                      child: Padding(
                        padding: const EdgeInsets.all(AppSpacing.lg),
                        child: AppErrorState(
                          title: 'Unable to Load Notifications',
                          message: error is ParentApiException
                              ? error.message
                              : 'Notifications could not be retrieved right now.',
                          onRetry: () =>
                              ref.invalidate(parentNotificationsProvider),
                        ),
                      ),
                    ),
                    data: (items) {
                      final filtered =
                          _selectedCategory == _NotificationCategory.all
                              ? items
                              : items
                                  .where(
                                    (item) =>
                                        _categorizeNotification(item.type) ==
                                        _selectedCategory,
                                  )
                                  .toList(growable: false);

                      if (filtered.isEmpty) {
                        return Center(
                          child: SingleChildScrollView(
                            padding: const EdgeInsets.all(AppSpacing.lg),
                            child: AppEmptyState(
                              icon: Icons.notifications_off_outlined,
                              title:
                                  _selectedCategory == _NotificationCategory.all
                                      ? 'No Notifications Yet'
                                      : 'No ${_selectedCategory.label} Alerts',
                              message:
                                  'You are all caught up. Real updates from your tuition activity will appear here.',
                            ),
                          ),
                        );
                      }

                      return RefreshIndicator(
                        color: AppColors.primary,
                        onRefresh: () async {
                          ref.invalidate(parentNotificationsProvider);
                          await ref.read(parentNotificationsProvider.future);
                        },
                        child: ListView.separated(
                          padding: const EdgeInsets.fromLTRB(
                            AppSpacing.sm + 4,
                            AppSpacing.xxs,
                            AppSpacing.sm + 4,
                            AppSpacing.md,
                          ),
                          itemCount: filtered.length,
                          separatorBuilder: (_, __) =>
                              const SizedBox(height: AppSpacing.sm),
                          itemBuilder: (context, index) {
                            final item = filtered[index];
                            final destRoute =
                                _resolveDestinationRoute(item.type);
                            return _PastelNotificationCard(
                              item: item,
                              isBusy: _isBusy,
                              hasDestination: destRoute != null,
                              onTapCard: destRoute != null
                                  ? () => context.push(destRoute)
                                  : null,
                              onMarkRead: item.isUnread
                                  ? () => actions.markNotificationRead(item.id)
                                  : null,
                              onDismiss: () =>
                                  actions.deleteNotification(item.id),
                            );
                          },
                        ),
                      );
                    },
                  ),
                ),

                // Bottom large Raspberry Pink Notification Settings CTA matching Ref 29.
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.md,
                    AppSpacing.xs,
                    AppSpacing.md,
                    AppSpacing.sm + 4,
                  ),
                  child: SizedBox(
                    height: 50,
                    child: ElevatedButton.icon(
                      onPressed: () => context
                          .push(UserRoutePaths.parentNotificationSettings),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        elevation: 2,
                        shadowColor: AppColors.primary.withValues(alpha: 0.35),
                        shape: const StadiumBorder(),
                      ),
                      icon: const Icon(
                        Icons.notifications_active_outlined,
                        size: 21,
                      ),
                      label: Text(
                        'Notification Settings',
                        style: AppTypography.labelLarge.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                          fontSize: 15,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CategoryFilterStrip extends StatelessWidget {
  const _CategoryFilterStrip({
    required this.items,
    required this.selected,
    required this.onSelect,
  });

  final List<UserNotificationItem> items;
  final _NotificationCategory selected;
  final ValueChanged<_NotificationCategory> onSelect;

  int _countFor(_NotificationCategory cat) {
    if (cat == _NotificationCategory.all) return items.length;
    return items
        .where((item) => _categorizeNotification(item.type) == cat)
        .length;
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (var i = 0; i < _NotificationCategory.values.length; i++) ...[
          if (i > 0) const SizedBox(width: 6),
          Expanded(
            child: _CategoryFilterCard(
              category: _NotificationCategory.values[i],
              count: _countFor(_NotificationCategory.values[i]),
              isSelected: _NotificationCategory.values[i] == selected,
              onTap: () => onSelect(_NotificationCategory.values[i]),
            ),
          ),
        ],
      ],
    );
  }
}

class _CategoryFilterCard extends StatelessWidget {
  const _CategoryFilterCard({
    required this.category,
    required this.count,
    required this.isSelected,
    required this.onTap,
  });

  final _NotificationCategory category;
  final int count;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: isSelected ? AppColors.primary : Colors.white,
      borderRadius: BorderRadius.circular(14),
      elevation: isSelected ? 2 : 0,
      shadowColor: AppColors.primary.withValues(alpha: 0.25),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 9),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: isSelected ? AppColors.primary : const Color(0xFFF3E4EA),
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                category.icon,
                color: isSelected ? Colors.white : AppColors.primary,
                size: 20,
              ),
              const SizedBox(height: 3),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  '${category.label} ($count)',
                  maxLines: 1,
                  style: AppTypography.labelSmall.copyWith(
                    color: isSelected ? Colors.white : AppColors.navy,
                    fontWeight: FontWeight.w700,
                    fontSize: 10.5,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PastelNotificationCard extends StatelessWidget {
  const _PastelNotificationCard({
    required this.item,
    required this.isBusy,
    required this.hasDestination,
    required this.onDismiss,
    this.onTapCard,
    this.onMarkRead,
  });

  final UserNotificationItem item;
  final bool isBusy;
  final bool hasDestination;
  final VoidCallback? onTapCard;
  final VoidCallback? onMarkRead;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final style = _styleForType(item.type);

    return Material(
      color: style.cardBg,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTapCard,
        child: Container(
          padding: const EdgeInsets.fromLTRB(10, 12, 10, 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: style.borderColor),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Left unread/read dot matching Ref 29.
              Padding(
                padding: const EdgeInsets.only(top: 18, right: 8),
                child: Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: item.isUnread
                        ? const Color(0xFF22C55E)
                        : const Color(0xFFCBD5E1),
                    shape: BoxShape.circle,
                  ),
                ),
              ),
              // Rounded pastel icon container.
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: style.iconBg,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(style.icon, color: style.iconColor, size: 22),
              ),
              const SizedBox(width: 10),
              // Title, description, relative timestamp & honest actions.
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            item.title,
                            style: AppTypography.labelLarge.copyWith(
                              color: AppColors.navy,
                              fontWeight: FontWeight.w800,
                              fontSize: 13.5,
                              height: 1.2,
                            ),
                          ),
                        ),
                        if (item.createdAt != null) ...[
                          const SizedBox(width: 6),
                          Text(
                            _formatRelativeTime(item.createdAt!),
                            style: AppTypography.labelSmall.copyWith(
                              color: const Color(0xFF64748B),
                              fontSize: 10.5,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      item.body,
                      style: AppTypography.bodySmall.copyWith(
                        color: const Color(0xFF334155),
                        fontSize: 12,
                        height: 1.32,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: AppSpacing.xs,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        if (onMarkRead != null)
                          OutlinedButton(
                            onPressed: isBusy ? null : onMarkRead,
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppColors.primary,
                              backgroundColor: Colors.white,
                              side: const BorderSide(color: Color(0xFFF3CEDD)),
                              shape: const StadiumBorder(),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 3,
                              ),
                              minimumSize: const Size(0, 26),
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                            child: const Text(
                              'Mark Read',
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        TextButton(
                          onPressed: isBusy ? null : onDismiss,
                          style: TextButton.styleFrom(
                            foregroundColor: const Color(0xFF64748B),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            minimumSize: const Size(0, 26),
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                          child: const Text(
                            'Dismiss',
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              if (hasDestination)
                const Padding(
                  padding: EdgeInsets.only(top: 12, left: 4),
                  child: Icon(
                    Icons.chevron_right_rounded,
                    color: AppColors.primary,
                    size: 20,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NotificationVisualStyle {
  const _NotificationVisualStyle({
    required this.cardBg,
    required this.borderColor,
    required this.iconBg,
    required this.iconColor,
    required this.icon,
  });

  final Color cardBg;
  final Color borderColor;
  final Color iconBg;
  final Color iconColor;
  final IconData icon;
}

_NotificationCategory _categorizeNotification(String type) {
  final lower = type.toLowerCase();
  if (lower.contains('match') ||
      lower.contains('tutor') ||
      lower.contains('teacher') ||
      lower.contains('unlock')) {
    return _NotificationCategory.matches;
  }
  if (lower.contains('class') ||
      lower.contains('schedule') ||
      lower.contains('session') ||
      lower.contains('demo') ||
      lower.contains('attendance')) {
    return _NotificationCategory.classes;
  }
  if (lower.contains('payment') ||
      lower.contains('refund') ||
      lower.contains('fee') ||
      lower.contains('invoice') ||
      lower.contains('razorpay')) {
    return _NotificationCategory.payments;
  }
  return _NotificationCategory.updates;
}

_NotificationVisualStyle _styleForType(String type) {
  final lower = type.toLowerCase();
  if (lower.contains('match') ||
      lower.contains('approved') ||
      lower.contains('progress') ||
      lower.contains('tutor')) {
    return const _NotificationVisualStyle(
      cardBg: Color(0xFFF0FDF4),
      borderColor: Color(0xFFDCFCE7),
      iconBg: Color(0xFFDCFCE7),
      iconColor: Color(0xFF16A34A),
      icon: Icons.people_outline_rounded,
    );
  }
  if (lower.contains('payment') ||
      lower.contains('fee') ||
      lower.contains('refund') ||
      lower.contains('invoice')) {
    return const _NotificationVisualStyle(
      cardBg: Color(0xFFFFFBEB),
      borderColor: Color(0xFFFEF3C7),
      iconBg: Color(0xFFFEF3C7),
      iconColor: Color(0xFFD97706),
      icon: Icons.credit_card_outlined,
    );
  }
  if (lower.contains('message') || lower.contains('chat')) {
    return const _NotificationVisualStyle(
      cardBg: Color(0xFFF5F3FF),
      borderColor: Color(0xFFEDE9FE),
      iconBg: Color(0xFFEDE9FE),
      iconColor: Color(0xFF7C3AED),
      icon: Icons.chat_bubble_outline_rounded,
    );
  }
  if (lower.contains('class') ||
      lower.contains('schedule') ||
      lower.contains('reschedul')) {
    return const _NotificationVisualStyle(
      cardBg: Color(0xFFEFF6FF),
      borderColor: Color(0xFFDBEAFE),
      iconBg: Color(0xFFDBEAFE),
      iconColor: Color(0xFF1E64D8),
      icon: Icons.calendar_today_outlined,
    );
  }
  return const _NotificationVisualStyle(
    cardBg: Color(0xFFFFF1F6),
    borderColor: Color(0xFFFFE0EB),
    iconBg: Color(0xFFFFE0EB),
    iconColor: AppColors.primary,
    icon: Icons.notifications_none_rounded,
  );
}

String _formatRelativeTime(DateTime timestamp) {
  final now = DateTime.now().toUtc();
  final diff = now.difference(timestamp.toUtc());
  if (diff.isNegative || diff.inMinutes < 1) return 'Just now';
  if (diff.inMinutes < 60) return '${diff.inMinutes} min ago';
  if (diff.inHours < 24) {
    final h = diff.inHours;
    return h == 1 ? '1 hour ago' : '$h hours ago';
  }
  if (diff.inDays < 7) {
    final d = diff.inDays;
    return d == 1 ? '1 day ago' : '$d days ago';
  }
  const months = <String>[
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  final local = timestamp.toLocal();
  return '${local.day} ${months[local.month - 1]} ${local.year}';
}
