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
import 'package:user_app/features/parent/application/parent_providers.dart';
import 'package:user_app/features/parent/domain/parent_models.dart';
import 'package:user_app/features/parent/presentation/parent_notifications_screen.dart';

class _TestUserNotifier extends CurrentAppUserNotifier {
  _TestUserNotifier(this._user);
  final AppUser? _user;

  @override
  AppUser? build() => _user;
}

const _qaParent = AppUser(
  id: 'parent-4c-1',
  email: 'parent.4c@example.com',
  fullName: 'Meera Kapoor',
  roles: [UserRole.parent],
  activeUserRole: UserRole.parent,
);

List<UserNotificationItem> _sampleNotifications() {
  final now = DateTime.now().toUtc();
  return [
    UserNotificationItem(
      id: 'n1',
      type: 'match_assigned',
      title: 'New Tutor Match Available',
      body:
          'A verified tutor was matched to your Class 10 Mathematics request.',
      createdAt: now.subtract(const Duration(minutes: 4)),
    ),
    UserNotificationItem(
      id: 'n2',
      type: 'class_reminder',
      title: 'Demo Class Reminder',
      body: 'Your demo session is scheduled for this evening at 5:00 PM.',
      createdAt: now.subtract(const Duration(hours: 1)),
    ),
    UserNotificationItem(
      id: 'n3',
      type: 'payment_captured',
      title: 'Contact Unlock Confirmed',
      body: 'Your payment receipt is now available in your payment history.',
      readAt: now.subtract(const Duration(hours: 2)),
      createdAt: now.subtract(const Duration(hours: 3)),
    ),
    UserNotificationItem(
      id: 'n4',
      type: 'message_received',
      title: 'New Message Received',
      body: 'You have an update inside your active conversation thread.',
      readAt: now.subtract(const Duration(hours: 4)),
      createdAt: now.subtract(const Duration(hours: 5)),
    ),
    UserNotificationItem(
      id: 'n5',
      type: 'requirement_update',
      title: 'Requirement Published',
      body: 'Your tuition requirement is now live for nearby verified tutors.',
      readAt: now.subtract(const Duration(days: 1)),
      createdAt: now.subtract(const Duration(days: 1, hours: 2)),
    ),
  ];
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

Widget _wrapScreen({GlobalKey? key, List<UserNotificationItem>? items}) {
  final feed = items ?? _sampleNotifications();
  return ProviderScope(
    overrides: [
      envConfigProvider.overrideWithValue(
        EnvConfig.validated(
          environment: AppEnvironment.development,
          supabaseUrl: 'https://test.supabase.co',
          supabaseAnonKey: 'test-anon-key',
        ),
      ),
      currentAppUserProvider.overrideWith(() => _TestUserNotifier(_qaParent)),
      parentNotificationsProvider.overrideWith((_) async => feed),
    ],
    child: MaterialApp(
      theme: UserTheme.light,
      debugShowCheckedModeBanner: false,
      home: key != null
          ? RepaintBoundary(key: key, child: const ParentNotificationsScreen())
          : const ParentNotificationsScreen(),
    ),
  );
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

  await tester.pumpWidget(_wrapScreen(key: boundaryKey));
  await tester.pumpAndSettle();

  await tester.runAsync(() async {
    final boundary = boundaryKey.currentContext!.findRenderObject()!
        as RenderRepaintBoundary;
    final image = await boundary.toImage(pixelRatio: 2.0);
    final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
    final outFile = File('../../docs/visual-qa/phase-4c/$fileName');
    outFile.parent.createSync(recursive: true);
    await outFile.writeAsBytes(byteData!.buffer.asUint8List());
    image.dispose();
  });
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await _loadRealFonts();
  });

  testWidgets('Phase 4C renders real category counts & filters accurately',
      (tester) async {
    tester.view.physicalSize = const Size(393, 852);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(_wrapScreen());
    await tester.pumpAndSettle();

    expect(find.text('Notifications'), findsOneWidget);
    expect(find.text('All (5)'), findsOneWidget);
    expect(find.text('Matches (1)'), findsOneWidget);
    expect(find.text('Classes (1)'), findsOneWidget);
    expect(find.text('Payments (1)'), findsOneWidget);
    expect(find.text('Updates (2)'), findsOneWidget);
    expect(find.text('Notification Settings'), findsOneWidget);

    // Zero hardcoded Ref 29 sample values.
    expect(find.textContaining('Amit Kumar'), findsNothing);
    expect(find.textContaining('₹2,800'), findsNothing);
    expect(find.text('Pay Now'), findsNothing);
    expect(find.text('View Report'), findsNothing);
    expect(find.text('Give Rating'), findsNothing);

    // Filtering works cleanly.
    await tester.tap(find.text('Payments (1)'));
    await tester.pumpAndSettle();
    expect(find.text('Contact Unlock Confirmed'), findsOneWidget);
    expect(find.text('New Tutor Match Available'), findsNothing);
  });

  testWidgets('Capture Ref 29 Notifications @ 360x800', (tester) async {
    await _captureViewport(
      tester: tester,
      width: 360,
      height: 800,
      fileName: '29_notifications_360x800.png',
    );
  });

  testWidgets('Capture Ref 29 Notifications @ 393x852', (tester) async {
    await _captureViewport(
      tester: tester,
      width: 393,
      height: 852,
      fileName: '29_notifications_393x852.png',
    );
  });

  testWidgets('Capture Ref 29 Notifications @ 430x932', (tester) async {
    await _captureViewport(
      tester: tester,
      width: 430,
      height: 932,
      fileName: '29_notifications_430x932.png',
    );
  });
}
