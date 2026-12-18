import 'package:admin_app/app/app.dart';
import 'package:admin_app/app/router/admin_router.dart';
import 'package:admin_app/core/config_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hometutorly_auth/hometutorly_auth.dart';
import 'package:hometutorly_core/hometutorly_core.dart';
import 'package:hometutorly_design_system/hometutorly_design_system.dart';
import 'package:hometutorly_models/hometutorly_models.dart';

class _TestAdminUserNotifier extends CurrentAppUserNotifier {
  _TestAdminUserNotifier(this._initialUser);

  final AppUser? _initialUser;

  @override
  AppUser? build() => _initialUser;

  @override
  Future<AppUser?> refresh() async => state;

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

  group('resolveAdminAppRedirect', () {
    test('redirects unauthenticated requests to admin sign-in', () {
      expect(
        resolveAdminAppRedirect(null, AdminRoutePaths.dashboard),
        AdminRoutePaths.signIn,
      );
      expect(
        resolveAdminAppRedirect(null, AdminRoutePaths.signIn),
        isNull,
      );
    });

    test('blocks non-admin and suspended users to unauthorized', () {
      const parentUser = AppUser(
        id: 'parent-1',
        email: 'parent@example.com',
        roles: [UserRole.parent],
        activeUserRole: UserRole.parent,
      );
      expect(
        resolveAdminAppRedirect(parentUser, AdminRoutePaths.dashboard),
        AdminRoutePaths.unauthorized,
      );

      const suspendedAdmin = AppUser(
        id: 'admin-susp',
        email: 'admin@example.com',
        status: AccountStatus.suspended,
        roles: [UserRole.admin],
      );
      expect(
        resolveAdminAppRedirect(suspendedAdmin, AdminRoutePaths.dashboard),
        AdminRoutePaths.unauthorized,
      );
    });

    test('allows active admin and superAdmin even if activeUserRole is parent',
        () {
      const dualAdmin = AppUser(
        id: 'admin-1',
        email: 'admin@example.com',
        roles: [UserRole.parent, UserRole.admin],
        activeUserRole: UserRole.parent,
      );
      expect(
        resolveAdminAppRedirect(dualAdmin, AdminRoutePaths.signIn),
        AdminRoutePaths.dashboard,
      );
      expect(
        resolveAdminAppRedirect(dualAdmin, AdminRoutePaths.users),
        isNull,
      );
    });
  });

  group('AdminApp widget routing', () {
    testWidgets('unauthenticated AdminApp starts on AdminSignInScreen', (
      tester,
    ) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            envConfigProvider.overrideWithValue(buildTestConfig()),
            currentAppUserProvider.overrideWith(
              () => _TestAdminUserNotifier(null),
            ),
          ],
          child: const AdminApp(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Home Tutorly Admin'), findsOneWidget);
      expect(find.text('Sign In to Admin Console'), findsOneWidget);
      expect(find.text('Admin Overview'), findsNothing);
    });

    testWidgets('parent user is denied access and sees AdminUnauthorizedScreen',
        (tester) async {
      const parentUser = AppUser(
        id: 'parent-1',
        email: 'parent@example.com',
        roles: [UserRole.parent],
        activeUserRole: UserRole.parent,
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            envConfigProvider.overrideWithValue(buildTestConfig()),
            currentAppUserProvider.overrideWith(
              () => _TestAdminUserNotifier(parentUser),
            ),
          ],
          child: const AdminApp(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Admin Authorization Required'), findsOneWidget);
      expect(find.text('Admin Overview'), findsNothing);
    });

    testWidgets(
      'authenticated Super Admin renders header navigation and navigates',
      (tester) async {
        tester.view.physicalSize = const Size(1280, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        const superAdmin = AppUser(
          id: 'super-1',
          email: 'super@hometutorly.in',
          roles: [UserRole.superAdmin],
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              envConfigProvider.overrideWithValue(buildTestConfig()),
              currentAppUserProvider.overrideWith(
                () => _TestAdminUserNotifier(superAdmin),
              ),
            ],
            child: const AdminApp(),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Admin Overview'), findsOneWidget);
        expect(find.text('Super Admin'), findsOneWidget);
        expect(find.text('Users'), findsOneWidget);
        final theme = Theme.of(tester.element(find.text('Admin Overview')));
        expect(
          theme.textTheme.bodyMedium?.fontFamily,
          contains(AppTypography.fontFamily),
        );
        expect(find.byTooltip('Navigation Menu'), findsNothing);

        await tester.tap(find.text('Users'));
        await tester.pumpAndSettle();
        expect(find.text('Users Module'), findsOneWidget);

        await tester.tap(find.byTooltip('Sign Out'));
        await tester.pumpAndSettle();
        expect(find.text('Sign In to Admin Console'), findsOneWidget);
      },
    );
  });
}
