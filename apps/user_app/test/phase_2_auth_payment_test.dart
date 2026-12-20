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
import 'package:user_app/app/router/user_router.dart';
import 'package:user_app/app/theme/user_theme.dart';
import 'package:user_app/core/config_provider.dart';
import 'package:user_app/features/authentication/presentation/register_screen.dart';
import 'package:user_app/features/authentication/presentation/sign_in_screen.dart';
import 'package:user_app/features/parent/presentation/parent_payment_screen.dart';
import 'package:user_app/features/parent/presentation/payment_success_screen.dart';
import 'package:user_app/features/teacher/domain/teacher_unlock_models.dart';

const _qaOutRoot = '../../docs/visual-qa/phase-2';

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

class _StaticUserNotifier extends CurrentAppUserNotifier {
  _StaticUserNotifier(this._initial);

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

Future<void> _precachePhase2Assets(
  WidgetTester tester,
  BuildContext context,
) async {
  await tester.runAsync(() async {
    await precacheImage(
      const AssetImage('assets/images/onboarding_1_hero.png'),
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
  bool precacheAssets = false,
}) async {
  await tester.binding.setSurfaceSize(size);
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(() async {
    await tester.binding.setSurfaceSize(null);
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });

  final boundaryKey = GlobalKey();

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        envConfigProvider.overrideWithValue(_testConfig()),
        currentAppUserProvider.overrideWith(() => _StaticUserNotifier(null)),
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
  if (precacheAssets) {
    final context = tester.element(find.byKey(boundaryKey));
    await _precachePhase2Assets(tester, context);
  }
  await tester.pumpAndSettle(const Duration(milliseconds: 250));

  expect(tester.takeException(), isNull, reason: 'No overflow on $filename');

  await tester.runAsync(() async {
    final boundary = boundaryKey.currentContext!.findRenderObject()!
        as RenderRepaintBoundary;
    final image = await boundary.toImage();
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    final bytes = data!.buffer.asUint8List();

    final outFile = File('$_qaOutRoot/$filename');
    await outFile.parent.create(recursive: true);
    await outFile.writeAsBytes(bytes);
    expect(bytes.length, greaterThan(5000));
  });
}

Widget _wrapScreen(Widget child) {
  return ProviderScope(
    overrides: [
      envConfigProvider.overrideWithValue(_testConfig()),
      currentAppUserProvider.overrideWith(() => _StaticUserNotifier(null)),
    ],
    child: MaterialApp(
      theme: UserTheme.light,
      home: child,
    ),
  );
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await _loadFonts();
  });

  group('Phase 2 Parent Auth & Payment UI — functional & security', () {
    testWidgets(
        'SignInScreen renders cleanly without Google button and toggles OTP',
        (tester) async {
      await tester.pumpWidget(_wrapScreen(const SignInScreen()));
      await tester.pump();

      expect(
        find.text('Welcome\nBack!', findRichText: true),
        findsOneWidget,
      );
      expect(find.text('Sign In with Email'), findsOneWidget);
      expect(find.text('Forgot Password?'), findsOneWidget);
      expect(find.text('Register as Parent'), findsOneWidget);
      expect(find.text('Register as Teacher'), findsOneWidget);
      expect(find.textContaining('Google'), findsNothing);

      await tester.tap(find.text('Phone OTP'));
      await tester.pump();

      expect(find.text('Send OTP'), findsOneWidget);
      expect(find.text('Mobile Number'), findsOneWidget);
    });

    testWidgets('RegisterScreen renders Parent/Teacher tabs and +91 prefix',
        (tester) async {
      await tester.pumpWidget(
        _wrapScreen(const RegisterScreen()),
      );
      await tester.pump();

      expect(find.text('Parent Registration'), findsOneWidget);
      expect(find.text('Create Parent Account'), findsOneWidget);
      expect(find.textContaining('Google'), findsNothing);
      expect(find.text('Mobile Number (Optional)'), findsOneWidget);

      await tester.tap(find.text('Teacher'));
      await tester.pump();

      expect(find.text('Teacher Registration'), findsOneWidget);
      expect(find.text('Create Teacher Account'), findsOneWidget);
    });

    testWidgets(
        'ParentPaymentScreen fails closed without hardcoded ₹49 when no order exists',
        (tester) async {
      await tester.pumpWidget(_wrapScreen(const ParentPaymentScreen()));
      await tester.pump();

      expect(find.text('Secure Checkout'), findsOneWidget);
      expect(find.text('Registration & Posting are Free'), findsOneWidget);
      expect(find.text('No Payment Required'), findsOneWidget);
      expect(find.textContaining('₹49'), findsNothing);
    });

    testWidgets(
        'ParentPaymentScreen renders authoritative server order amount when supplied',
        (tester) async {
      final serverOrder = PaymentOrderSummary(
        orderId: 'ord-local-001',
        matchId: 'match-001',
        purpose: 'contact_unlock',
        gateway: 'razorpay',
        gatewayOrderId: 'order_test_9911',
        amountMinor: 19900,
        currency: 'INR',
        status: PaymentOrderStatus.created,
        expiresAt: DateTime.utc(2026, 12, 31),
      );

      await tester.pumpWidget(
        _wrapScreen(
          ParentPaymentScreen(
            order: serverOrder,
            onProceedToPay: () {},
          ),
        ),
      );
      await tester.pump();

      expect(find.text('₹199.00'), findsNWidgets(2));
      expect(find.text('Pay ₹199.00 Securely'), findsOneWidget);
      expect(find.textContaining('₹49'), findsNothing);
    });

    testWidgets(
        'PaymentSuccessScreen strictly gates success on captured verified record',
        (tester) async {
      // Missing record -> must NOT show success.
      await tester.pumpWidget(_wrapScreen(const PaymentSuccessScreen()));
      await tester.pump();
      expect(find.text('Verification Required'), findsOneWidget);
      expect(find.textContaining('Successful'), findsNothing);

      // Pending record -> must NOT show success.
      await tester.pumpWidget(
        _wrapScreen(
          PaymentSuccessScreen(
            record: VerifiedPaymentRecord(
              purpose: 'Contact Unlock Fee',
              amountMinor: 19900,
              paymentId: 'pay_pending_01',
              verifiedAt: DateTime.utc(2026, 12, 12, 4, 11),
              status: PaymentOrderStatus.pending,
            ),
          ),
        ),
      );
      await tester.pump();
      expect(find.text('Verification Pending'), findsOneWidget);
      expect(find.textContaining('Successful'), findsNothing);

      // Failed record -> must NOT show success.
      await tester.pumpWidget(
        _wrapScreen(
          PaymentSuccessScreen(
            record: VerifiedPaymentRecord(
              purpose: 'Contact Unlock Fee',
              amountMinor: 19900,
              paymentId: 'pay_failed_01',
              verifiedAt: DateTime.utc(2026, 12, 12, 4, 11),
              status: PaymentOrderStatus.failed,
            ),
          ),
        ),
      );
      await tester.pump();
      expect(find.text('Payment Failed'), findsOneWidget);
      expect(find.textContaining('Successful'), findsNothing);

      // Captured verified record -> renders success with real server fields.
      await tester.pumpWidget(
        _wrapScreen(
          PaymentSuccessScreen(
            record: VerifiedPaymentRecord(
              purpose: 'Contact Unlock Fee',
              amountMinor: 19900,
              paymentId: 'pay_verified_991',
              verifiedAt: DateTime.utc(2026, 12, 12, 4, 11),
              status: PaymentOrderStatus.captured,
            ),
          ),
        ),
      );
      await tester.pump();
      expect(find.text('Transaction Details'), findsOneWidget);
      expect(find.text('Paid'), findsOneWidget);
      expect(find.text('₹199.00'), findsOneWidget);
      expect(find.text('pay_verified_991'), findsOneWidget);
      expect(find.textContaining('₹49'), findsNothing);
    });

    test('Parent payment routes stay guarded by RBAC', () {
      expect(
        resolveUserAppRedirect(null, UserRoutePaths.parentPayment),
        SharedRoutePaths.signIn,
      );
      expect(
        resolveUserAppRedirect(null, UserRoutePaths.parentPaymentSuccess),
        SharedRoutePaths.signIn,
      );

      const teacherUser = AppUser(
        id: 't-1',
        roles: [UserRole.teacher],
        activeUserRole: UserRole.teacher,
        email: 'teacher@example.com',
      );
      expect(
        resolveUserAppRedirect(teacherUser, UserRoutePaths.parentPayment),
        UserRoutePaths.teacherHome,
      );
      expect(
        resolveUserAppRedirect(
          teacherUser,
          UserRoutePaths.parentPaymentSuccess,
        ),
        UserRoutePaths.teacherHome,
      );

      const parentUser = AppUser(
        id: 'p-1',
        roles: [UserRole.parent],
        activeUserRole: UserRole.parent,
        email: 'parent@example.com',
      );
      expect(
        resolveUserAppRedirect(parentUser, UserRoutePaths.parentPayment),
        isNull,
      );
      expect(
        resolveUserAppRedirect(
          parentUser,
          UserRoutePaths.parentPaymentSuccess,
        ),
        isNull,
      );
    });
  });

  group('Phase 2 Visual QA screenshots', () {
    for (final (label, size) in _viewports) {
      testWidgets('SignInScreen @ $label', (tester) async {
        await _captureWidget(
          tester,
          widget: const SignInScreen(),
          size: size,
          filename: '01_parent_login_$label.png',
          precacheAssets: true,
        );
      });

      testWidgets('RegisterScreen @ $label', (tester) async {
        await _captureWidget(
          tester,
          widget: const RegisterScreen(),
          size: size,
          filename: '02_create_parent_account_$label.png',
          precacheAssets: true,
        );
      });

      testWidgets('ParentPaymentScreen (Free fail-closed) @ $label',
          (tester) async {
        await _captureWidget(
          tester,
          widget: const ParentPaymentScreen(),
          size: size,
          filename: '03_parent_payment_free_$label.png',
        );
      });

      testWidgets('PaymentSuccessScreen (Verified captured) @ $label',
          (tester) async {
        await _captureWidget(
          tester,
          widget: PaymentSuccessScreen(
            record: VerifiedPaymentRecord(
              purpose: 'Contact Unlock Fee',
              amountMinor: 19900,
              paymentId: 'pay_test_verified_01',
              verifiedAt: DateTime(2026, 12, 12, 9, 41),
              status: PaymentOrderStatus.captured,
            ),
          ),
          size: size,
          filename: '04_payment_success_verified_$label.png',
        );
      });
    }
  });
}
