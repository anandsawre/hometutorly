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
import 'package:user_app/features/parent_extras/presentation/parent_info_feedback_screens.dart';
import 'package:user_app/features/parent_extras/presentation/parent_preference_security_screens.dart';
import 'package:user_app/features/parent_extras/presentation/parent_referral_screens.dart';

const _qaOutRoot = '../../docs/visual-qa/phase-3h-8-screens';

const _viewports = <(String, Size)>[
  ('360x800', Size(360, 800)),
  ('393x852', Size(393, 852)),
  ('430x932', Size(430, 932)),
];

EnvConfig _testConfig() => EnvConfig.validated(
      environment: AppEnvironment.development,
      supabaseUrl: 'https://test.supabase.co',
      supabaseAnonKey: 'test-anon-key',
    );

class _FakeUserNotifier extends CurrentAppUserNotifier {
  _FakeUserNotifier(this._user);

  final AppUser? _user;

  @override
  AppUser? build() => _user;

  @override
  Future<AppUser?> refresh() async => state;
}

const _parentUser = AppUser(
  id: 'parent-qa',
  fullName: 'Nisha Gupta',
  email: 'nisha@example.com',
  roles: [UserRole.parent],
  activeUserRole: UserRole.parent,
);

Future<void> _loadFonts() async {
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

Future<void> _capture(
  WidgetTester tester, {
  required Widget widget,
  required Size size,
  required String filename,
}) async {
  await tester.binding.setSurfaceSize(size);
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(() async {
    await tester.binding.setSurfaceSize(null);
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });

  final key = GlobalKey();
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        envConfigProvider.overrideWithValue(_testConfig()),
        currentAppUserProvider
            .overrideWith(() => _FakeUserNotifier(_parentUser)),
      ],
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: UserTheme.light,
        home: RepaintBoundary(key: key, child: widget),
      ),
    ),
  );
  await tester.pumpAndSettle(const Duration(milliseconds: 250));

  expect(tester.takeException(), isNull, reason: 'No overflow on $filename');

  await tester.runAsync(() async {
    final boundary =
        key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final image = await boundary.toImage();
    final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    final bytes = byteData!.buffer.asUint8List();

    final file = File('$_qaOutRoot/$filename');
    await file.parent.create(recursive: true);
    await file.writeAsBytes(bytes);
    expect(bytes.length, greaterThan(5000));
  });
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await _loadFonts();
  });

  final screens = <(String, Widget)>[
    ('01_refer_and_earn', const ParentReferAndEarnScreen()),
    ('02_referral_history', const ParentReferralHistoryScreen()),
    ('03_about_home_tutorly', const ParentAboutScreen()),
    ('04_app_feedback', const ParentAppFeedbackScreen()),
    ('05_app_update', const ParentAppUpdateScreen()),
    ('06_notification_settings', const ParentNotificationSettingsScreen()),
    ('07_language_settings', const ParentLanguageSettingsScreen()),
    ('08_security_settings', const ParentSecuritySettingsScreen()),
  ];

  for (final (slug, widget) in screens) {
    for (final (vpLabel, vpSize) in _viewports) {
      testWidgets('Capture $slug @ $vpLabel', (tester) async {
        await _capture(
          tester,
          widget: widget,
          size: vpSize,
          filename: '${slug}_$vpLabel.png',
        );
      });
    }
  }
}
