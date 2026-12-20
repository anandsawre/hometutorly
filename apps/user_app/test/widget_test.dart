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
import 'package:user_app/bootstrap.dart';
import 'package:user_app/core/config_provider.dart';

class _TestAppUserNotifier extends CurrentAppUserNotifier {
  _TestAppUserNotifier(this._initialUser);

  final AppUser? _initialUser;

  @override
  AppUser? build() => _initialUser;

  @override
  Future<AppUser?> refresh() async => state;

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

void main() {
  EnvConfig buildTestConfig() => EnvConfig.validated(
        environment: AppEnvironment.development,
        supabaseUrl: 'https://test.supabase.co',
        supabaseAnonKey: 'test-anon-key',
      );

  group('resolveUserAppRedirect', () {
    test('redirects unauthenticated requests off protected routes', () {
      expect(
        resolveUserAppRedirect(null, UserRoutePaths.parentHome),
        SharedRoutePaths.signIn,
      );
      expect(
        resolveUserAppRedirect(null, SharedRoutePaths.signIn),
        isNull,
      );
    });

    test('isolates single-role parent and teacher routes', () {
      const parentUser = AppUser(
        id: 'parent-1',
        email: 'parent@example.com',
        roles: [UserRole.parent],
      );
      expect(
        resolveUserAppRedirect(parentUser, SharedRoutePaths.signIn),
        UserRoutePaths.parentHome,
      );
      expect(
        resolveUserAppRedirect(parentUser, UserRoutePaths.teacherHome),
        UserRoutePaths.parentHome,
      );
      expect(
        resolveUserAppRedirect(parentUser, UserRoutePaths.parentHome),
        isNull,
      );

      const teacherUser = AppUser(
        id: 'teacher-1',
        phone: '+919876543210',
        roles: [UserRole.teacher],
      );
      expect(
        resolveUserAppRedirect(teacherUser, UserRoutePaths.parentHome),
        UserRoutePaths.teacherHome,
      );
      expect(
        resolveUserAppRedirect(teacherUser, UserRoutePaths.teacherHome),
        isNull,
      );
    });

    test('routes dual-role users without activeUserRole to role selection', () {
      const dualUser = AppUser(
        id: 'dual-1',
        email: 'dual@example.com',
        roles: [UserRole.parent, UserRole.teacher],
      );
      expect(
        resolveUserAppRedirect(dualUser, UserRoutePaths.parentHome),
        UserRoutePaths.selectRole,
      );
      expect(
        resolveUserAppRedirect(dualUser, UserRoutePaths.selectRole),
        isNull,
      );
    });

    test('fails closed for stale activeUserRole and suspended status', () {
      const staleUser = AppUser(
        id: 'stale-1',
        email: 'stale@example.com',
        roles: [UserRole.parent],
        activeUserRole: UserRole.teacher,
      );
      expect(
        resolveUserAppRedirect(staleUser, UserRoutePaths.teacherHome),
        UserRoutePaths.selectRole,
      );

      const suspendedUser = AppUser(
        id: 'suspended-1',
        email: 'suspended@example.com',
        status: AccountStatus.suspended,
        roles: [UserRole.parent],
        activeUserRole: UserRole.parent,
      );
      expect(
        resolveUserAppRedirect(suspendedUser, UserRoutePaths.parentHome),
        UserRoutePaths.accountBlocked,
      );
    });

    test('routes admin-only account to onboarding without parent/teacher home',
        () {
      const adminOnly = AppUser(
        id: 'admin-1',
        email: 'admin@example.com',
        roles: [UserRole.admin],
      );
      expect(
        resolveUserAppRedirect(adminOnly, UserRoutePaths.parentHome),
        UserRoutePaths.onboarding,
      );
    });
  });

  group('UserApp widget routing', () {
    testWidgets('unauthenticated UserApp starts on SignInScreen without bypass',
        (
      tester,
    ) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            envConfigProvider.overrideWithValue(buildTestConfig()),
            currentAppUserProvider.overrideWith(
              () => _TestAppUserNotifier(null),
            ),
            userInitialRouteProvider.overrideWithValue(SharedRoutePaths.signIn),
          ],
          child: const UserApp(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Home'), findsOneWidget);
      expect(find.text('Tutorly'), findsOneWidget);
      expect(find.text('Sign In with Email'), findsOneWidget);
      expect(find.text('Continue as Parent'), findsNothing);
      expect(find.text('Continue as Teacher'), findsNothing);

      final theme = Theme.of(tester.element(find.text('Sign In with Email')));
      expect(
        theme.textTheme.bodyMedium?.fontFamily,
        contains(AppTypography.fontFamily),
      );

      await tester.tap(find.text('Phone OTP'));
      await tester.pumpAndSettle();
      expect(find.text('Send OTP'), findsOneWidget);
    });

    testWidgets(
      'dual-role user selects Teacher explicitly and signs out back to sign-in',
      (tester) async {
        const dualUser = AppUser(
          id: 'dual-1',
          email: 'dual@example.com',
          roles: [UserRole.parent, UserRole.teacher],
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              envConfigProvider.overrideWithValue(buildTestConfig()),
              currentAppUserProvider.overrideWith(
                () => _TestAppUserNotifier(dualUser),
              ),
            ],
            child: const UserApp(),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Choose How to Continue'), findsOneWidget);
        expect(find.text('Parent Dashboard'), findsNothing);

        await tester.tap(find.text('Continue as Teacher'));
        await tester.pumpAndSettle();
        expect(find.text('Teacher Dashboard'), findsOneWidget);

        await tester.tap(find.byTooltip('Sign Out'));
        await tester.pumpAndSettle();
        expect(find.text('Sign In with Email'), findsOneWidget);
      },
    );

    testWidgets('suspended user is routed to AccountBlockedScreen', (
      tester,
    ) async {
      const suspended = AppUser(
        id: 'susp-1',
        email: 'susp@example.com',
        status: AccountStatus.suspended,
        roles: [UserRole.parent],
        activeUserRole: UserRole.parent,
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            envConfigProvider.overrideWithValue(buildTestConfig()),
            currentAppUserProvider.overrideWith(
              () => _TestAppUserNotifier(suspended),
            ),
          ],
          child: const UserApp(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Account Suspended'), findsOneWidget);
      expect(find.text('Parent Dashboard'), findsNothing);
    });

    testWidgets(
      'bootstrap renders clear Configuration Error when env defines are missing',
      (tester) async {
        await bootstrap(
          configLoader: () => EnvConfig.validated(
            environment: AppEnvironment.development,
            supabaseUrl: '',
            supabaseAnonKey: '',
          ),
          initializeSupabase: false,
        );
        await tester.pumpAndSettle();

        expect(find.text('Application Configuration Error'), findsOneWidget);
        expect(
          find.textContaining('SUPABASE_URL, SUPABASE_ANON_KEY'),
          findsOneWidget,
        );
        expect(
          find.textContaining(
            '--dart-define-from-file=../../.env.development.json',
          ),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'bootstrap launches UserApp cleanly when valid Development config is provided',
      (tester) async {
        final previousFlutterError = FlutterError.onError;
        final previousPlatformError = tester.binding.platformDispatcher.onError;
        addTearDown(() {
          FlutterError.onError = previousFlutterError;
          tester.binding.platformDispatcher.onError = previousPlatformError;
        });

        await bootstrap(
          overrideConfig: buildTestConfig(),
          initializeSupabase: false,
        );
        await tester.pumpAndSettle();

        expect(
          find.text('Find Verified Home Tutors\nfor Your Child'),
          findsOneWidget,
        );
        expect(find.text('Application Configuration Error'), findsNothing);
      },
    );

    test(
      'EnvConfig.fromDartDefine enforces config when absent and loads Development when supplied',
      () {
        const url = String.fromEnvironment('SUPABASE_URL');
        if (url.isEmpty) {
          expect(
            EnvConfig.fromDartDefine,
            throwsA(isA<ConfigurationException>()),
          );
          return;
        }
        final config = EnvConfig.fromDartDefine();
        expect(config.environment, AppEnvironment.development);
        expect(config.supabaseUrl.trim(), isNotEmpty);
        expect(config.supabaseAnonKey.trim(), isNotEmpty);
      },
    );
  });
}
