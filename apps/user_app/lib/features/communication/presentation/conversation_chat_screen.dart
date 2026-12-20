import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hometutorly_design_system/hometutorly_design_system.dart';
import 'package:hometutorly_models/hometutorly_models.dart';
import 'package:hometutorly_routing/hometutorly_routing.dart';

import '../../../app/router/user_router.dart';
import '../../../shared/widgets/user_shell_scaffold.dart';
import '../application/communication_providers.dart';
import '../domain/communication_models.dart';

/// Chat thread view backed by `public.conversations`,
/// `public.conversation_participants` (`last_read_at`), and immutable `public.messages`.
class ConversationChatScreen extends ConsumerStatefulWidget {
  /// Creates a [ConversationChatScreen].
  const ConversationChatScreen({
    required this.conversationId,
    required this.role,
    super.key,
  });

  /// Conversation UUID (`public.conversations.id`).
  final String conversationId;

  /// Active viewer role.
  final UserRole role;

  @override
  ConsumerState<ConversationChatScreen> createState() =>
      _ConversationChatScreenState();
}

class _ConversationChatScreenState
    extends ConsumerState<ConversationChatScreen> {
  final TextEditingController _composerController = TextEditingController();

  ConversationRouteKey get _routeKey =>
      (conversationId: widget.conversationId, role: widget.role);

  @override
  void initState() {
    super.initState();
    Future<void>.microtask(
      () => ref
          .read(conversationChatControllerProvider(_routeKey).notifier)
          .load(),
    );
  }

  @override
  void dispose() {
    _composerController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final text = _composerController.text.trim();
    if (text.isEmpty) {
      await ref
          .read(conversationChatControllerProvider(_routeKey).notifier)
          .sendMessage('');
      return;
    }
    _composerController.clear();
    await ref
        .read(conversationChatControllerProvider(_routeKey).notifier)
        .sendMessage(text);
  }

  @override
  Widget build(BuildContext context) {
    final chatState = ref.watch(conversationChatControllerProvider(_routeKey));
    final controller =
        ref.read(conversationChatControllerProvider(_routeKey).notifier);
    final isParent = widget.role == UserRole.parent;
    final listRoute = isParent
        ? UserRoutePaths.parentMessages
        : UserRoutePaths.teacherMessages;

    return UserShellScaffold(
      title: chatState.summary?.participantLabel ?? 'Conversation',
      roleLabel: isParent ? 'Parent' : 'Teacher',
      activeRoutePath: isParent ? UserRoutePaths.parentMessages : null,
      onRefresh: controller.load,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            alignment: WrapAlignment.spaceBetween,
            children: [
              AppOutlinedButton(
                label: 'All Messages',
                icon: Icons.arrow_back_outlined,
                onPressed: () {
                  if (context.canPop()) {
                    context.pop();
                  } else {
                    context.go(listRoute);
                  }
                },
              ),
              AppOutlinedButton(
                label: 'Refresh',
                icon: Icons.refresh_outlined,
                onPressed: controller.load,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          _buildBody(context, chatState, controller, listRoute),
        ],
      ),
    );
  }

  Widget _buildBody(
    BuildContext context,
    ConversationChatState state,
    ConversationChatController controller,
    String listRoute,
  ) {
    if (state.isLoading && state.summary == null) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: AppSpacing.xxl),
        child: AppLoader(message: 'Loading chat history...'),
      );
    }

    if (state.isConfigurationMissing) {
      return AppCard(
        title: 'Messaging Unavailable',
        subtitle: 'Connect Supabase to load conversation history',
        child: Text(
          state.errorMessage ?? 'Supabase must initialize before opening chat.',
          style: AppTypography.bodySmall,
        ),
      );
    }

    if (state.errorMessage != null && state.summary == null) {
      return AppErrorState(
        title: 'Conversation Unavailable',
        message: state.errorMessage!,
        retryLabel: 'Back to Messages',
        onRetry: () => context.go(listRoute),
      );
    }

    final summary = state.summary;
    final messages = state.timeline;
    final themeExt = context.appTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (summary != null) ...[
          AppHeroBanner(
            eyebrow: 'Private Conversation',
            title: summary.participantLabel,
            subtitle: summary.requirementLabel ??
                (summary.matchStatus != null
                    ? 'Match Status: ${summary.matchStatus}'
                    : 'Platform Conversation'),
            leading: AppAvatar(
              label: summary.participantLabel,
              size: 46,
              verified: summary.matchStatus == 'contact_unlocked' ||
                  summary.matchStatus == 'active',
            ),
            trailing: const AppBadge(
              label: 'Participant Only',
              variant: AppBadgeVariant.info,
            ),
            footer: Text(
              'Messages are append-only under platform RLS. Personal phone and residential details remain withheld outside authorized unlock flows.',
              style: AppTypography.bodySmall.copyWith(
                color: themeExt.textSecondary,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
        ],
        AppCard(
          title: 'Chat History',
          subtitle: messages.isEmpty
              ? 'No messages sent in this conversation yet'
              : '${messages.length} message(s)',
          child: messages.isEmpty
              ? const AppEmptyState(
                  icon: Icons.chat_bubble_outline,
                  title: 'Start the Conversation',
                  message:
                      'Send your first message below to coordinate scheduling or tutoring details.',
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final msg in messages) ...[
                      _ChatMessageBubble(
                        message: msg,
                        isMine: msg.senderId == state.currentUserId,
                        deliveryState: msg.resolveDisplayState(
                          currentUserId: state.currentUserId,
                          otherParticipantLastReadAt:
                              summary?.otherParticipantLastReadAt,
                        ),
                        onRetry: () => controller.retryFailedMessage(msg.id),
                        onDismiss: () =>
                            controller.dismissFailedMessage(msg.id),
                      ),
                      if (msg != messages.last)
                        const SizedBox(height: AppSpacing.sm),
                    ],
                  ],
                ),
        ),
        const SizedBox(height: AppSpacing.lg),
        AppCard(
          title: 'Send Message',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (state.sendErrorMessage != null) ...[
                AppStatusBanner(
                  message: state.sendErrorMessage!,
                  variant: AppBadgeVariant.error,
                ),
                const SizedBox(height: AppSpacing.sm),
              ],
              AppTextField(
                controller: _composerController,
                label: 'Message',
                hintText: 'Write a clear message...',
                maxLines: 3,
              ),
              const SizedBox(height: AppSpacing.md),
              PrimaryButton(
                label: state.isSending ? 'Sending...' : 'Send Message',
                icon: Icons.send_outlined,
                isExpanded: true,
                isLoading: state.isSending,
                onPressed: _submit,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ChatMessageBubble extends StatelessWidget {
  const _ChatMessageBubble({
    required this.message,
    required this.isMine,
    required this.deliveryState,
    required this.onRetry,
    required this.onDismiss,
  });

  final ChatMessage message;
  final bool isMine;
  final MessageDeliveryState deliveryState;
  final VoidCallback onRetry;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final themeExt = context.appTheme;
    final backgroundColor =
        isMine ? themeExt.brandSurface : themeExt.infoSurface;

    return Align(
      alignment: isMine ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: Container(
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            color: backgroundColor,
            borderRadius: BorderRadius.only(
              topLeft: const Radius.circular(AppRadius.lg),
              topRight: const Radius.circular(AppRadius.lg),
              bottomLeft: Radius.circular(isMine ? AppRadius.lg : AppRadius.xs),
              bottomRight:
                  Radius.circular(isMine ? AppRadius.xs : AppRadius.lg),
            ),
            border: Border.all(
              color: deliveryState == MessageDeliveryState.failed
                  ? themeExt.error
                  : themeExt.border,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.xxs,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    isMine ? 'You' : 'Participant',
                    style: AppTypography.labelSmall.copyWith(
                      color: themeExt.textSecondary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    formatCommunicationTimestamp(message.createdAt),
                    style: AppTypography.labelSmall.copyWith(
                      color: themeExt.textTertiary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                message.body,
                style: AppTypography.bodyMedium.copyWith(
                  color: themeExt.textPrimary,
                ),
              ),
              if (isMine) ...[
                const SizedBox(height: AppSpacing.xs),
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.xs,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    AppBadge(
                      label: _stateLabel(deliveryState),
                      variant: _stateVariant(deliveryState),
                    ),
                    if (deliveryState == MessageDeliveryState.failed) ...[
                      TextButton(
                        onPressed: onRetry,
                        child: const Text('Retry'),
                      ),
                      TextButton(
                        onPressed: onDismiss,
                        child: const Text('Dismiss'),
                      ),
                    ],
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  static String _stateLabel(MessageDeliveryState state) {
    return switch (state) {
      MessageDeliveryState.sending => 'Sending...',
      MessageDeliveryState.sent => 'Sent',
      MessageDeliveryState.read => 'Read',
      MessageDeliveryState.failed => 'Failed',
    };
  }

  static AppBadgeVariant _stateVariant(MessageDeliveryState state) {
    return switch (state) {
      MessageDeliveryState.sending => AppBadgeVariant.warning,
      MessageDeliveryState.sent => AppBadgeVariant.info,
      MessageDeliveryState.read => AppBadgeVariant.success,
      MessageDeliveryState.failed => AppBadgeVariant.error,
    };
  }
}
