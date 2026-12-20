import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hometutorly_design_system/hometutorly_design_system.dart';
import 'package:hometutorly_models/hometutorly_models.dart';
import 'package:hometutorly_routing/hometutorly_routing.dart';

import '../../../app/router/user_router.dart';
import '../../authentication/presentation/widgets/home_tutorly_entry_components.dart';
import '../application/communication_providers.dart';
import '../domain/communication_models.dart';

/// Ref 22 chat thread view backed by `public.conversations`,
/// `public.conversation_participants` (`last_read_at`), and immutable `public.messages`.
///
/// Zero fabricated tutor ratings, online presence dots, stock photos, or fake fees.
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
  final ScrollController _scrollController = ScrollController();
  int _lastMessageCount = 0;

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
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToLatest({bool animated = true}) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scrollController.hasClients) return;
      final target = _scrollController.position.maxScrollExtent;
      if (animated) {
        _scrollController.animateTo(
          target,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
        );
      } else {
        _scrollController.jumpTo(target);
      }
    });
  }

  void _showUnavailableNotice(String featureName) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            '$featureName is not available yet. You can coordinate via text messages.',
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  void _navigateBack(String listRoute) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(listRoute);
    }
  }

  void _openMatchDetail(ConversationSummary summary) {
    final matchId = summary.matchId;
    if (matchId == null || matchId.isEmpty) return;
    final route = widget.role == UserRole.parent
        ? UserRoutePaths.parentMatchDetailPath(matchId)
        : UserRoutePaths.teacherMatches;
    context.push(route);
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
    _scrollToLatest();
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

    final currentCount = chatState.timeline.length;
    if (currentCount > _lastMessageCount) {
      _scrollToLatest(animated: _lastMessageCount > 0);
      _lastMessageCount = currentCount;
    }

    return Scaffold(
      backgroundColor: Colors.white,
      resizeToAvoidBottomInset: true,
      body: Stack(
        children: [
          const Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: 76,
            child: IgnorePointer(
              child: EntryBottomCornerWave(),
            ),
          ),
          SafeArea(
            child: Column(
              children: [
                // Branded top header matching Ref 22 (zero overlap at 360px).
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
                        onPressed: () => _navigateBack(listRoute),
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
                      IconButton(
                        tooltip: 'Voice call',
                        padding: EdgeInsets.zero,
                        visualDensity: VisualDensity.compact,
                        constraints: const BoxConstraints(
                          minWidth: 32,
                          minHeight: 36,
                        ),
                        icon: const Icon(
                          Icons.call_outlined,
                          color: AppColors.primary,
                          size: 21,
                        ),
                        onPressed: () =>
                            _showUnavailableNotice('Voice calling'),
                      ),
                      IconButton(
                        tooltip: 'Video call',
                        padding: EdgeInsets.zero,
                        visualDensity: VisualDensity.compact,
                        constraints: const BoxConstraints(
                          minWidth: 32,
                          minHeight: 36,
                        ),
                        icon: const Icon(
                          Icons.videocam_outlined,
                          color: AppColors.primary,
                          size: 22,
                        ),
                        onPressed: () =>
                            _showUnavailableNotice('Video calling'),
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
                          size: 21,
                        ),
                        onSelected: (value) {
                          if (value == 'refresh') {
                            controller.load();
                          } else if (value == 'all_messages') {
                            context.go(listRoute);
                          }
                        },
                        itemBuilder: (context) => const [
                          PopupMenuItem<String>(
                            value: 'refresh',
                            child: Text('Refresh'),
                          ),
                          PopupMenuItem<String>(
                            value: 'all_messages',
                            child: Text('All Messages'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                // Main content body.
                Expanded(
                  child: _buildBody(
                    context,
                    chatState,
                    controller,
                    listRoute,
                    isParent,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBody(
    BuildContext context,
    ConversationChatState state,
    ConversationChatController controller,
    String listRoute,
    bool isParent,
  ) {
    if (state.isLoading && state.summary == null) {
      return const Center(
        child: AppLoader(message: 'Loading chat history...'),
      );
    }

    if (state.isConfigurationMissing) {
      return Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Center(
          child: AppCard(
            title: 'Messaging Unavailable',
            subtitle: 'Connect Supabase to load conversation history',
            child: Text(
              state.errorMessage ??
                  'Supabase must initialize before opening chat.',
              style: AppTypography.bodySmall,
            ),
          ),
        ),
      );
    }

    if (state.errorMessage != null && state.summary == null) {
      return Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Center(
          child: AppErrorState(
            title: 'Conversation Unavailable',
            message: state.errorMessage!,
            retryLabel: 'Back to Messages',
            onRetry: () => context.go(listRoute),
          ),
        ),
      );
    }

    final summary = state.summary;
    final messages = state.timeline;

    return Column(
      children: [
        if (summary != null) ...[
          _ParticipantProfileHeader(
            summary: summary,
            isParentViewer: isParent,
            onViewProfile: summary.matchId != null
                ? () => _openMatchDetail(summary)
                : null,
          ),
          if (summary.requirementLabel != null || summary.matchStatus != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.md,
                AppSpacing.xs,
                AppSpacing.md,
                AppSpacing.xs,
              ),
              child: _TuitionContextCard(
                summary: summary,
                onTap: summary.matchId != null
                    ? () => _openMatchDetail(summary)
                    : null,
              ),
            ),
        ],
        const Divider(height: 1, color: Color(0xFFF3E4EA)),

        // Scrollable chat timeline with date separators.
        Expanded(
          child: messages.isEmpty
              ? const Center(
                  child: SingleChildScrollView(
                    padding: EdgeInsets.all(AppSpacing.lg),
                    child: AppEmptyState(
                      icon: Icons.chat_bubble_outline_rounded,
                      title: 'Start the Conversation',
                      message:
                          'Send your first message below to coordinate scheduling or tutoring details.',
                    ),
                  ),
                )
              : ListView.builder(
                  controller: _scrollController,
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.md,
                    AppSpacing.sm,
                    AppSpacing.md,
                    AppSpacing.md,
                  ),
                  itemCount: messages.length,
                  itemBuilder: (context, index) {
                    final msg = messages[index];
                    final isMine = msg.senderId == state.currentUserId;
                    final deliveryState = msg.resolveDisplayState(
                      currentUserId: state.currentUserId,
                      otherParticipantLastReadAt:
                          summary?.otherParticipantLastReadAt,
                    );
                    final showDateSeparator = index == 0 ||
                        !_isSameLocalDay(
                          messages[index - 1].createdAt,
                          msg.createdAt,
                        );

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (showDateSeparator)
                          _DateSeparatorPill(dateTime: msg.createdAt),
                        _Ref22MessageBubble(
                          message: msg,
                          isMine: isMine,
                          deliveryState: deliveryState,
                          participantLabel:
                              summary?.participantLabel ?? 'Participant',
                          onRetry: () => controller.retryFailedMessage(msg.id),
                          onDismiss: () =>
                              controller.dismissFailedMessage(msg.id),
                        ),
                      ],
                    );
                  },
                ),
        ),

        // Quick action pills row matching Ref 22 (honest unavailable feedback).
        _QuickActionPillsRow(
          onTapAction: _showUnavailableNotice,
        ),

        // Error feedback banner when send fails or empty message submitted.
        if (state.sendErrorMessage != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.md,
              AppSpacing.xxs,
              AppSpacing.md,
              AppSpacing.xxs,
            ),
            child: AppStatusBanner(
              message: state.sendErrorMessage!,
              variant: AppBadgeVariant.error,
            ),
          ),

        // Bottom composer matching Ref 22.
        _Ref22MessageComposer(
          controller: _composerController,
          isSending: state.isSending,
          onSend: _submit,
          onAttach: () => _showUnavailableNotice('File attachments'),
          onEmoji: () => _showUnavailableNotice('Emoji picker'),
        ),
      ],
    );
  }
}

class _ParticipantProfileHeader extends StatelessWidget {
  const _ParticipantProfileHeader({
    required this.summary,
    required this.isParentViewer,
    this.onViewProfile,
  });

  final ConversationSummary summary;
  final bool isParentViewer;
  final VoidCallback? onViewProfile;

  @override
  Widget build(BuildContext context) {
    final isVerified = summary.matchStatus == 'contact_unlocked' ||
        summary.matchStatus == 'active';
    final badgeText = summary.matchId != null
        ? (isParentViewer ? 'Matched Tutor' : 'Matched Parent')
        : 'Platform Thread';
    final subtitleText = summary.matchStatus != null
        ? 'Match: ${_humanizeMatchStatus(summary.matchStatus!)}'
        : 'Participant-only private conversation';

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.xs,
        AppSpacing.md,
        AppSpacing.xs,
      ),
      child: Row(
        children: [
          _InitialsAvatar(label: summary.participantLabel, size: 46),
          const SizedBox(width: AppSpacing.sm + 2),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        summary.participantLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.titleSmall.copyWith(
                          color: AppColors.navy,
                          fontWeight: FontWeight.w800,
                          fontSize: 16,
                        ),
                      ),
                    ),
                    if (isVerified) ...[
                      const SizedBox(width: 4),
                      const Icon(
                        Icons.verified_rounded,
                        color: AppColors.secondary,
                        size: 18,
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 3),
                Wrap(
                  spacing: AppSpacing.xs + 2,
                  runSpacing: 2,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFEEF4),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        badgeText,
                        style: AppTypography.labelSmall.copyWith(
                          color: AppColors.primary,
                          fontWeight: FontWeight.w700,
                          fontSize: 10.5,
                        ),
                      ),
                    ),
                    Text(
                      subtitleText,
                      style: AppTypography.labelSmall.copyWith(
                        color: const Color(0xFF475569),
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (onViewProfile != null) ...[
            const SizedBox(width: AppSpacing.xs),
            OutlinedButton.icon(
              onPressed: onViewProfile,
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.navy,
                side: const BorderSide(color: Color(0xFFF3CEDD)),
                shape: const StadiumBorder(),
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                minimumSize: const Size(0, 34),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              icon: const Icon(
                Icons.person_outline_rounded,
                color: AppColors.primary,
                size: 15,
              ),
              label: Text(
                'View Profile',
                style: AppTypography.labelSmall.copyWith(
                  color: AppColors.navy,
                  fontWeight: FontWeight.w700,
                  fontSize: 11.5,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _TuitionContextCard extends StatelessWidget {
  const _TuitionContextCard({
    required this.summary,
    this.onTap,
  });

  final ConversationSummary summary;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final subtitle = summary.requirementLabel ??
        'Messages are append-only · Contact details protected';
    final statusLabel = summary.matchStatus != null
        ? _humanizeMatchStatus(summary.matchStatus!)
        : 'Active';

    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.sm + 4,
            vertical: AppSpacing.sm + 2,
          ),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFF3E4EA)),
            boxShadow: [
              BoxShadow(
                color: AppColors.navy.withValues(alpha: 0.04),
                blurRadius: 12,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Row(
            children: [
              const Icon(
                Icons.school_outlined,
                color: AppColors.primary,
                size: 22,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            'Tuition Request',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.labelLarge.copyWith(
                              color: AppColors.navy,
                              fontWeight: FontWeight.w800,
                              fontSize: 13,
                            ),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFDCFCE7),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.check_circle_rounded,
                                color: Color(0xFF15803D),
                                size: 11,
                              ),
                              const SizedBox(width: 3),
                              Text(
                                statusLabel,
                                style: AppTypography.labelSmall.copyWith(
                                  color: const Color(0xFF15803D),
                                  fontWeight: FontWeight.w700,
                                  fontSize: 10,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.labelSmall.copyWith(
                        color: const Color(0xFF334155),
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              if (onTap != null)
                const Icon(
                  Icons.chevron_right_rounded,
                  color: AppColors.primary,
                  size: 20,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DateSeparatorPill extends StatelessWidget {
  const _DateSeparatorPill({required this.dateTime});

  final DateTime dateTime;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      child: Center(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          decoration: BoxDecoration(
            color: const Color(0xFFF1F3F6),
            borderRadius: BorderRadius.circular(999),
          ),
          child: Text(
            _formatDateSeparator(dateTime),
            style: AppTypography.labelSmall.copyWith(
              color: const Color(0xFF334155),
              fontWeight: FontWeight.w600,
              fontSize: 11,
            ),
          ),
        ),
      ),
    );
  }
}

class _Ref22MessageBubble extends StatelessWidget {
  const _Ref22MessageBubble({
    required this.message,
    required this.isMine,
    required this.deliveryState,
    required this.participantLabel,
    required this.onRetry,
    required this.onDismiss,
  });

  final ChatMessage message;
  final bool isMine;
  final MessageDeliveryState deliveryState;
  final String participantLabel;
  final VoidCallback onRetry;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final bubbleBg = isMine ? const Color(0xFFFFEBF2) : const Color(0xFFF6F7FA);
    final bubbleBorder = deliveryState == MessageDeliveryState.failed
        ? context.appTheme.error
        : (isMine ? const Color(0xFFFAD1DF) : const Color(0xFFEBEEF2));
    final maxBubbleWidth =
        (MediaQuery.sizeOf(context).width * 0.72).clamp(210.0, 460.0);

    final bubble = ConstrainedBox(
      constraints: BoxConstraints(maxWidth: maxBubbleWidth),
      child: Container(
        padding: const EdgeInsets.fromLTRB(13, 10, 12, 8),
        decoration: BoxDecoration(
          color: bubbleBg,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(16),
            topRight: const Radius.circular(16),
            bottomLeft: Radius.circular(isMine ? 16 : 4),
            bottomRight: Radius.circular(isMine ? 4 : 16),
          ),
          border: Border.all(color: bubbleBorder),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              message.body,
              style: AppTypography.bodyMedium.copyWith(
                color: AppColors.navy,
                fontSize: 13.5,
                height: 1.38,
              ),
            ),
            const SizedBox(height: 4),
            Row(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Text(
                  _formatTime12Hour(message.createdAt),
                  style: AppTypography.labelSmall.copyWith(
                    color: const Color(0xFF64748B),
                    fontSize: 10.5,
                  ),
                ),
                if (isMine) ...[
                  const SizedBox(width: 5),
                  _DeliveryIndicator(state: deliveryState),
                ],
              ],
            ),
            if (isMine && deliveryState == MessageDeliveryState.failed) ...[
              const SizedBox(height: 4),
              Wrap(
                spacing: AppSpacing.xs,
                children: [
                  TextButton(
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      minimumSize: const Size(0, 28),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    onPressed: onRetry,
                    child: const Text('Retry'),
                  ),
                  TextButton(
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      minimumSize: const Size(0, 28),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    onPressed: onDismiss,
                    child: const Text('Dismiss'),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Row(
        mainAxisAlignment:
            isMine ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (!isMine) ...[
            _InitialsAvatar(label: participantLabel, size: 30),
            const SizedBox(width: AppSpacing.xs + 2),
          ],
          Flexible(child: bubble),
        ],
      ),
    );
  }
}

class _DeliveryIndicator extends StatelessWidget {
  const _DeliveryIndicator({required this.state});

  final MessageDeliveryState state;

  @override
  Widget build(BuildContext context) {
    return switch (state) {
      MessageDeliveryState.sending => const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.schedule_rounded, size: 12, color: Color(0xFFB45309)),
            SizedBox(width: 2),
            Text(
              'Sending...',
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w600,
                color: Color(0xFFB45309),
              ),
            ),
          ],
        ),
      MessageDeliveryState.sent => const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.done_rounded, size: 13, color: Color(0xFF64748B)),
            SizedBox(width: 2),
            Text(
              'Sent',
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w600,
                color: Color(0xFF64748B),
              ),
            ),
          ],
        ),
      MessageDeliveryState.read => const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.done_all_rounded, size: 13, color: AppColors.primary),
            SizedBox(width: 2),
            Text(
              'Read',
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w600,
                color: AppColors.primary,
              ),
            ),
          ],
        ),
      MessageDeliveryState.failed => Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.error_outline_rounded,
              size: 13,
              color: context.appTheme.error,
            ),
            const SizedBox(width: 2),
            Text(
              'Failed',
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w700,
                color: context.appTheme.error,
              ),
            ),
          ],
        ),
    };
  }
}

class _QuickActionPillsRow extends StatelessWidget {
  const _QuickActionPillsRow({required this.onTapAction});

  final ValueChanged<String> onTapAction;

  @override
  Widget build(BuildContext context) {
    const actions = <(IconData, String)>[
      (Icons.calendar_today_outlined, 'Confirm Meeting'),
      (Icons.location_on_outlined, 'Share Location'),
      (Icons.menu_book_outlined, 'Share Books List'),
    ];

    return Container(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.xs,
        AppSpacing.md,
        AppSpacing.xs,
      ),
      child: Row(
        children: [
          for (var i = 0; i < actions.length; i++) ...[
            if (i > 0) const SizedBox(width: AppSpacing.xs + 2),
            Expanded(
              child: OutlinedButton(
                onPressed: () => onTapAction(actions[i].$2),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.navy,
                  backgroundColor: Colors.white,
                  side: const BorderSide(color: Color(0xFFF3E4EA)),
                  shape: const StadiumBorder(),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 7,
                  ),
                  minimumSize: const Size(0, 34),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        actions[i].$1,
                        size: 14,
                        color: AppColors.primary,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        actions[i].$2,
                        maxLines: 1,
                        style: AppTypography.labelSmall.copyWith(
                          color: AppColors.navy,
                          fontWeight: FontWeight.w700,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _Ref22MessageComposer extends StatelessWidget {
  const _Ref22MessageComposer({
    required this.controller,
    required this.isSending,
    required this.onSend,
    required this.onAttach,
    required this.onEmoji,
  });

  final TextEditingController controller;
  final bool isSending;
  final VoidCallback onSend;
  final VoidCallback onAttach;
  final VoidCallback onEmoji;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.sm + 4,
        AppSpacing.xs,
        AppSpacing.sm + 4,
        AppSpacing.sm + 2,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          // Left circular '+' attachment button matching Ref 22.
          InkWell(
            onTap: onAttach,
            customBorder: const CircleBorder(),
            child: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.primary, width: 1.4),
              ),
              child: const Icon(
                Icons.add_rounded,
                color: AppColors.primary,
                size: 22,
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.xs + 2),

          // Rounded message input pill.
          Expanded(
            child: Container(
              constraints: const BoxConstraints(minHeight: 42, maxHeight: 110),
              decoration: BoxDecoration(
                color: const Color(0xFFF3F4F6),
                borderRadius: BorderRadius.circular(24),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: TextField(
                      key: const Key('chat_composer_input'),
                      controller: controller,
                      minLines: 1,
                      maxLines: 4,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => onSend(),
                      style: AppTypography.bodyMedium.copyWith(
                        color: AppColors.navy,
                        fontSize: 14,
                      ),
                      decoration: InputDecoration(
                        hintText: 'Type a message...',
                        hintStyle: AppTypography.bodyMedium.copyWith(
                          color: const Color(0xFF94A3B8),
                          fontSize: 14,
                        ),
                        filled: false,
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        disabledBorder: InputBorder.none,
                        errorBorder: InputBorder.none,
                        focusedErrorBorder: InputBorder.none,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 11,
                        ),
                        isDense: true,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Emoji',
                    visualDensity: VisualDensity.compact,
                    icon: const Icon(
                      Icons.sentiment_satisfied_outlined,
                      color: Color(0xFF64748B),
                      size: 22,
                    ),
                    onPressed: onEmoji,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.xs + 2),

          // Right circular solid Raspberry Pink send button matching Ref 22.
          Tooltip(
            message: 'Send Message',
            child: Material(
              color: AppColors.primary,
              shape: const CircleBorder(),
              child: InkWell(
                key: const Key('chat_send_button'),
                customBorder: const CircleBorder(),
                onTap: isSending ? null : onSend,
                child: SizedBox(
                  width: 44,
                  height: 44,
                  child: Center(
                    child: isSending
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(
                            Icons.send_rounded,
                            color: Colors.white,
                            size: 20,
                          ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _InitialsAvatar extends StatelessWidget {
  const _InitialsAvatar({required this.label, required this.size});

  final String label;
  final double size;

  @override
  Widget build(BuildContext context) {
    final parts =
        label.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    final initials = parts.isEmpty
        ? 'H'
        : parts.length == 1
            ? parts.first.substring(0, 1).toUpperCase()
            : '${parts.first[0]}${parts.last[0]}'.toUpperCase();

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: const Color(0xFFFFEEF4),
        shape: BoxShape.circle,
        border: Border.all(color: const Color(0xFFF3CEDD)),
      ),
      alignment: Alignment.center,
      child: Text(
        initials,
        style: TextStyle(
          color: AppColors.primary,
          fontWeight: FontWeight.w800,
          fontSize: size * 0.36,
        ),
      ),
    );
  }
}

String _humanizeMatchStatus(String raw) {
  return switch (raw.trim().toLowerCase()) {
    'contact_unlocked' => 'Contact Unlocked',
    'active' => 'Active',
    'matched' => 'Matched',
    'shortlisted' => 'Shortlisted',
    'completed' => 'Completed',
    'cancelled' => 'Cancelled',
    _ => raw.replaceAll('_', ' '),
  };
}

bool _isSameLocalDay(DateTime a, DateTime b) {
  final la = a.toLocal();
  final lb = b.toLocal();
  return la.year == lb.year && la.month == lb.month && la.day == lb.day;
}

String _formatDateSeparator(DateTime timestamp) {
  final local = timestamp.toLocal();
  final now = DateTime.now();
  if (_isSameLocalDay(local, now)) return 'Today';
  final yesterday = now.subtract(const Duration(days: 1));
  if (_isSameLocalDay(local, yesterday)) return 'Yesterday';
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
  return '${local.day.toString().padLeft(2, '0')} ${months[local.month - 1]} ${local.year}';
}

String _formatTime12Hour(DateTime timestamp) {
  final local = timestamp.toLocal();
  final hour24 = local.hour;
  final period = hour24 >= 12 ? 'PM' : 'AM';
  final hour12 = hour24 % 12 == 0 ? 12 : hour24 % 12;
  final minute = local.minute.toString().padLeft(2, '0');
  return '$hour12:$minute $period';
}
