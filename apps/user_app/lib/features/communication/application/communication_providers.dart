import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hometutorly_auth/hometutorly_auth.dart';
import 'package:hometutorly_core/hometutorly_core.dart';
import 'package:hometutorly_models/hometutorly_models.dart';

import '../data/communication_repository.dart';
import '../domain/communication_models.dart';

void _assertAuthorizedRole(AppUser? user, UserRole requiredRole) {
  if (user == null ||
      user.status != AccountStatus.active ||
      !user.userAppRoles.contains(requiredRole)) {
    throw CommunicationApiException(
      'Active ${requiredRole.name} role is required.',
      code: 'ROLE_REQUIRED',
      statusCode: 403,
    );
  }
  if (user.activeUserRole != null && user.activeUserRole != requiredRole) {
    throw CommunicationApiException(
      'Switch your active role to ${requiredRole.name} to view this section.',
      code: 'ACTIVE_ROLE_MISMATCH',
      statusCode: 403,
    );
  }
}

void _assertAuthenticatedActiveUser(AppUser? user) {
  if (user == null || user.status != AccountStatus.active) {
    throw const CommunicationApiException(
      'An active authenticated session is required.',
      code: 'UNAUTHORIZED',
      statusCode: 403,
    );
  }
  if (user.userAppRoles.isEmpty) {
    throw const CommunicationApiException(
      'Parent or Teacher role is required.',
      code: 'USER_ROLE_REQUIRED',
      statusCode: 403,
    );
  }
}

/// Provides all `public.conversations` visible to the active [UserRole].
final conversationsProvider = FutureProvider.autoDispose
    .family<List<ConversationSummary>, UserRole>((ref, role) async {
  final user = ref.watch(currentAppUserProvider);
  _assertAuthorizedRole(user, role);
  return ref
      .watch(communicationRepositoryProvider)
      .listConversations(role: role);
});

/// Key passed to [conversationChatControllerProvider].
typedef ConversationRouteKey = ({String conversationId, UserRole role});

/// State for an open conversation thread supporting optimistic sends & read cursors.
@immutable
class ConversationChatState {
  /// Creates a [ConversationChatState].
  const ConversationChatState({
    this.summary,
    this.currentUserId = '',
    this.serverMessages = const <ChatMessage>[],
    this.localMessages = const <ChatMessage>[],
    this.isLoading = true,
    this.isSending = false,
    this.errorMessage,
    this.sendErrorMessage,
    this.isConfigurationMissing = false,
  });

  /// Conversation metadata header.
  final ConversationSummary? summary;

  /// Authenticated participant UUID.
  final String currentUserId;

  /// Persisted `public.messages` records ordered chronologically.
  final List<ChatMessage> serverMessages;

  /// Optimistic local messages (`sending` / `failed`) appended until persisted.
  final List<ChatMessage> localMessages;

  /// Initial load flag.
  final bool isLoading;

  /// Active insert indicator.
  final bool isSending;

  /// Load error message, if any.
  final String? errorMessage;

  /// Latest send error feedback, if any.
  final String? sendErrorMessage;

  /// True when Supabase has not been initialized.
  final bool isConfigurationMissing;

  /// Combined chronological message timeline (`serverMessages` + local optimistic items).
  List<ChatMessage> get timeline =>
      <ChatMessage>[...serverMessages, ...localMessages];

  /// Creates an updated copy.
  ConversationChatState copyWith({
    ConversationSummary? summary,
    String? currentUserId,
    List<ChatMessage>? serverMessages,
    List<ChatMessage>? localMessages,
    bool? isLoading,
    bool? isSending,
    String? errorMessage,
    String? sendErrorMessage,
    bool? isConfigurationMissing,
    bool clearError = false,
    bool clearSendError = false,
  }) {
    return ConversationChatState(
      summary: summary ?? this.summary,
      currentUserId: currentUserId ?? this.currentUserId,
      serverMessages: serverMessages ?? this.serverMessages,
      localMessages: localMessages ?? this.localMessages,
      isLoading: isLoading ?? this.isLoading,
      isSending: isSending ?? this.isSending,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      sendErrorMessage:
          clearSendError ? null : (sendErrorMessage ?? this.sendErrorMessage),
      isConfigurationMissing:
          isConfigurationMissing ?? this.isConfigurationMissing,
    );
  }
}

/// Manages one open conversation thread with optimistic delivery states, retry,
/// read cursor updates (`last_read_at`), and optional live message streaming.
class ConversationChatController extends AutoDisposeFamilyNotifier<
    ConversationChatState, ConversationRouteKey> {
  StreamSubscription<List<ChatMessage>>? _subscription;
  int _tempCounter = 0;

  @override
  ConversationChatState build(ConversationRouteKey arg) {
    ref.onDispose(() {
      _subscription?.cancel();
      _subscription = null;
    });
    return const ConversationChatState();
  }

  /// Loads message history, starts stream listener, and updates `last_read_at`.
  Future<void> load() async {
    state = state.copyWith(
      isLoading: true,
      isConfigurationMissing: false,
      clearError: true,
      clearSendError: true,
    );

    try {
      final user = ref.read(currentAppUserProvider);
      _assertAuthorizedRole(user, arg.role);

      final repo = ref.read(communicationRepositoryProvider);
      final detail = await repo.loadConversationDetail(
        conversationId: arg.conversationId,
        role: arg.role,
      );

      state = state.copyWith(
        summary: detail.summary,
        currentUserId: detail.currentUserId.isNotEmpty
            ? detail.currentUserId
            : (user?.id ?? ''),
        serverMessages: detail.messages,
        isLoading: false,
        clearError: true,
      );

      await _markReadBestEffort();
      _attachRealtimeListener(repo);
    } on ConfigurationException catch (error) {
      state = state.copyWith(
        isLoading: false,
        isConfigurationMissing: true,
        errorMessage: error.message,
      );
    } on CommunicationApiException catch (error) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: error.message,
      );
    } on Object {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Unable to load conversation messages right now.',
      );
    }
  }

  void _attachRealtimeListener(CommunicationRepository repo) {
    _subscription?.cancel();
    _subscription = repo.watchMessages(arg.conversationId).listen(
      (incoming) {
        if (incoming.isEmpty) return;
        state = state.copyWith(serverMessages: incoming);
        unawaited(_markReadBestEffort());
        ref.invalidate(conversationsProvider(arg.role));
      },
      onError: (_) {
        // Realtime drop never breaks loaded chat history.
      },
    );
  }

  Future<void> _markReadBestEffort() async {
    try {
      await ref
          .read(communicationRepositoryProvider)
          .markConversationRead(arg.conversationId);
      ref.invalidate(conversationsProvider(arg.role));
    } on Object {
      // Non-fatal read cursor update failure does not hide chat messages.
    }
  }

  /// Sends [rawBody] into the conversation tracking `sending` -> `sent` or `failed`.
  Future<void> sendMessage(String rawBody) async {
    final trimmed = rawBody.trim();
    if (trimmed.isEmpty) {
      state = state.copyWith(
        sendErrorMessage: 'Enter a non-empty message before sending.',
      );
      return;
    }

    final user = ref.read(currentAppUserProvider);
    try {
      _assertAuthorizedRole(user, arg.role);
    } on CommunicationApiException catch (error) {
      state = state.copyWith(sendErrorMessage: error.message);
      return;
    }

    final tempId = 'local-msg-${++_tempCounter}';
    final senderId =
        state.currentUserId.isNotEmpty ? state.currentUserId : (user?.id ?? '');
    final pendingMessage = ChatMessage(
      id: tempId,
      conversationId: arg.conversationId,
      senderId: senderId,
      body: trimmed,
      createdAt: DateTime.now().toUtc(),
      deliveryState: MessageDeliveryState.sending,
    );

    state = state.copyWith(
      localMessages: [...state.localMessages, pendingMessage],
      isSending: true,
      clearSendError: true,
    );

    await _deliverPendingMessage(tempId, trimmed);
  }

  /// Retries delivery of a previously failed local message [tempId].
  Future<void> retryFailedMessage(String tempId) async {
    final index = state.localMessages.indexWhere((m) => m.id == tempId);
    if (index == -1) return;

    final target = state.localMessages[index];
    final updatedLocal = List<ChatMessage>.from(state.localMessages)
      ..[index] = ChatMessage(
        id: target.id,
        conversationId: target.conversationId,
        senderId: target.senderId,
        body: target.body,
        createdAt: DateTime.now().toUtc(),
        deliveryState: MessageDeliveryState.sending,
      );

    state = state.copyWith(
      localMessages: updatedLocal,
      isSending: true,
      clearSendError: true,
    );
    await _deliverPendingMessage(tempId, target.body);
  }

  /// Removes a failed local draft message [tempId] from the timeline.
  void dismissFailedMessage(String tempId) {
    state = state.copyWith(
      localMessages: state.localMessages.where((m) => m.id != tempId).toList(),
      clearSendError: true,
    );
  }

  Future<void> _deliverPendingMessage(String tempId, String body) async {
    try {
      final persisted =
          await ref.read(communicationRepositoryProvider).sendMessage(
                conversationId: arg.conversationId,
                body: body,
              );

      final remainingLocal =
          state.localMessages.where((m) => m.id != tempId).toList();
      final mergedServer = _mergeMessageById(state.serverMessages, persisted);

      state = state.copyWith(
        serverMessages: mergedServer,
        localMessages: remainingLocal,
        isSending: false,
        clearSendError: true,
      );
      ref.invalidate(conversationsProvider(arg.role));
    } on CommunicationApiException catch (error) {
      _markLocalFailed(tempId, error.message);
    } on ConfigurationException catch (error) {
      _markLocalFailed(tempId, error.message);
    } on Object {
      _markLocalFailed(tempId, 'Message failed to send. Tap Retry.');
    }
  }

  void _markLocalFailed(String tempId, String message) {
    final updated = state.localMessages.map((item) {
      if (item.id != tempId) return item;
      return ChatMessage(
        id: item.id,
        conversationId: item.conversationId,
        senderId: item.senderId,
        body: item.body,
        createdAt: item.createdAt,
        deliveryState: MessageDeliveryState.failed,
        errorMessage: message,
      );
    }).toList();

    state = state.copyWith(
      localMessages: updated,
      isSending: false,
      sendErrorMessage: message,
    );
  }

  static List<ChatMessage> _mergeMessageById(
    List<ChatMessage> existing,
    ChatMessage persisted,
  ) {
    if (existing.any((m) => m.id == persisted.id)) {
      return existing;
    }
    final next = [...existing, persisted]
      ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
    return next;
  }
}

/// Provides [ConversationChatController] scoped by conversation ID and role.
final conversationChatControllerProvider = NotifierProvider.autoDispose.family<
    ConversationChatController, ConversationChatState, ConversationRouteKey>(
  ConversationChatController.new,
);

/// State for unified Notification Feed (`public.notifications`).
@immutable
class NotificationsFeedState {
  /// Creates a [NotificationsFeedState].
  const NotificationsFeedState({
    this.items = const <PlatformNotificationItem>[],
    this.filter = NotificationFeedFilter.all,
    this.isLoading = true,
    this.isBusy = false,
    this.errorMessage,
    this.isConfigurationMissing = false,
  });

  /// Full notification list loaded for the signed-in user.
  final List<PlatformNotificationItem> items;

  /// Active filter chip (`all`, `unread`, `read`).
  final NotificationFeedFilter filter;

  /// Initial load spinner flag.
  final bool isLoading;

  /// In-flight mutation flag (`markRead`, `markAllRead`, `delete`).
  final bool isBusy;

  /// Error feedback message.
  final String? errorMessage;

  /// True before Supabase initializes.
  final bool isConfigurationMissing;

  /// Unread notification count.
  int get unreadCount => items.where((item) => item.isUnread).length;

  /// Visible slice matching [filter].
  List<PlatformNotificationItem> get filteredItems {
    return switch (filter) {
      NotificationFeedFilter.all => items,
      NotificationFeedFilter.unread =>
        items.where((n) => n.isUnread).toList(growable: false),
      NotificationFeedFilter.read =>
        items.where((n) => !n.isUnread).toList(growable: false),
    };
  }

  /// Creates an updated copy.
  NotificationsFeedState copyWith({
    List<PlatformNotificationItem>? items,
    NotificationFeedFilter? filter,
    bool? isLoading,
    bool? isBusy,
    String? errorMessage,
    bool? isConfigurationMissing,
    bool clearError = false,
  }) {
    return NotificationsFeedState(
      items: items ?? this.items,
      filter: filter ?? this.filter,
      isLoading: isLoading ?? this.isLoading,
      isBusy: isBusy ?? this.isBusy,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      isConfigurationMissing:
          isConfigurationMissing ?? this.isConfigurationMissing,
    );
  }
}

/// Manages unified notification listing, read/unread state toggles, bulk mark read,
/// and deletion respecting `trg_notifications_guard`.
class NotificationsFeedController
    extends AutoDisposeNotifier<NotificationsFeedState> {
  @override
  NotificationsFeedState build() => const NotificationsFeedState();

  /// Loads notifications for the active authenticated user.
  Future<void> load() async {
    state = state.copyWith(
      isLoading: true,
      isConfigurationMissing: false,
      clearError: true,
    );
    await _reload();
  }

  /// Refreshes notification feed without clearing visible items immediately.
  Future<void> refresh() async {
    await _reload();
  }

  /// Switches the filter chip between All, Unread, and Read.
  void setFilter(NotificationFeedFilter next) {
    state = state.copyWith(filter: next);
  }

  /// Sets [markRead] on [notificationId] (`read_at` only).
  Future<void> setReadState({
    required String notificationId,
    required bool markRead,
  }) async {
    state = state.copyWith(isBusy: true, clearError: true);
    try {
      await ref.read(communicationRepositoryProvider).setNotificationReadState(
            notificationId: notificationId,
            markRead: markRead,
          );
      final now = DateTime.now().toUtc();
      state = state.copyWith(
        items: state.items
            .map(
              (item) => item.id == notificationId
                  ? item.copyWith(readAt: now, clearReadAt: !markRead)
                  : item,
            )
            .toList(growable: false),
        isBusy: false,
      );
    } on CommunicationApiException catch (error) {
      state = state.copyWith(isBusy: false, errorMessage: error.message);
    } on Object {
      state = state.copyWith(
        isBusy: false,
        errorMessage: 'Unable to update notification status right now.',
      );
    }
  }

  /// Marks every currently unread notification as read.
  Future<void> markAllRead() async {
    if (state.unreadCount == 0) return;
    state = state.copyWith(isBusy: true, clearError: true);
    try {
      await ref
          .read(communicationRepositoryProvider)
          .markAllNotificationsRead();
      final now = DateTime.now().toUtc();
      state = state.copyWith(
        items: state.items
            .map((item) => item.isUnread ? item.copyWith(readAt: now) : item)
            .toList(growable: false),
        isBusy: false,
      );
    } on CommunicationApiException catch (error) {
      state = state.copyWith(isBusy: false, errorMessage: error.message);
    } on Object {
      state = state.copyWith(
        isBusy: false,
        errorMessage: 'Unable to mark notifications read right now.',
      );
    }
  }

  /// Deletes [notificationId] owned by the active user.
  Future<void> deleteNotification(String notificationId) async {
    state = state.copyWith(isBusy: true, clearError: true);
    try {
      await ref
          .read(communicationRepositoryProvider)
          .deleteNotification(notificationId);
      state = state.copyWith(
        items: state.items
            .where((item) => item.id != notificationId)
            .toList(growable: false),
        isBusy: false,
      );
    } on CommunicationApiException catch (error) {
      state = state.copyWith(isBusy: false, errorMessage: error.message);
    } on Object {
      state = state.copyWith(
        isBusy: false,
        errorMessage: 'Unable to delete notification right now.',
      );
    }
  }

  Future<void> _reload() async {
    try {
      final user = ref.read(currentAppUserProvider);
      _assertAuthenticatedActiveUser(user);
      final items =
          await ref.read(communicationRepositoryProvider).loadNotifications();
      state = state.copyWith(
        items: items,
        isLoading: false,
        clearError: true,
      );
    } on ConfigurationException catch (error) {
      state = state.copyWith(
        isLoading: false,
        isConfigurationMissing: true,
        errorMessage: error.message,
      );
    } on CommunicationApiException catch (error) {
      state = state.copyWith(isLoading: false, errorMessage: error.message);
    } on Object {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Unable to load notifications right now.',
      );
    }
  }
}

/// Provides [NotificationsFeedController] for unified notification management.
final notificationsFeedProvider = NotifierProvider.autoDispose<
    NotificationsFeedController, NotificationsFeedState>(
  NotificationsFeedController.new,
);

/// Provides support tickets owned by the authenticated user.
final supportTicketsProvider =
    FutureProvider.autoDispose<List<SupportTicket>>((ref) async {
  final user = ref.watch(currentAppUserProvider);
  _assertAuthenticatedActiveUser(user);
  return ref.watch(communicationRepositoryProvider).listSupportTickets();
});

/// Provides one owned support ticket by ID.
final supportTicketDetailProvider = FutureProvider.autoDispose
    .family<SupportTicket, String>((ref, ticketId) async {
  final user = ref.watch(currentAppUserProvider);
  _assertAuthenticatedActiveUser(user);
  return ref
      .watch(communicationRepositoryProvider)
      .loadSupportTicketDetail(ticketId);
});

/// Exposes mutations for creating `support_tickets` rows cleanly.
class SupportTicketActionsController {
  /// Creates a [SupportTicketActionsController].
  SupportTicketActionsController(this._ref);

  final Ref _ref;

  /// Creates a support ticket and invalidates [supportTicketsProvider].
  Future<SupportTicket> createTicket({
    required String subject,
    required String description,
    required SupportTicketPriority priority,
  }) async {
    _assertAuthenticatedActiveUser(_ref.read(currentAppUserProvider));
    final ticket =
        await _ref.read(communicationRepositoryProvider).createSupportTicket(
              subject: subject,
              description: description,
              priority: priority,
            );
    _ref.invalidate(supportTicketsProvider);
    return ticket;
  }
}

/// Provides [SupportTicketActionsController].
final supportTicketActionsProvider = Provider<SupportTicketActionsController>(
  SupportTicketActionsController.new,
);

/// Provides published + user-submitted + eligible match reviews for [UserRole].
final reviewsOverviewProvider = FutureProvider.autoDispose
    .family<ReviewsOverview, UserRole>((ref, role) async {
  final user = ref.watch(currentAppUserProvider);
  _assertAuthorizedRole(user, role);
  return ref
      .watch(communicationRepositoryProvider)
      .loadReviewsOverview(role: role);
});

/// Exposes pre-moderated review submission (`C-05`, `is_published = false`).
class ReviewSubmitController {
  /// Creates a [ReviewSubmitController].
  ReviewSubmitController(this._ref);

  final Ref _ref;

  /// Submits a review for [matchId] and refreshes [reviewsOverviewProvider].
  Future<ReviewRecord> submitReview({
    required UserRole role,
    required String matchId,
    required String revieweeId,
    required int rating,
    String? comment,
  }) async {
    _assertAuthorizedRole(_ref.read(currentAppUserProvider), role);
    final created =
        await _ref.read(communicationRepositoryProvider).submitReview(
              matchId: matchId,
              revieweeId: revieweeId,
              rating: rating,
              comment: comment,
            );
    _ref.invalidate(reviewsOverviewProvider(role));
    return created;
  }
}

/// Provides [ReviewSubmitController].
final reviewSubmitControllerProvider = Provider<ReviewSubmitController>(
  ReviewSubmitController.new,
);
