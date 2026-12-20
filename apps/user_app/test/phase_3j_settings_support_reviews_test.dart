import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hometutorly_auth/hometutorly_auth.dart';
import 'package:hometutorly_core/hometutorly_core.dart';
import 'package:hometutorly_models/hometutorly_models.dart';
import 'package:hometutorly_routing/hometutorly_routing.dart';
import 'package:user_app/app/router/user_router.dart';
import 'package:user_app/app/theme/user_theme.dart';
import 'package:user_app/core/config_provider.dart';
import 'package:user_app/features/parent/presentation/parent_edit_child_screen.dart';
import 'package:user_app/features/parent/presentation/parent_help_support_screen.dart';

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
  id: 'parent-3j',
  fullName: 'Kavita Rao',
  email: 'kavita@example.com',
  roles: [UserRole.parent],
  activeUserRole: UserRole.parent,
);

Widget _wrap(Widget child) {
  return ProviderScope(
    overrides: [
      envConfigProvider.overrideWithValue(_testConfig()),
      currentAppUserProvider.overrideWith(() => _FakeUserNotifier(_parentUser)),
    ],
    child: MaterialApp(
      theme: UserTheme.light,
      home: child,
    ),
  );
}

void main() {
  group('Phase 3J RBAC & Honest UI Boundaries', () {
    test('Edit Child & Help Support routes stay guarded under Parent RBAC', () {
      const teacherUser = AppUser(
        id: 't-1',
        roles: [UserRole.teacher],
        activeUserRole: UserRole.teacher,
        email: 'teacher@example.com',
      );
      for (final path in const [
        UserRoutePaths.parentEditChild,
        UserRoutePaths.parentHelpSupport,
      ]) {
        expect(resolveUserAppRedirect(null, path), SharedRoutePaths.signIn);
        expect(
          resolveUserAppRedirect(teacherUser, path),
          UserRoutePaths.teacherHome,
        );
        expect(resolveUserAppRedirect(_parentUser, path), isNull);
      }
    });

    testWidgets(
        'ParentEditChildScreen stays fail-closed without fake child data',
        (tester) async {
      await tester.pumpWidget(_wrap(const ParentEditChildScreen()));
      await tester.pumpAndSettle();

      expect(
        find.text('Standalone Child Profiles Pending Schema Approval'),
        findsOneWidget,
      );
      expect(find.textContaining('Rohan Sharma'), findsNothing);

      final updateBtn = tester.widget<FilledButton>(
        find.widgetWithText(FilledButton, 'Update Changes (Schema Pending)'),
      );
      expect(updateBtn.onPressed, isNull);
    });

    testWidgets('ParentHelpSupportScreen shows accurate FAQs without fake SLAs',
        (tester) async {
      await tester.pumpWidget(_wrap(const ParentHelpSupportScreen()));
      await tester.pumpAndSettle();

      expect(find.text('In-App Support Tickets Active'), findsOneWidget);
      expect(find.text('My Support Tickets'), findsOneWidget);
      expect(
        find.text('Is Parent or Teacher registration free?'),
        findsOneWidget,
      );
      expect(find.textContaining('1–2 hours'), findsNothing);
      expect(find.textContaining('9:00 AM'), findsNothing);
    });
  });
}
