import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hometutorly_core/hometutorly_core.dart';
import 'package:hometutorly_design_system/hometutorly_design_system.dart';
import 'package:hometutorly_models/hometutorly_models.dart';
import 'package:hometutorly_routing/hometutorly_routing.dart';

import '../../../app/router/user_router.dart';
import '../../../shared/widgets/user_shell_scaffold.dart';
import '../application/communication_providers.dart';
import '../domain/communication_models.dart';

/// Shared Parent & Teacher conversations inbox (`/parent/messages`, `/teacher/messages`).
class ConversationsListScreen extends ConsumerWidget {
  /// Creates a [ConversationsListScreen].
  const ConversationsListScreen({
    required this.role,
    required this.activeRoutePath,
    super.key,
  });

  /// Active role context (`UserRole.parent` or `UserRole.teacher`).
  final UserRole role;

  /// Active shell route path for nav highlighting.
  final String activeRoutePath;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final convsAsync = ref.watch(conversationsProvider(role));
    final isParent = role == UserRole.parent;
    final themeExt = context.appTheme;

    return UserShellScaffold(
      title: 'Messages',
      roleLabel: isParent ? 'Parent' : 'Teacher',
      activeRoutePath: activeRoutePath,
      onRefresh: () async {
        ref.invalidate(conversationsProvider(role));
        await ref.read(conversationsProvider(role).future);
      },
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppHeroBanner(
            eyebrow: isParent ? 'Parent Inbox' : 'Tutor Inbox',
            title: isParent ? 'Parent Messages' : 'Teacher Messages',
            subtitle:
                'Private match conversations & platform alerts under strict RLS isolation',
            accentColor: isParent ? AppColors.primary : AppColors.secondary,
            leading: AppAvatar(
              label: isParent ? 'PM' : 'TM',
              icon: Icons.forum_outlined,
              size: 46,
              backgroundColor:
                  isParent ? themeExt.brandSurface : themeExt.infoSurface,
              foregroundColor:
                  isParent ? AppColors.primary : AppColors.secondary,
            ),
            trailing: AppBadge(
              label: isParent ? 'Parent Chat' : 'Tutor Chat',
              variant: AppBadgeVariant.info,
            ),
            footer: Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                AppOutlinedButton(
                  label: 'Notifications',
                  icon: Icons.notifications_outlined,
                  onPressed: () => context.push(
                    isParent
                        ? UserRoutePaths.parentNotifications
                        : UserRoutePaths.teacherNotifications,
                  ),
                ),
                AppOutlinedButton(
                  label: 'Support',
                  icon: Icons.support_agent_outlined,
                  onPressed: () => context.push(
                    isParent
                        ? UserRoutePaths.parentSupport
                        : UserRoutePaths.teacherSupport,
                  ),
                ),
                AppOutlinedButton(
                  label: 'Reviews',
                  icon: Icons.star_outline,
                  onPressed: () => context.push(
                    isParent
                        ? UserRoutePaths.parentReviews
                        : UserRoutePaths.teacherReviews,
                  ),
                ),
                AppOutlinedButton(
                  label: 'Refresh',
                  icon: Icons.refresh_outlined,
                  onPressed: () => ref.invalidate(conversationsProvider(role)),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          convsAsync.when(
            loading: () => const AppSkeletonList(),
            error: (error, _) {
              if (error is ConfigurationException) {
                return AppCard(
                  title: 'Messaging Service Unavailable',
                  subtitle: 'Connect Supabase to load active conversations',
                  child: Text(error.message, style: AppTypography.bodySmall),
                );
              }
              return AppErrorState(
                title: 'Unable to Load Conversations',
                message: error is CommunicationApiException
                    ? error.message
                    : 'Could not load your conversations right now.',
                onRetry: () => ref.invalidate(conversationsProvider(role)),
              );
            },
            data: (items) {
              if (items.isEmpty) {
                return AppCard(
                  child: AppEmptyState(
                    icon: Icons.forum_outlined,
                    title: 'No Conversations Yet',
                    message:
                        'Active match and support conversations appear here once provisioned by matching or support workflows.',
                    actionLabel:
                        isParent ? 'View Matched Teachers' : 'View Matches',
                    onAction: () => context.go(
                      isParent
                          ? UserRoutePaths.parentMatches
                          : UserRoutePaths.teacherMatches,
                    ),
                  ),
                );
              }

              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final conv in items) ...[
                    AppCard(
                      onTap: () => context.push(
                        isParent
                            ? UserRoutePaths.parentMessageDetailPath(conv.id)
                            : UserRoutePaths.teacherMessageDetailPath(conv.id),
                      ),
                      title: conv.participantLabel,
                      subtitle: conv.requirementLabel ??
                          (conv.matchStatus != null
                              ? 'Match: ${conv.matchStatus}'
                              : 'Direct Platform Thread'),
                      trailing: conv.hasUnread
                          ? const AppBadge(label: 'Unread')
                          : const AppBadge(
                              label: 'Read',
                              variant: AppBadgeVariant.success,
                            ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            conv.lastMessagePreview?.trim().isNotEmpty == true
                                ? conv.lastMessagePreview!.trim()
                                : 'No messages yet — tap to start chatting.',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.bodyMedium.copyWith(
                              color: themeExt.textPrimary,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            formatCommunicationTimestamp(
                              conv.lastMessageAt ?? conv.createdAt,
                            ),
                            style: AppTypography.bodySmall.copyWith(
                              color: themeExt.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (conv != items.last)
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
