import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hometutorly_auth/hometutorly_auth.dart';
import 'package:hometutorly_core/hometutorly_core.dart';
import 'package:hometutorly_models/hometutorly_models.dart';
import 'package:user_app/app/theme/user_theme.dart';
import 'package:user_app/core/config_provider.dart';
import 'package:user_app/features/communication/data/communication_repository.dart';
import 'package:user_app/features/communication/domain/communication_models.dart';
import 'package:user_app/features/communication/presentation/conversation_chat_screen.dart';

class _TestUserNotifier extends CurrentAppUserNotifier {
  _TestUserNotifier(this._user);
  final AppUser? _user;

  @override
  AppUser? build() => _user;
}

class _QaChatRepo implements CommunicationRepository {
  _QaChatRepo(this._detail);

  final ConversationDetail _detail;

  @override
  Future<ConversationDetail> loadConversationDetail({
    required String conversationId,
    required UserRole role,
  }) async =>
      _detail;

  @override
  Stream<List<ChatMessage>> watchMessages(String conversationId) =>
      const Stream<List<ChatMessage>>.empty();

  @override
  Future<void> markConversationRead(String conversationId) async {}

  @override
  Future<ChatMessage> sendMessage({
    required String conversationId,
    required String body,
  }) async {
    return ChatMessage(
      id: 'msg-sent-new',
      conversationId: conversationId,
      senderId: 'parent-qa-1',
      body: body,
      createdAt: DateTime.now().toUtc(),
    );
  }

  @override
  Future<List<ConversationSummary>> listConversations({
    required UserRole role,
  }) async =>
      [_detail.summary];

  @override
  Future<List<PlatformNotificationItem>> loadNotifications() async => const [];

  @override
  Future<void> setNotificationReadState({
    required String notificationId,
    required bool markRead,
  }) async {}

  @override
  Future<void> markAllNotificationsRead() async {}

  @override
  Future<void> deleteNotification(String notificationId) async {}

  @override
  Future<List<SupportTicket>> listSupportTickets() async => const [];

  @override
  Future<SupportTicket> loadSupportTicketDetail(String ticketId) =>
      throw UnimplementedError();

  @override
  Future<SupportTicket> createSupportTicket({
    required String subject,
    required String description,
    required SupportTicketPriority priority,
  }) =>
      throw UnimplementedError();

  @override
  Future<ReviewsOverview> loadReviewsOverview({required UserRole role}) =>
      throw UnimplementedError();

  @override
  Future<ReviewRecord> submitReview({
    required String matchId,
    required String revieweeId,
    required int rating,
    String? comment,
  }) =>
      throw UnimplementedError();
}

const _qaParent = AppUser(
  id: 'parent-qa-1',
  email: 'parent.qa@example.com',
  fullName: 'Meera Kapoor',
  roles: [UserRole.parent],
  activeUserRole: UserRole.parent,
);

ConversationDetail _sampleDetail() {
  final today = DateTime.now().toUtc();
  final base = DateTime.utc(today.year, today.month, today.day, 9, 32);

  return ConversationDetail(
    currentUserId: 'parent-qa-1',
    summary: ConversationSummary(
      id: 'conv-qa-1',
      matchId: 'match-qa-1',
      participantLabel: 'Raghav Mehta',
      matchStatus: 'contact_unlocked',
      requirementLabel: 'Class 10 · Maths, Science',
      createdAt: base,
      currentUserId: 'parent-qa-1',
      otherParticipantLastReadAt: base.add(const Duration(minutes: 12)),
    ),
    messages: [
      ChatMessage(
        id: 'm1',
        conversationId: 'conv-qa-1',
        senderId: 'teacher-qa-1',
        body:
            'Hi! I have received your tuition request for Class 10 Maths & Science.',
        createdAt: base,
      ),
      ChatMessage(
        id: 'm2',
        conversationId: 'conv-qa-1',
        senderId: 'parent-qa-1',
        body:
            'Hello Sir! Are you available on Mon, Tue, Thu and Fri in the evening?',
        createdAt: base.add(const Duration(minutes: 4)),
      ),
      ChatMessage(
        id: 'm3',
        conversationId: 'conv-qa-1',
        senderId: 'teacher-qa-1',
        body:
            'Yes, evening slots from 5:00 PM to 7:00 PM are open for a demo class.',
        createdAt: base.add(const Duration(minutes: 6)),
      ),
      ChatMessage(
        id: 'm4',
        conversationId: 'conv-qa-1',
        senderId: 'parent-qa-1',
        body:
            'Great, let us coordinate the demo timing once we confirm the syllabus.',
        createdAt: base.add(const Duration(minutes: 15)),
      ),
    ],
  );
}

Future<void> _loadRealFonts() async {
  const fontDir = '../../packages/hometutorly_design_system/assets/fonts';
  const files = <String>[
    '$fontDir/PlusJakartaSans-Regular.ttf',
    '$fontDir/PlusJakartaSans-Medium.ttf',
    '$fontDir/PlusJakartaSans-SemiBold.ttf',
    '$fontDir/PlusJakartaSans-Bold.ttf',
    '$fontDir/PlusJakartaSans-ExtraBold.ttf',
  ];

  for (final family in const <String>[
    'Plus Jakarta Sans',
    'packages/hometutorly_design_system/Plus Jakarta Sans',
  ]) {
    final loader = FontLoader(family);
    for (final path in files) {
      final bytes = await File(path).readAsBytes();
      loader.addFont(
        Future<ByteData>.value(
          ByteData.sublistView(Uint8List.fromList(bytes)),
        ),
      );
    }
    await loader.load();
  }

  const materialIconsPath =
      r'C:\src\flutter\bin\cache\artifacts\material_fonts\MaterialIcons-Regular.otf';
  final iconFile = File(materialIconsPath);
  if (await iconFile.exists()) {
    final iconBytes = await iconFile.readAsBytes();
    final iconLoader = FontLoader('MaterialIcons')
      ..addFont(
        Future<ByteData>.value(
          ByteData.sublistView(Uint8List.fromList(iconBytes)),
        ),
      );
    await iconLoader.load();
  }
}

Future<void> _captureViewport({
  required WidgetTester tester,
  required double width,
  required double height,
  required String fileName,
}) async {
  final boundaryKey = GlobalKey();
  tester.view.physicalSize = Size(width, height);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });

  final repo = _QaChatRepo(_sampleDetail());

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        envConfigProvider.overrideWithValue(
          EnvConfig.validated(
            environment: AppEnvironment.development,
            supabaseUrl: 'https://test.supabase.co',
            supabaseAnonKey: 'test-anon-key',
          ),
        ),
        currentAppUserProvider.overrideWith(() => _TestUserNotifier(_qaParent)),
        communicationRepositoryProvider.overrideWithValue(repo),
      ],
      child: MaterialApp(
        theme: UserTheme.light,
        debugShowCheckedModeBanner: false,
        home: RepaintBoundary(
          key: boundaryKey,
          child: const ConversationChatScreen(
            conversationId: 'conv-qa-1',
            role: UserRole.parent,
          ),
        ),
      ),
    ),
  );

  await tester.pumpAndSettle();

  await tester.runAsync(() async {
    final boundary = boundaryKey.currentContext!.findRenderObject()!
        as RenderRepaintBoundary;
    final image = await boundary.toImage(pixelRatio: 2.0);
    final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
    final outFile = File('../../docs/visual-qa/phase-4b/$fileName');
    outFile.parent.createSync(recursive: true);
    await outFile.writeAsBytes(byteData!.buffer.asUint8List());
    image.dispose();
  });
}

void main() {
  setUpAll(_loadRealFonts);

  testWidgets('Phase 4B chat renders real data without fake presence/ratings',
      (tester) async {
    tester.view.physicalSize = const Size(393, 852);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final repo = _QaChatRepo(_sampleDetail());
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          envConfigProvider.overrideWithValue(
            EnvConfig.validated(
              environment: AppEnvironment.development,
              supabaseUrl: 'https://test.supabase.co',
              supabaseAnonKey: 'test-anon-key',
            ),
          ),
          currentAppUserProvider
              .overrideWith(() => _TestUserNotifier(_qaParent)),
          communicationRepositoryProvider.overrideWithValue(repo),
        ],
        child: MaterialApp(
          theme: UserTheme.light,
          home: const ConversationChatScreen(
            conversationId: 'conv-qa-1',
            role: UserRole.parent,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Raghav Mehta'), findsOneWidget);
    expect(find.text('Matched Tutor'), findsOneWidget);
    expect(find.text('View Profile'), findsOneWidget);
    expect(find.text('Today'), findsOneWidget);
    expect(find.text('Confirm Meeting'), findsOneWidget);
    expect(find.text('Share Location'), findsOneWidget);
    expect(find.text('Share Books List'), findsOneWidget);
    expect(find.text('Read'), findsOneWidget);
    expect(find.text('Sent'), findsOneWidget);

    // Must never display fabricated Ref 22 sample values.
    expect(find.textContaining('Amit Kumar'), findsNothing);
    expect(find.textContaining('126 reviews'), findsNothing);
    expect(find.textContaining('Usually replies'), findsNothing);
    expect(find.textContaining('Request Accepted'), findsNothing);

    // Quick action shows honest unavailable notice instead of faking.
    await tester.tap(find.text('Confirm Meeting'));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('not available yet'),
      findsOneWidget,
    );
  });

  testWidgets('Capture Ref 22 Messages & Chat @ 360x800', (tester) async {
    await _captureViewport(
      tester: tester,
      width: 360,
      height: 800,
      fileName: '22_messages_chat_360x800.png',
    );
  });

  testWidgets('Capture Ref 22 Messages & Chat @ 393x852', (tester) async {
    await _captureViewport(
      tester: tester,
      width: 393,
      height: 852,
      fileName: '22_messages_chat_393x852.png',
    );
  });

  testWidgets('Capture Ref 22 Messages & Chat @ 430x932', (tester) async {
    await _captureViewport(
      tester: tester,
      width: 430,
      height: 932,
      fileName: '22_messages_chat_430x932.png',
    );
  });
}
