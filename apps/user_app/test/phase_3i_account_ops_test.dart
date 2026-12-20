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
import 'package:user_app/features/parent/application/parent_providers.dart';
import 'package:user_app/features/parent/domain/parent_models.dart';
import 'package:user_app/features/parent/presentation/parent_add_child_screen.dart';
import 'package:user_app/features/parent/presentation/parent_children_screen.dart';
import 'package:user_app/features/parent/presentation/parent_tuition_ops_screens.dart';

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
  id: 'parent-3i',
  fullName: 'Sunita Devi',
  email: 'sunita@example.com',
  roles: [UserRole.parent],
  activeUserRole: UserRole.parent,
);

Widget _wrap(Widget child) {
  return ProviderScope(
    overrides: [
      envConfigProvider.overrideWithValue(_testConfig()),
      currentAppUserProvider.overrideWith(() => _FakeUserNotifier(_parentUser)),
      parentMatchesProvider
          .overrideWith((_) async => const <ParentMatchSummary>[]),
      parentRequirementsProvider
          .overrideWith((_) async => const <TuitionRequirement>[]),
    ],
    child: MaterialApp(
      theme: UserTheme.light,
      home: child,
    ),
  );
}

void main() {
  group('Phase 3I RBAC & Honest Data Boundaries', () {
    test('all 6 Phase 3I routes stay strictly guarded under Parent RBAC', () {
      const teacherUser = AppUser(
        id: 't-1',
        roles: [UserRole.teacher],
        activeUserRole: UserRole.teacher,
        email: 'teacher@example.com',
      );
      for (final path in const [
        UserRoutePaths.parentAttendance,
        UserRoutePaths.parentSchedule,
        UserRoutePaths.parentFeeHistory,
        UserRoutePaths.parentLearningProgress,
        UserRoutePaths.parentChildren,
        UserRoutePaths.parentAddChild,
      ]) {
        expect(resolveUserAppRedirect(null, path), SharedRoutePaths.signIn);
        expect(
          resolveUserAppRedirect(teacherUser, path),
          UserRoutePaths.teacherHome,
        );
        expect(resolveUserAppRedirect(_parentUser, path), isNull);
      }
    });

    testWidgets('Attendance renders zero fake percentages', (tester) async {
      await tester.pumpWidget(_wrap(const ParentAttendanceScreen()));
      await tester.pumpAndSettle();

      expect(find.text('Attendance Backend Not Yet Enabled'), findsOneWidget);
      expect(find.textContaining('85%'), findsNothing);
    });

    testWidgets('Schedule keeps C-02 pending notice without fake classes',
        (tester) async {
      await tester.pumpWidget(_wrap(const ParentScheduleScreen()));
      await tester.pumpAndSettle();

      expect(
        find.text('Schedule Operations Pending Approval (C-02)'),
        findsOneWidget,
      );
      expect(find.text('No Upcoming Classes Scheduled'), findsOneWidget);
    });

    testWidgets('Fee History preserves free registration & zero fake invoices',
        (tester) async {
      await tester.pumpWidget(_wrap(const ParentFeeHistoryScreen()));
      await tester.pumpAndSettle();

      expect(
        find.text('Parent Registration & Posting are Free'),
        findsOneWidget,
      );
      expect(find.textContaining('₹2,800'), findsNothing);
      expect(find.textContaining('₹16,800'), findsNothing);
    });

    testWidgets('Learning Progress renders zero fake scores', (tester) async {
      await tester.pumpWidget(_wrap(const ParentLearningProgressScreen()));
      await tester.pumpAndSettle();

      expect(find.text('Progress Tracking Not Yet Enabled'), findsOneWidget);
      expect(find.textContaining('78%'), findsNothing);
    });

    testWidgets('My Children shows honest schema notice without fake profiles',
        (tester) async {
      await tester.pumpWidget(_wrap(const ParentChildrenScreen()));
      await tester.pumpAndSettle();

      expect(
        find.text('Standalone Child Profiles Not Yet in Schema'),
        findsOneWidget,
      );
      expect(find.textContaining('Ananya Sharma'), findsNothing);
      expect(find.textContaining('Rohan Sharma'), findsNothing);
    });

    testWidgets('Add Child validates 3 steps and keeps Save fail-closed',
        (tester) async {
      await tester.pumpWidget(_wrap(const ParentAddChildScreen()));
      await tester.pumpAndSettle();

      // Step 1 validation fails when name is empty.
      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();
      expect(
        find.text('Enter the student full name to continue.'),
        findsOneWidget,
      );

      // Enter name -> Step 2 -> Step 3 -> Save Child is disabled.
      await tester.enterText(find.byType(TextField).first, 'Aarav');
      await tester.ensureVisible(find.text('Next'));
      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();
      expect(find.text('Current Class *'), findsOneWidget);

      await tester.ensureVisible(find.text('Next'));
      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();
      final saveBtn = tester.widget<FilledButton>(
        find.widgetWithText(FilledButton, 'Save Child (Schema Pending)'),
      );
      expect(saveBtn.onPressed, isNull);
    });
  });
}
