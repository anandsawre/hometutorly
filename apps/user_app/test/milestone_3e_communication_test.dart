import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hometutorly_auth/hometutorly_auth.dart';
import 'package:hometutorly_core/hometutorly_core.dart';
import 'package:hometutorly_design_system/hometutorly_design_system.dart';
import 'package:hometutorly_models/hometutorly_models.dart';
import 'package:hometutorly_routing/hometutorly_routing.dart';
import 'package:user_app/app/app.dart';
import 'package:user_app/app/router/user_router.dart';
import 'package:user_app/app/theme/user_theme.dart';
import 'package:user_app/core/config_provider.dart';
import 'package:user_app/features/communication/application/communication_providers.dart';
import 'package:user_app/features/communication/data/communication_repository.dart';
import 'package:user_app/features/communication/domain/communication_models.dart';
import 'package:user_app/features/communication/presentation/conversation_chat_screen.dart';
import 'package:user_app/features/communication/presentation/conversations_list_screen.dart';
import 'package:user_app/features/communication/presentation/notifications_feed_screen.dart';
import 'package:user_app/features/communication/presentation/reviews_screen.dart';
import 'package:user_app/features/communication/presentation/support_ticket_detail_screen.dart';
import 'package:user_app/features/communication/presentation/support_tickets_screen.dart';
import 'package:user_app/features/settings/application/app_preferences_provider.dart';
import 'package:user_app/features/settings/presentation/app_settings_screen.dart';
import 'package:user_app/features/settings/presentation/legal_document_screen.dart';

class _TestAppUserNotifier extends CurrentAppUserNotifier {
  _TestAppUserNotifier(this._initial);

  final AppUser? _initial;

  @override
  AppUser? build() => _initial;

  @override
  Future<AppUser> switchActiveRole(UserRole role) async {
    final next = state!.copyWith(activeUserRole: role);
    state = next;
    return next;
  }

  @override
  Future<void> signOut() async {
    state = null;
  }
}

class _FakeCommunicationRepository implements CommunicationRepository {
  List<ConversationSummary> conversations = _sampleConversations();
  Map<String, List<ChatMessage>> messagesByConv = _sampleMessages();
  List<PlatformNotificationItem> notifications = _sampleNotifications();
  List<SupportTicket> tickets = _sampleTickets();
  ReviewsOverview reviewsOverview = _sampleReviewsOverview();

  final List<String> markedConversationsRead = <String>[];
  final List<({String id, bool markRead})> notificationReadUpdates = [];
  bool markAllReadCalled = false;
  final List<String> deletedNotificationIds = <String>[];
  Completer<ChatMessage>? sendCompleter;
  CommunicationApiException? nextSendError;
  int? lastSubmittedRating;
  bool? lastSubmittedPublishedFlag;
  SupportTicketPriority? lastCreatedTicketPriority;

  @override
  Future<List<ConversationSummary>> listConversations({
    required UserRole role,
  }) async {
    return conversations;
  }

  @override
  Future<ConversationDetail> loadConversationDetail({
    required String conversationId,
    required UserRole role,
  }) async {
    final conv = conversations.firstWhere(
      (c) => c.id == conversationId,
      orElse: () => throw const CommunicationApiException(
        'Conversation not found.',
        code: 'CONVERSATION_NOT_FOUND',
        statusCode: 404,
      ),
    );
    return ConversationDetail(
      summary: conv,
      currentUserId: role == UserRole.parent ? 'parent-1' : 'teacher-1',
      messages: messagesByConv[conversationId] ?? const <ChatMessage>[],
    );
  }

  @override
  Future<ChatMessage> sendMessage({
    required String conversationId,
    required String body,
  }) async {
    if (sendCompleter != null) {
      return sendCompleter!.future;
    }
    if (nextSendError != null) {
      throw nextSendError!;
    }
    final created = ChatMessage(
      id: 'msg-server-${DateTime.now().microsecondsSinceEpoch}',
      conversationId: conversationId,
      senderId: 'parent-1',
      body: body.trim(),
      createdAt: DateTime.utc(2026, 6, 1, 12),
    );
    messagesByConv.putIfAbsent(conversationId, () => []).add(created);
    return created;
  }

  @override
  Future<void> markConversationRead(String conversationId) async {
    markedConversationsRead.add(conversationId);
  }

  @override
  Stream<List<ChatMessage>> watchMessages(String conversationId) =>
      const Stream<List<ChatMessage>>.empty();

  @override
  Future<List<PlatformNotificationItem>> loadNotifications() async {
    return notifications;
  }

  @override
  Future<void> setNotificationReadState({
    required String notificationId,
    required bool markRead,
  }) async {
    notificationReadUpdates.add((id: notificationId, markRead: markRead));
    final now = DateTime.utc(2026, 6, 1, 12);
    notifications = notifications
        .map(
          (n) => n.id == notificationId
              ? n.copyWith(readAt: now, clearReadAt: !markRead)
              : n,
        )
        .toList();
  }

  @override
  Future<void> markAllNotificationsRead() async {
    markAllReadCalled = true;
    final now = DateTime.utc(2026, 6, 1, 12);
    notifications = notifications
        .map((n) => n.isUnread ? n.copyWith(readAt: now) : n)
        .toList();
  }

  @override
  Future<void> deleteNotification(String notificationId) async {
    deletedNotificationIds.add(notificationId);
    notifications = notifications.where((n) => n.id != notificationId).toList();
  }

  @override
  Future<List<SupportTicket>> listSupportTickets() async => tickets;

  @override
  Future<SupportTicket> loadSupportTicketDetail(String ticketId) async {
    return tickets.firstWhere(
      (t) => t.id == ticketId,
      orElse: () => throw const CommunicationApiException(
        'Support ticket not found.',
        code: 'TICKET_NOT_FOUND',
        statusCode: 404,
      ),
    );
  }

  @override
  Future<SupportTicket> createSupportTicket({
    required String subject,
    required String description,
    required SupportTicketPriority priority,
  }) async {
    lastCreatedTicketPriority = priority;
    final created = SupportTicket(
      id: 'ticket-new-${tickets.length + 1}',
      userId: 'parent-1',
      subject: subject,
      description: description,
      status: SupportTicketStatus.open,
      priority: priority,
      createdAt: DateTime.utc(2026, 6, 1, 13),
      updatedAt: DateTime.utc(2026, 6, 1, 13),
    );
    tickets = [created, ...tickets];
    return created;
  }

  @override
  Future<ReviewsOverview> loadReviewsOverview({required UserRole role}) async {
    return reviewsOverview;
  }

  @override
  Future<ReviewRecord> submitReview({
    required String matchId,
    required String revieweeId,
    required int rating,
    String? comment,
  }) async {
    lastSubmittedRating = rating;
    lastSubmittedPublishedFlag = false;
    final created = ReviewRecord(
      id: 'rev-new-1',
      matchId: matchId,
      reviewerId: 'parent-1',
      revieweeId: revieweeId,
      rating: rating,
      comment: comment,
      isPublished: false,
      createdAt: DateTime.utc(2026, 6, 1, 14),
      matchContextLabel: 'Grade 10 · CBSE',
      isSubmittedByCurrentUser: true,
    );
    reviewsOverview = ReviewsOverview(
      publishedReviews: reviewsOverview.publishedReviews,
      mySubmittedReviews: [created, ...reviewsOverview.mySubmittedReviews],
      eligibleMatches: reviewsOverview.eligibleMatches
          .where((m) => m.matchId != matchId)
          .toList(),
    );
    return created;
  }
}

const _parentUser = AppUser(
  id: 'parent-1',
  email: 'parent@example.com',
  fullName: 'Meera Kapoor',
  roles: [UserRole.parent],
  activeUserRole: UserRole.parent,
);

const _teacherUser = AppUser(
  id: 'teacher-1',
  email: 'teacher@example.com',
  fullName: 'Aarav Sharma',
  roles: [UserRole.teacher],
  activeUserRole: UserRole.teacher,
);

const _dualRoleInParentMode = AppUser(
  id: 'dual-1',
  email: 'dual@example.com',
  fullName: 'Dual Role Account',
  roles: [UserRole.parent, UserRole.teacher],
  activeUserRole: UserRole.parent,
);

EnvConfig _testConfig() => EnvConfig.validated(
      environment: AppEnvironment.development,
      supabaseUrl: 'https://test.supabase.co',
      supabaseAnonKey: 'test-anon-key',
    );

List<ConversationSummary> _sampleConversations() => [
      ConversationSummary(
        id: 'conv-1',
        matchId: 'match-1',
        participantLabel: 'Aarav Sharma (Tutor)',
        matchStatus: 'contact_unlocked',
        requirementLabel: 'Grade 10 · CBSE',
        createdAt: DateTime.utc(2026, 6, 1, 9),
        lastMessageAt: DateTime.utc(2026, 6, 1, 10, 30),
        lastMessagePreview: 'Tuesday 5 PM works cleanly for the demo class.',
        lastMessageSenderId: 'teacher-1',
        currentUserLastReadAt: DateTime.utc(2026, 6, 1, 10),
        otherParticipantLastReadAt: DateTime.utc(2026, 6, 1, 10, 15),
        currentUserId: 'parent-1',
      ),
      ConversationSummary(
        id: 'conv-2',
        participantLabel: 'Platform Support Conversation',
        createdAt: DateTime.utc(2026, 5, 30, 8),
        lastMessageAt: DateTime.utc(2026, 5, 30, 9),
        lastMessagePreview: 'Support reviewed your question.',
        lastMessageSenderId: 'admin-1',
        currentUserLastReadAt: DateTime.utc(2026, 5, 30, 9, 30),
        currentUserId: 'parent-1',
      ),
    ];

Map<String, List<ChatMessage>> _sampleMessages() => {
      'conv-1': [
        ChatMessage(
          id: 'msg-1',
          conversationId: 'conv-1',
          senderId: 'parent-1',
          body: 'Hello, checking weekly Physics schedule availability.',
          createdAt: DateTime.utc(2026, 6, 1, 10, 5),
        ),
        ChatMessage(
          id: 'msg-2',
          conversationId: 'conv-1',
          senderId: 'teacher-1',
          body: 'Tuesday 5 PM works cleanly for the demo class.',
          createdAt: DateTime.utc(2026, 6, 1, 10, 30),
        ),
        ChatMessage(
          id: 'msg-3',
          conversationId: 'conv-1',
          senderId: 'parent-1',
          body: 'Great, confirming for 5 PM!',
          createdAt: DateTime.utc(2026, 6, 1, 10, 45),
        ),
      ],
    };

List<PlatformNotificationItem> _sampleNotifications() => [
      PlatformNotificationItem(
        id: 'notif-1',
        type: 'match_assigned',
        title: 'New Match Assigned',
        body: 'A verified tutor was matched to your requirement.',
        createdAt: DateTime.utc(2026, 6, 1, 8),
      ),
      PlatformNotificationItem(
        id: 'notif-2',
        type: 'payment_captured',
        title: 'Unlock Payment Confirmed',
        body: 'Receipt is now available inside Payments.',
        readAt: DateTime.utc(2026, 5, 31, 18),
        createdAt: DateTime.utc(2026, 5, 31, 17),
      ),
    ];

List<SupportTicket> _sampleTickets() => [
      SupportTicket(
        id: 'ticket-1',
        userId: 'parent-1',
        assignedAdminId: 'admin-9',
        subject: 'Question about demo schedule',
        description: 'Need help updating preferred evening timing.',
        status: SupportTicketStatus.inProgress,
        priority: SupportTicketPriority.high,
        createdAt: DateTime.utc(2026, 6, 1, 9),
        updatedAt: DateTime.utc(2026, 6, 1, 11),
      ),
      SupportTicket(
        id: 'ticket-2',
        userId: 'parent-1',
        subject: 'Old verification question',
        description: 'Resolved previously.',
        status: SupportTicketStatus.resolved,
        priority: SupportTicketPriority.low,
        createdAt: DateTime.utc(2026, 5, 28, 9),
        updatedAt: DateTime.utc(2026, 5, 29, 10),
      ),
    ];

ReviewsOverview _sampleReviewsOverview() => ReviewsOverview(
      publishedReviews: [
        ReviewRecord(
          id: 'rev-pub-1',
          matchId: 'match-old-1',
          reviewerId: 'parent-9',
          revieweeId: 'teacher-1',
          rating: 5,
          comment: 'Very clear explanation of CBSE Mathematics.',
          isPublished: true,
          createdAt: DateTime.utc(2026, 5, 25, 10),
          matchContextLabel: 'Grade 10 · CBSE',
        ),
        ReviewRecord(
          id: 'rev-pub-2',
          matchId: 'match-old-2',
          reviewerId: 'parent-1',
          revieweeId: 'teacher-2',
          rating: 4,
          comment: 'Punctual and patient tutor.',
          isPublished: true,
          createdAt: DateTime.utc(2026, 5, 20, 10),
          matchContextLabel: 'Grade 8 · ICSE',
          isSubmittedByCurrentUser: true,
        ),
      ],
      mySubmittedReviews: [
        ReviewRecord(
          id: 'rev-pub-2',
          matchId: 'match-old-2',
          reviewerId: 'parent-1',
          revieweeId: 'teacher-2',
          rating: 4,
          comment: 'Punctual and patient tutor.',
          isPublished: true,
          createdAt: DateTime.utc(2026, 5, 20, 10),
          matchContextLabel: 'Grade 8 · ICSE',
          isSubmittedByCurrentUser: true,
        ),
      ],
      eligibleMatches: const [
        EligibleReviewMatch(
          matchId: 'match-1',
          revieweeId: 'teacher-1',
          revieweeLabel: 'Aarav Sharma',
          matchStatus: 'active',
          requirementLabel: 'Grade 10 · CBSE',
        ),
      ],
    );

Widget _wrapScreen(
  Widget child, {
  required _FakeCommunicationRepository repo,
  AppUser? user = _parentUser,
}) {
  return ProviderScope(
    overrides: [
      envConfigProvider.overrideWithValue(_testConfig()),
      currentAppUserProvider.overrideWith(() => _TestAppUserNotifier(user)),
      communicationRepositoryProvider.overrideWithValue(repo),
    ],
    child: MaterialApp(
      theme: UserTheme.light,
      darkTheme: UserTheme.dark,
      home: child,
    ),
  );
}

void main() {
  group('Milestone 3E — RBAC, Privacy & Route Isolation', () {
    test(
        'enforces strict Parent vs Teacher isolation on all Milestone 3E routes',
        () {
      const parentRoutes = [
        UserRoutePaths.parentMessages,
        '/parent/messages/conv-1',
        UserRoutePaths.parentNotifications,
        UserRoutePaths.parentSupport,
        '/parent/support/ticket-1',
        UserRoutePaths.parentReviews,
        UserRoutePaths.parentSettings,
        UserRoutePaths.parentPrivacy,
        UserRoutePaths.parentTerms,
      ];
      const teacherRoutes = [
        UserRoutePaths.teacherMessages,
        '/teacher/messages/conv-1',
        UserRoutePaths.teacherNotifications,
        UserRoutePaths.teacherSupport,
        '/teacher/support/ticket-1',
        UserRoutePaths.teacherReviews,
        UserRoutePaths.teacherSettings,
        UserRoutePaths.teacherPrivacy,
        UserRoutePaths.teacherTerms,
      ];

      for (final path in [...parentRoutes, ...teacherRoutes]) {
        expect(resolveUserAppRedirect(null, path), SharedRoutePaths.signIn);
      }

      for (final path in parentRoutes) {
        expect(resolveUserAppRedirect(_parentUser, path), isNull);
        expect(
          resolveUserAppRedirect(_teacherUser, path),
          UserRoutePaths.teacherHome,
        );
      }

      for (final path in teacherRoutes) {
        expect(resolveUserAppRedirect(_teacherUser, path), isNull);
        expect(
          resolveUserAppRedirect(_parentUser, path),
          UserRoutePaths.parentHome,
        );
      }

      const suspended = AppUser(
        id: 'susp-1',
        email: 'susp@example.com',
        roles: [UserRole.teacher],
        activeUserRole: UserRole.teacher,
        status: AccountStatus.suspended,
      );
      expect(
        resolveUserAppRedirect(suspended, UserRoutePaths.teacherMessages),
        UserRoutePaths.accountBlocked,
      );
    });

    test(
        'fails closed when dual-role user in Parent mode accesses Teacher providers',
        () async {
      final repo = _FakeCommunicationRepository();
      final container = ProviderContainer(
        overrides: [
          currentAppUserProvider.overrideWith(
            () => _TestAppUserNotifier(_dualRoleInParentMode),
          ),
          communicationRepositoryProvider.overrideWithValue(repo),
        ],
      );
      addTearDown(container.dispose);

      await expectLater(
        container.read(conversationsProvider(UserRole.teacher).future),
        throwsA(
          isA<CommunicationApiException>()
              .having((e) => e.code, 'code', 'ACTIVE_ROLE_MISMATCH')
              .having((e) => e.statusCode, 'statusCode', 403),
        ),
      );
      await expectLater(
        container.read(reviewsOverviewProvider(UserRole.teacher).future),
        throwsA(
          isA<CommunicationApiException>()
              .having((e) => e.code, 'code', 'ACTIVE_ROLE_MISMATCH'),
        ),
      );
    });
  });

  group('Milestone 3E — Messaging & Chat States', () {
    testWidgets(
      'Conversations list renders unread indicators and empty state cleanly',
      (tester) async {
        final repo = _FakeCommunicationRepository();
        await tester.pumpWidget(
          _wrapScreen(
            const ConversationsListScreen(
              role: UserRole.parent,
              activeRoutePath: UserRoutePaths.parentMessages,
            ),
            repo: repo,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Parent Messages'), findsOneWidget);
        expect(find.text('Aarav Sharma (Tutor)'), findsOneWidget);
        expect(find.text('Grade 10 · CBSE'), findsOneWidget);
        expect(find.text('Unread'), findsOneWidget);
        expect(find.text('Read'), findsOneWidget);

        repo.conversations = const <ConversationSummary>[];
        await tester.tap(find.text('Refresh'));
        await tester.pumpAndSettle();
        expect(find.text('No Conversations Yet'), findsOneWidget);
      },
    );

    testWidgets(
      'Chat screen marks thread read and handles Sending, Sent, Read, Failed, Retry, and Dismiss states',
      (tester) async {
        tester.view.physicalSize = const Size(900, 1200);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        final completer = Completer<ChatMessage>();
        final repo = _FakeCommunicationRepository()..sendCompleter = completer;

        await tester.pumpWidget(
          _wrapScreen(
            const ConversationChatScreen(
              conversationId: 'conv-1',
              role: UserRole.parent,
            ),
            repo: repo,
          ),
        );
        await tester.pumpAndSettle();

        expect(repo.markedConversationsRead, contains('conv-1'));
        // msg-1 (10:05) <= otherParticipantLastReadAt (10:15) -> Read
        expect(find.text('Read'), findsOneWidget);
        // msg-3 (10:45) > otherParticipantLastReadAt (10:15) -> Sent
        expect(find.text('Sent'), findsOneWidget);

        // Blank send rejected cleanly.
        final sendButton = find.widgetWithText(PrimaryButton, 'Send Message');
        await tester.ensureVisible(sendButton);
        await tester.tap(sendButton);
        await tester.pumpAndSettle();
        expect(
          find.text('Enter a non-empty message before sending.'),
          findsOneWidget,
        );

        // Optimistic Sending... state shown while awaiting server ack.
        await tester.enterText(
          find.widgetWithText(AppTextField, 'Message'),
          'Sharing updated math syllabus notes.',
        );
        await tester.tap(sendButton);
        await tester.pump();
        expect(find.text('Sending...'), findsOneWidget);
        expect(
          find.text('Sharing updated math syllabus notes.'),
          findsOneWidget,
        );

        // Complete server insert -> transitions cleanly to Sent.
        completer.complete(
          ChatMessage(
            id: 'msg-ack-1',
            conversationId: 'conv-1',
            senderId: 'parent-1',
            body: 'Sharing updated math syllabus notes.',
            createdAt: DateTime.utc(2026, 6, 1, 11),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Sending...'), findsNothing);

        // Simulate failed send -> Failed badge + Retry recovery.
        repo
          ..sendCompleter = null
          ..nextSendError = const CommunicationApiException(
            'Network interruption.',
            code: 'NETWORK_ERROR',
          );
        await tester.enterText(
          find.widgetWithText(AppTextField, 'Message'),
          'Retryable message',
        );
        await tester.tap(sendButton);
        await tester.pumpAndSettle();
        expect(find.text('Failed'), findsOneWidget);
        expect(find.text('Retry'), findsOneWidget);

        repo.nextSendError = null;
        await tester.ensureVisible(find.text('Retry'));
        await tester.tap(find.text('Retry'));
        await tester.pumpAndSettle();
        expect(find.text('Failed'), findsNothing);
        expect(find.text('Retryable message'), findsOneWidget);
      },
    );
  });

  group('Milestone 3E — Notifications, Support, Reviews & Settings', () {
    testWidgets(
      'Teacher Notifications supports filters, Mark Read, Mark Unread, Mark All Read, and Dismiss',
      (tester) async {
        final repo = _FakeCommunicationRepository();
        await tester.pumpWidget(
          _wrapScreen(
            const TeacherNotificationsScreen(),
            repo: repo,
            user: _teacherUser,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('1 Unread'), findsOneWidget);
        expect(find.text('New Match Assigned'), findsOneWidget);
        expect(find.text('Unlock Payment Confirmed'), findsOneWidget);

        // Filter by Unread.
        await tester.tap(find.widgetWithText(ChoiceChip, 'Unread'));
        await tester.pumpAndSettle();
        expect(find.text('New Match Assigned'), findsOneWidget);
        expect(find.text('Unlock Payment Confirmed'), findsNothing);

        // Mark Read -> clears Unread chip view & allows Read toggle back.
        await tester.tap(find.text('Mark Read'));
        await tester.pumpAndSettle();
        expect(repo.notificationReadUpdates.first.markRead, isTrue);

        await tester.tap(find.widgetWithText(ChoiceChip, 'Read'));
        await tester.pumpAndSettle();
        expect(find.text('Mark Unread'), findsWidgets);

        await tester.ensureVisible(find.text('Mark Unread').first);
        await tester.tap(find.text('Mark Unread').first);
        await tester.pumpAndSettle();
        expect(repo.notificationReadUpdates.last.markRead, isFalse);

        // Mark All Read updates remaining unread rows cleanly.
        await tester.ensureVisible(find.text('Mark All Read'));
        await tester.tap(find.text('Mark All Read'));
        await tester.pumpAndSettle();
        expect(repo.markAllReadCalled, isTrue);

        // Dismiss deletes item.
        await tester.ensureVisible(find.text('Dismiss').first);
        await tester.tap(find.text('Dismiss').first);
        await tester.pumpAndSettle();
        expect(repo.deletedNotificationIds.length, 1);
      },
    );

    testWidgets(
      'Support Tickets creates ticket and displays read-only ticket detail',
      (tester) async {
        tester.view.physicalSize = const Size(900, 1200);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        final repo = _FakeCommunicationRepository();
        await tester.pumpWidget(
          _wrapScreen(
            const SupportTicketsScreen(role: UserRole.parent),
            repo: repo,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Question about demo schedule'), findsOneWidget);

        await tester.tap(find.text('New Ticket'));
        await tester.pumpAndSettle();

        await tester.enterText(
          find.widgetWithText(AppTextField, 'Subject'),
          'Payment confirmation delay',
        );
        await tester.enterText(
          find.widgetWithText(AppTextField, 'Description'),
          'Order captured at gateway; awaiting unlock refresh.',
        );
        await tester.tap(find.widgetWithText(ChoiceChip, 'Urgent'));
        await tester.pumpAndSettle();

        await tester.ensureVisible(find.text('Submit Ticket'));
        await tester.tap(find.text('Submit Ticket'));
        await tester.pumpAndSettle();

        expect(repo.lastCreatedTicketPriority, SupportTicketPriority.urgent);
        expect(find.text('Payment confirmation delay'), findsOneWidget);

        await tester.pumpWidget(
          _wrapScreen(
            const SupportTicketDetailScreen(
              ticketId: 'ticket-1',
              role: UserRole.parent,
            ),
            repo: repo,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Question about demo schedule'), findsOneWidget);
        expect(find.text('Support Coordinator Assigned'), findsOneWidget);
        expect(find.text('Support Workflow Status'), findsOneWidget);
      },
    );

    testWidgets(
      'Reviews view displays C-05 policy, published list, and submits unpublished review',
      (tester) async {
        tester.view.physicalSize = const Size(900, 1200);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        final repo = _FakeCommunicationRepository();
        await tester.pumpWidget(
          _wrapScreen(
            const ReviewsScreen(role: UserRole.parent),
            repo: repo,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Pre-Moderated Review Policy (C-05)'), findsOneWidget);
        expect(find.text('4.5 / 5.0 Published Rating'), findsOneWidget);
        expect(
          find.text('Very clear explanation of CBSE Mathematics.'),
          findsOneWidget,
        );

        await tester.tap(find.widgetWithText(ChoiceChip, 'Write Review'));
        await tester.pumpAndSettle();
        await tester.tap(find.widgetWithText(ChoiceChip, '4 ★'));
        await tester.enterText(
          find.widgetWithText(AppTextField, 'Review Comment (Optional)'),
          'Helpful session structure.',
        );
        await tester.ensureVisible(find.text('Submit Review for Moderation'));
        await tester.tap(find.text('Submit Review for Moderation'));
        await tester.pumpAndSettle();

        expect(repo.lastSubmittedRating, 4);
        expect(repo.lastSubmittedPublishedFlag, isFalse);
        expect(find.text('Pending Moderation (C-05)'), findsOneWidget);
      },
    );

    testWidgets(
      'Settings switches theme live and Legal screens render Privacy & Terms cleanly',
      (tester) async {
        final repo = _FakeCommunicationRepository();
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              envConfigProvider.overrideWithValue(_testConfig()),
              currentAppUserProvider.overrideWith(
                () => _TestAppUserNotifier(_parentUser),
              ),
              communicationRepositoryProvider.overrideWithValue(repo),
            ],
            child: const UserApp(),
          ),
        );
        await tester.pumpAndSettle();

        // Navigate via Profile -> App Settings.
        await tester.tap(find.text('Profile'));
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.text('App Settings'));
        await tester.tap(find.text('App Settings'));
        await tester.pumpAndSettle();

        expect(find.text('Account & Role Settings'), findsOneWidget);
        expect(find.text('DEVELOPMENT'), findsOneWidget);

        await tester.ensureVisible(find.text('Dark'));
        await tester.tap(find.text('Dark'));
        await tester.pumpAndSettle();

        final container = ProviderScope.containerOf(
          tester.element(find.byType(AppSettingsScreen)),
        );
        expect(container.read(appThemeModeProvider), ThemeMode.dark);

        // Open Privacy Policy -> switch to Terms of Service.
        await tester.ensureVisible(find.text('Privacy Policy'));
        await tester.tap(find.text('Privacy Policy'));
        await tester.pumpAndSettle();
        expect(
          find.text('1. Parent & Contact Information Protection'),
          findsOneWidget,
        );

        await tester.tap(find.text('View Terms of Service'));
        await tester.pumpAndSettle();
        expect(
          find.text('4. Pre-Moderated Reviews (C-05) & Support'),
          findsOneWidget,
        );
      },
    );
  });

  group('Milestone 3E — Responsive Layout Verification', () {
    for (final viewport in [
      (label: 'Mobile', size: const Size(390, 844)),
      (label: 'Tablet', size: const Size(800, 1024)),
      (label: 'Desktop', size: const Size(1280, 800)),
    ]) {
      testWidgets(
        'renders all Milestone 3E screens cleanly on ${viewport.label} without overflow',
        (tester) async {
          tester.view.physicalSize = viewport.size;
          tester.view.devicePixelRatio = 1.0;
          addTearDown(tester.view.resetPhysicalSize);

          final repo = _FakeCommunicationRepository();
          final screens = <Widget>[
            const ConversationsListScreen(
              role: UserRole.parent,
              activeRoutePath: UserRoutePaths.parentMessages,
            ),
            const ConversationChatScreen(
              conversationId: 'conv-1',
              role: UserRole.parent,
            ),
            const TeacherNotificationsScreen(),
            const SupportTicketsScreen(role: UserRole.teacher),
            const SupportTicketDetailScreen(
              ticketId: 'ticket-1',
              role: UserRole.teacher,
            ),
            const ReviewsScreen(role: UserRole.teacher),
            const AppSettingsScreen(role: UserRole.teacher),
            const LegalDocumentScreen(
              type: LegalDocumentType.privacyPolicy,
              role: UserRole.teacher,
            ),
          ];

          for (final screen in screens) {
            await tester.pumpWidget(
              _wrapScreen(
                screen,
                repo: repo,
                user: screen is ConversationsListScreen ||
                        screen is ConversationChatScreen
                    ? _parentUser
                    : _teacherUser,
              ),
            );
            await tester.pumpAndSettle();
            expect(
              tester.takeException(),
              isNull,
              reason:
                  'Unexpected overflow/exception on ${viewport.label} for ${screen.runtimeType}',
            );
          }
        },
      );
    }
  });
}
