import 'package:flutter/material.dart';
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
import 'package:user_app/features/authentication/presentation/forgot_password_screen.dart';
import 'package:user_app/features/authentication/presentation/profile_setup_screen.dart';
import 'package:user_app/features/authentication/presentation/splash_screen.dart';
import 'package:user_app/features/authentication/presentation/welcome_screen.dart';
import 'package:user_app/features/parent/presentation/parent_address_setup_screen.dart';
import 'package:user_app/features/teacher/application/teacher_unlock_controller.dart';
import 'package:user_app/features/teacher/data/teacher_unlock_repository.dart';
import 'package:user_app/features/teacher/domain/teacher_unlock_models.dart';

class _Milestone3AUserNotifier extends CurrentAppUserNotifier {
  _Milestone3AUserNotifier(this._initial);

  final AppUser? _initial;
  String? lastResetEmail;
  String? lastResentEmail;
  ParentAddressInput? lastSavedAddress;
  SignUpResult nextSignUpResult = const SignUpResult(
    email: 'parent@example.com',
    sessionEstablished: false,
    requestedRole: UserRole.parent,
  );

  @override
  AppUser? build() => _initial;

  @override
  Future<AppUser?> refresh() async => state;

  @override
  Future<SignUpResult> signUpWithEmailPassword({
    required String email,
    required String password,
    required String fullName,
    UserRole? requestedRole,
    String? phone,
  }) async {
    return SignUpResult(
      email: email,
      sessionEstablished: nextSignUpResult.sessionEstablished,
      requestedRole: requestedRole,
    );
  }

  @override
  Future<void> resendEmailVerification({required String email}) async {
    lastResentEmail = email;
  }

  @override
  Future<void> sendPasswordResetEmail({required String email}) async {
    lastResetEmail = email;
  }

  @override
  Future<AppUser> updateProfileSetup({
    required String fullName,
    String? phone,
  }) async {
    final updated = state!.copyWith(
      fullName: fullName,
      phone: phone ?? state!.phone,
    );
    state = updated;
    return updated;
  }

  @override
  Future<void> saveInitialParentAddress(ParentAddressInput input) async {
    lastSavedAddress = input;
  }

  @override
  Future<AppUser> switchActiveRole(UserRole role) async {
    final updated = state!.copyWith(activeUserRole: role);
    state = updated;
    return updated;
  }

  @override
  Future<void> signOut() async {
    state = null;
  }
}

class _EmptyTeacherUnlockRepo implements TeacherUnlockRepository {
  @override
  Future<PaymentOrderSummary> createPaymentOrder({
    required String matchId,
    required String clientIdempotencyKey,
  }) =>
      throw UnimplementedError();

  @override
  Future<UnlockedParentContact> getUnlockedParentContact(String matchId) =>
      throw UnimplementedError();

  @override
  Future<bool> isContactUnlocked(String matchId) async => false;

  @override
  Future<TeacherMatchSummary> loadMatchSummary(String matchId) =>
      throw UnimplementedError();

  @override
  Future<TeacherUnlockOverview> loadTeacherUnlockOverview() async =>
      const TeacherUnlockOverview(
        verificationStatus: VerificationStatus.pending,
        matches: [],
      );

  @override
  Future<PaymentVerificationResult> verifyPayment({
    required String orderId,
    String? gatewayOrderId,
    String? gatewayPaymentId,
    String? gatewaySignature,
  }) =>
      throw UnimplementedError();
}

EnvConfig _testConfig() => EnvConfig.validated(
      environment: AppEnvironment.development,
      supabaseUrl: 'https://test.supabase.co',
      supabaseAnonKey: 'test-anon-key',
    );

void main() {
  group('Milestone 3A RBAC & Route Guards', () {
    test(
        'allows unauthenticated access to onboarding auth pages and blocks portals',
        () {
      for (final publicRoute in [
        UserRoutePaths.splash,
        UserRoutePaths.welcome,
        UserRoutePaths.register,
        '${UserRoutePaths.register}?role=teacher',
        UserRoutePaths.verifyContact,
        UserRoutePaths.forgotPassword,
        SharedRoutePaths.signIn,
        SharedRoutePaths.designSystem,
      ]) {
        expect(resolveUserAppRedirect(null, publicRoute), isNull);
      }

      for (final protectedRoute in [
        UserRoutePaths.parentHome,
        UserRoutePaths.parentProfile,
        UserRoutePaths.parentAddressSetup,
        UserRoutePaths.teacherHome,
        UserRoutePaths.teacherMatches,
        UserRoutePaths.onboardingProfileSetup,
      ]) {
        expect(
          resolveUserAppRedirect(null, protectedRoute),
          SharedRoutePaths.signIn,
        );
      }
    });

    test('enforces strict Parent vs Teacher tab & child route isolation', () {
      const parentUser = AppUser(
        id: 'p-1',
        email: 'parent@example.com',
        roles: [UserRole.parent],
        activeUserRole: UserRole.parent,
      );
      expect(
        resolveUserAppRedirect(parentUser, UserRoutePaths.parentFindTeachers),
        isNull,
      );
      expect(
        resolveUserAppRedirect(parentUser, UserRoutePaths.parentRequirements),
        isNull,
      );
      expect(
        resolveUserAppRedirect(parentUser, UserRoutePaths.parentAddressSetup),
        isNull,
      );
      expect(
        resolveUserAppRedirect(parentUser, UserRoutePaths.teacherMatches),
        UserRoutePaths.parentHome,
      );
      expect(
        resolveUserAppRedirect(parentUser, UserRoutePaths.teacherPayments),
        UserRoutePaths.parentHome,
      );

      const teacherUser = AppUser(
        id: 't-1',
        email: 'teacher@example.com',
        roles: [UserRole.teacher],
        activeUserRole: UserRole.teacher,
      );
      expect(
        resolveUserAppRedirect(
          teacherUser,
          UserRoutePaths.teacherOpportunities,
        ),
        isNull,
      );
      expect(
        resolveUserAppRedirect(teacherUser, UserRoutePaths.teacherPayments),
        isNull,
      );
      expect(
        resolveUserAppRedirect(teacherUser, UserRoutePaths.teacherProfile),
        isNull,
      );
      expect(
        resolveUserAppRedirect(teacherUser, UserRoutePaths.parentAddressSetup),
        UserRoutePaths.teacherHome,
      );
      expect(
        resolveUserAppRedirect(teacherUser, UserRoutePaths.parentRequirements),
        UserRoutePaths.teacherHome,
      );
    });

    test(
        'allows profile-setup for onboarding accounts without bypassing portal',
        () {
      const noRoleUser = AppUser(
        id: 'u-1',
        email: 'new@example.com',
      );
      expect(
        resolveUserAppRedirect(noRoleUser, UserRoutePaths.onboarding),
        isNull,
      );
      expect(
        resolveUserAppRedirect(
          noRoleUser,
          UserRoutePaths.onboardingProfileSetup,
        ),
        isNull,
      );
      expect(
        resolveUserAppRedirect(noRoleUser, UserRoutePaths.parentHome),
        UserRoutePaths.onboarding,
      );
    });
  });

  group('Milestone 3A Auth & Onboarding Screens', () {
    testWidgets('SplashScreen and WelcomeScreen render cleanly',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(393, 852));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            envConfigProvider.overrideWithValue(_testConfig()),
            currentAppUserProvider.overrideWith(
              () => _Milestone3AUserNotifier(null),
            ),
          ],
          child: MaterialApp(
            theme: UserTheme.light,
            home: const SplashScreen(autoNavigateDelay: null),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.text('Find Verified Home Tutors\nfor Your Child'),
        findsOneWidget,
      );
      expect(find.text('Verified\nTutors'), findsOneWidget);

      await tester.pumpWidget(
        MaterialApp(
          theme: UserTheme.light,
          home: const WelcomeScreen(),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Join as a Parent or Teacher'), findsOneWidget);
      expect(find.text('Parent'), findsOneWidget);
      expect(find.text('Teacher'), findsOneWidget);
      expect(find.text('Continue'), findsOneWidget);
    });

    testWidgets(
      'SignIn -> Register -> Verification -> Resend flow completes cleanly',
      (tester) async {
        final notifier = _Milestone3AUserNotifier(null);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              envConfigProvider.overrideWithValue(_testConfig()),
              currentAppUserProvider.overrideWith(() => notifier),
              userInitialRouteProvider
                  .overrideWithValue(SharedRoutePaths.signIn),
            ],
            child: const UserApp(),
          ),
        );
        await tester.pumpAndSettle();

        await tester.ensureVisible(find.text('Register as Teacher'));
        await tester.tap(find.text('Register as Teacher'));
        await tester.pumpAndSettle();

        expect(find.text('Teacher Registration'), findsOneWidget);

        await tester.enterText(
          find.widgetWithText(TextFormField, 'Enter your full legal name'),
          'Teacher Priya',
        );
        await tester.enterText(
          find.widgetWithText(TextFormField, 'you@example.com'),
          'priya@example.com',
        );
        await tester.enterText(
          find.widgetWithText(TextFormField, 'Minimum 8 characters'),
          'StrongPass1!',
        );
        await tester.enterText(
          find.widgetWithText(TextFormField, 'Re-enter your password'),
          'StrongPass1!',
        );

        await tester.ensureVisible(find.text('Create Teacher Account'));
        await tester.tap(find.text('Create Teacher Account'));
        await tester.pumpAndSettle();

        expect(find.text('Verify Your Email'), findsOneWidget);
        expect(find.text('Confirmation Link Sent'), findsOneWidget);

        await tester.ensureVisible(find.text('Resend Verification Email'));
        await tester.tap(find.text('Resend Verification Email'));
        await tester.pumpAndSettle();

        expect(notifier.lastResentEmail, 'priya@example.com');
        expect(
          find.text('Confirmation email sent again to priya@example.com.'),
          findsOneWidget,
        );
      },
    );

    testWidgets('ForgotPasswordScreen validates and shows reset confirmation',
        (tester) async {
      final notifier = _Milestone3AUserNotifier(null);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            currentAppUserProvider.overrideWith(() => notifier),
          ],
          child: MaterialApp(
            theme: UserTheme.light,
            home: const ForgotPasswordScreen(),
          ),
        ),
      );

      await tester.enterText(
        find.widgetWithText(TextFormField, 'you@example.com'),
        'reset@example.com',
      );
      await tester.tap(find.text('Send Reset Link'));
      await tester.pumpAndSettle();

      expect(notifier.lastResetEmail, 'reset@example.com');
      expect(find.text('Reset Instructions Sent'), findsOneWidget);
    });

    testWidgets(
        'ProfileSetupScreen & ParentAddressSetupScreen validate and save',
        (tester) async {
      final notifier = _Milestone3AUserNotifier(
        const AppUser(
          id: 'p-1',
          email: 'parent@example.com',
          fullName: 'Parent Initial',
          roles: [UserRole.parent],
          activeUserRole: UserRole.parent,
        ),
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            currentAppUserProvider.overrideWith(() => notifier),
          ],
          child: MaterialApp(
            theme: UserTheme.light,
            home: const ProfileSetupScreen(),
          ),
        ),
      );

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Enter your full name'),
        'Parent Updated',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, '+919876543210'),
        '+919800011223',
      );
      await tester.ensureVisible(find.text('Save Profile Details'));
      await tester.tap(find.text('Save Profile Details'));
      await tester.pumpAndSettle();

      expect(
        find.text('Your profile details were updated securely.'),
        findsOneWidget,
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            currentAppUserProvider.overrideWith(() => notifier),
          ],
          child: MaterialApp(
            theme: UserTheme.light,
            home: const ParentAddressSetupScreen(),
          ),
        ),
      );

      await tester.enterText(
        find.widgetWithText(TextFormField, 'House / Flat / Street'),
        '42 MG Road',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Bengaluru'),
        'Bengaluru',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Karnataka'),
        'Karnataka',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, '560001'),
        '560001',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, '12.9716'),
        '12.9716',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, '77.5946'),
        '77.5946',
      );
      await tester.ensureVisible(find.text('Save Address'));
      await tester.tap(find.text('Save Address'));
      await tester.pumpAndSettle();

      expect(notifier.lastSavedAddress?.city, 'Bengaluru');
      expect(find.text('Address Saved'), findsOneWidget);
    });
  });

  group('Milestone 3A Adaptive Role Navigation Shells', () {
    testWidgets(
      'Parent 5-tab navigation works across mobile NavigationBar and desktop NavigationRail',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        const parent = AppUser(
          id: 'p-1',
          email: 'parent@example.com',
          fullName: 'Parent User',
          roles: [UserRole.parent],
          activeUserRole: UserRole.parent,
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              envConfigProvider.overrideWithValue(_testConfig()),
              currentAppUserProvider.overrideWith(
                () => _Milestone3AUserNotifier(parent),
              ),
            ],
            child: const UserApp(),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(NavigationBar), findsOneWidget);
        expect(find.text('Parent Dashboard'), findsOneWidget);

        await tester.tap(find.text('Find Teachers'));
        await tester.pumpAndSettle();
        expect(
          find.text('Discover Approved Tutors'),
          findsOneWidget,
        );

        await tester.tap(find.text('Profile'));
        await tester.pumpAndSettle();
        expect(find.text('Parent Profile'), findsWidgets);

        // Resize to desktop viewport
        tester.view.physicalSize = const Size(1280, 800);
        await tester.pumpAndSettle();
        expect(find.byType(NavigationRail), findsOneWidget);
        expect(find.byType(NavigationBar), findsNothing);
      },
    );

    testWidgets(
        'Teacher 5-tab navigation navigates across Opportunities, Matches, Payments & Profile',
        (tester) async {
      tester.view.physicalSize = const Size(1100, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      const teacher = AppUser(
        id: 't-1',
        email: 'teacher@example.com',
        fullName: 'Teacher User',
        roles: [UserRole.teacher],
        activeUserRole: UserRole.teacher,
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            envConfigProvider.overrideWithValue(_testConfig()),
            currentAppUserProvider.overrideWith(
              () => _Milestone3AUserNotifier(teacher),
            ),
            teacherUnlockRepositoryProvider.overrideWithValue(
              _EmptyTeacherUnlockRepo(),
            ),
            teacherUnlockOverviewProvider.overrideWith(
              (ref) async => const TeacherUnlockOverview(
                verificationStatus: VerificationStatus.pending,
                matches: [],
              ),
            ),
          ],
          child: const UserApp(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(NavigationRail), findsOneWidget);
      expect(find.text('Teacher Dashboard'), findsOneWidget);

      await tester.tap(find.text('Opportunities'));
      await tester.pumpAndSettle();
      expect(
        find.text('Filter Open Tuition Requirements'),
        findsOneWidget,
      );

      await tester.tap(find.text('Matches'));
      await tester.pumpAndSettle();
      expect(find.text('No Assigned Matches'), findsOneWidget);

      await tester.tap(find.text('Payments'));
      await tester.pumpAndSettle();
      expect(find.text('Teacher Payments'), findsOneWidget);
      expect(find.text('Payment History'), findsOneWidget);

      await tester.tap(find.text('Profile'));
      await tester.pumpAndSettle();
      expect(find.text('Teacher Profile'), findsWidgets);
    });
  });
}
