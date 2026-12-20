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
import 'package:hometutorly_routing/hometutorly_routing.dart';
import 'package:user_app/app/app.dart';
import 'package:user_app/app/router/user_router.dart';
import 'package:user_app/app/theme/user_theme.dart';
import 'package:user_app/core/config_provider.dart';
import 'package:user_app/features/authentication/presentation/onboarding_screen.dart';
import 'package:user_app/features/authentication/presentation/splash_screen.dart';
import 'package:user_app/features/authentication/presentation/welcome_screen.dart';

const _qaOutRoot = '../../docs/visual-qa/phase-1';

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

class _EntryTestUserNotifier extends CurrentAppUserNotifier {
  _EntryTestUserNotifier(this._initial);

  final AppUser? _initial;

  @override
  AppUser? build() => _initial;

  @override
  Future<AppUser?> refresh() async => state;
}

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

Future<void> _precacheEntryAssets(
  WidgetTester tester,
  BuildContext context,
) async {
  await tester.runAsync(() async {
    await precacheImage(
      const AssetImage('assets/images/parent_child_studying.jpg'),
      context,
    );
    await precacheImage(
      const AssetImage('assets/images/onboarding_1_hero.png'),
      context,
    );
    await precacheImage(
      const AssetImage('assets/images/onboarding_2_hero.png'),
      context,
    );
    await precacheImage(
      const AssetImage('assets/images/mother_daughter_laptop.jpg'),
      context,
    );
    await precacheImage(
      const AssetImage('assets/images/female_teacher_books.png'),
      context,
    );
  });
}

Future<void> _captureWidget(
  WidgetTester tester, {
  required Widget widget,
  required Size size,
  required String filename,
  bool onboardingCompleted = false,
}) async {
  final boundaryKey = GlobalKey();
  await tester.binding.setSurfaceSize(size);
  tester.view.devicePixelRatio = 1.0;
  tester.view.physicalSize = size;
  addTearDown(() async {
    await tester.binding.setSurfaceSize(null);
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        envConfigProvider.overrideWithValue(_testConfig()),
        currentAppUserProvider.overrideWith(() => _EntryTestUserNotifier(null)),
        onboardingIntroCompletedProvider
            .overrideWith((_) => onboardingCompleted),
      ],
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: UserTheme.light,
        home: RepaintBoundary(
          key: boundaryKey,
          child: widget,
        ),
      ),
    ),
  );
  await tester.pump();
  await _precacheEntryAssets(tester, boundaryKey.currentContext!);
  await tester.pumpAndSettle(const Duration(milliseconds: 250));

  expect(tester.takeException(), isNull, reason: 'No overflow on $filename');

  await tester.runAsync(() async {
    final boundary = boundaryKey.currentContext!.findRenderObject()!
        as RenderRepaintBoundary;
    final image = await boundary.toImage();
    final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    final bytes = byteData!.buffer.asUint8List();

    final outFile = File('$_qaOutRoot/$filename');
    await outFile.parent.create(recursive: true);
    await outFile.writeAsBytes(bytes);
    expect(bytes.length, greaterThan(5000));
  });
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(_loadFonts);

  group('Phase 1 Entry Flow & Role Selection Navigation', () {
    test('resolveUserAppRedirect allows onboardingIntro for guests', () {
      expect(
        resolveUserAppRedirect(null, UserRoutePaths.onboardingIntro),
        isNull,
      );
      expect(
        resolveUserAppRedirect(null, UserRoutePaths.splash),
        isNull,
      );
      expect(
        resolveUserAppRedirect(null, UserRoutePaths.welcome),
        isNull,
      );
      expect(
        resolveUserAppRedirect(null, UserRoutePaths.parentHome),
        SharedRoutePaths.signIn,
      );
    });

    testWidgets(
      'Splash -> Onboarding 1 -> Onboarding 2 -> Role Selection -> Teacher Register',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(393, 852));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        final container = ProviderContainer(
          overrides: [
            envConfigProvider.overrideWithValue(_testConfig()),
            currentAppUserProvider
                .overrideWith(() => _EntryTestUserNotifier(null)),
          ],
        );
        addTearDown(container.dispose);

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: const UserApp(),
          ),
        );
        await tester.pump();

        // Screen 1: Splash / Brand Intro.
        expect(
          find.text('Find Verified Home Tutors\nfor Your Child'),
          findsOneWidget,
        );
        expect(find.text('Verified\nTutors'), findsOneWidget);
        expect(find.text('Nearby\nMatching'), findsOneWidget);
        expect(find.text('Safe &\nReliable'), findsOneWidget);
        expect(find.text('All Classes\n& Subjects'), findsOneWidget);

        // Auto-transition after brand intro delay to Onboarding 1.
        await tester.pump(const Duration(milliseconds: 1700));
        await tester.pumpAndSettle();

        // Screen 2: Onboarding 1.
        expect(find.text('Skip'), findsOneWidget);
        expect(find.text('Near Your\nLocation'), findsOneWidget);
        expect(find.text('Next'), findsOneWidget);

        // Next -> Onboarding 2.
        await tester.tap(find.text('Next'));
        await tester.pumpAndSettle();
        expect(
          find.text(
            'Verified tutors, secure contact\nand transparent process.',
          ),
          findsOneWidget,
        );
        expect(find.text('Quick\nMatching'), findsOneWidget);

        // Back -> Onboarding 1, then Next back to Onboarding 2.
        await tester.tap(find.byTooltip('Back'));
        await tester.pumpAndSettle();
        expect(find.text('Near Your\nLocation'), findsOneWidget);

        await tester.tap(find.text('Next'));
        await tester.pumpAndSettle();
        expect(find.text('Quick\nMatching'), findsOneWidget);

        // Next -> Account Role Selection (/welcome).
        await tester.tap(find.text('Next'));
        await tester.pumpAndSettle();
        expect(container.read(onboardingIntroCompletedProvider), isTrue);
        expect(find.text('Join as a Parent or Teacher'), findsOneWidget);
        expect(find.text('Parent'), findsOneWidget);
        expect(find.text('Teacher'), findsOneWidget);

        // Select Teacher card and Continue into Teacher Registration.
        await tester.tap(find.text('Teacher'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Continue'));
        await tester.pumpAndSettle();
        expect(find.text('Teacher Registration'), findsOneWidget);
      },
    );

    testWidgets('Onboarding Skip jumps directly to Account Role Selection',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(393, 852));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final container = ProviderContainer(
        overrides: [
          envConfigProvider.overrideWithValue(_testConfig()),
          currentAppUserProvider
              .overrideWith(() => _EntryTestUserNotifier(null)),
          userInitialRouteProvider
              .overrideWithValue(UserRoutePaths.onboardingIntro),
        ],
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const UserApp(),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Skip'));
      await tester.pumpAndSettle();
      expect(container.read(onboardingIntroCompletedProvider), isTrue);
      expect(find.text('Join as a Parent or Teacher'), findsOneWidget);
    });

    testWidgets(
        'Returning guest after onboarding advances from Splash to Sign In',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(393, 852));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final container = ProviderContainer(
        overrides: [
          envConfigProvider.overrideWithValue(_testConfig()),
          currentAppUserProvider
              .overrideWith(() => _EntryTestUserNotifier(null)),
          onboardingIntroCompletedProvider.overrideWith((_) => true),
        ],
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const UserApp(),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 1700));
      await tester.pumpAndSettle();

      expect(find.text('Sign In with Email'), findsOneWidget);
    });
  });

  group('Phase 1 Responsive Screenshot Capture', () {
    for (final (label, size) in _viewports) {
      testWidgets('splash_$label', (tester) async {
        await _captureWidget(
          tester,
          widget: const SplashScreen(autoNavigateDelay: null),
          size: size,
          filename: '01_splash_$label.png',
        );
      });

      testWidgets('onboarding_1_$label', (tester) async {
        await _captureWidget(
          tester,
          widget: const OnboardingIntroScreen(),
          size: size,
          filename: '02_onboarding_1_$label.png',
        );
      });

      testWidgets('onboarding_2_$label', (tester) async {
        await _captureWidget(
          tester,
          widget: const OnboardingIntroScreen(initialPage: 1),
          size: size,
          filename: '03_onboarding_2_$label.png',
        );
      });

      testWidgets('role_selection_$label', (tester) async {
        await _captureWidget(
          tester,
          widget: const WelcomeScreen(),
          size: size,
          filename: '04_role_selection_$label.png',
        );
      });
    }
  });
}
