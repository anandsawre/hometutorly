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
import 'package:user_app/features/parent/presentation/parent_active_tuition_screen.dart';
import 'package:user_app/features/parent/presentation/parent_request_connect_screen.dart';
import 'package:user_app/features/parent/presentation/parent_request_sent_screen.dart';
import 'package:user_app/features/parent/presentation/parent_requirements_screen.dart';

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
  id: 'parent-3h',
  fullName: 'Ritu Verma',
  email: 'ritu@example.com',
  roles: [UserRole.parent],
  activeUserRole: UserRole.parent,
);

const _sampleRequirements = <TuitionRequirement>[
  TuitionRequirement(
    id: 'req-open',
    parentId: 'parent-3h',
    addressId: 'addr-1',
    studentGrade: 'Class 10',
    board: 'CBSE',
    status: RequirementStatus.open,
    budgetMin: 2500,
    budgetMax: 3500,
    subjects: ['Mathematics', 'Science'],
    addressSummary: 'Home — Jaipur',
    preferences: TuitionPreferences(
      preferredDays: [1, 3, 5],
      preferredTimeSlot: 'Evening (5 PM – 9 PM)',
    ),
  ),
];

const _sampleMatches = <ParentMatchSummary>[
  ParentMatchSummary(
    matchId: 'match-active',
    requirementId: 'req-open',
    teacherId: 't-1',
    status: 'active',
    requirementGrade: 'Class 10',
    requirementSubjects: ['Mathematics', 'Science'],
    teacherSummary: ApprovedTeacherListing(
      teacherId: 't-1',
      fullName: 'Karan Sharma',
      baseCity: 'Jaipur',
    ),
  ),
];

Widget _wrap(Widget child) {
  return ProviderScope(
    overrides: [
      envConfigProvider.overrideWithValue(_testConfig()),
      currentAppUserProvider.overrideWith(() => _FakeUserNotifier(_parentUser)),
      parentRequirementsProvider.overrideWith((_) async => _sampleRequirements),
      parentMatchesProvider.overrideWith((_) async => _sampleMatches),
      teacherPublicDetailProvider.overrideWith(
        (_, __) async => const TeacherPublicDetail(
          listing: ApprovedTeacherListing(
            teacherId: 't-1',
            fullName: 'Karan Sharma',
            headline: 'M.Sc. Mathematics',
            baseCity: 'Jaipur',
            serviceRadiusKm: 8,
          ),
        ),
      ),
    ],
    child: MaterialApp(
      theme: UserTheme.light,
      home: child,
    ),
  );
}

void main() {
  group('Phase 3H RBAC & Security Boundaries', () {
    test('new Phase 3H routes stay guarded under Parent RBAC', () {
      expect(
        resolveUserAppRedirect(
          null,
          UserRoutePaths.parentRequestConnectPath('t-1'),
        ),
        SharedRoutePaths.signIn,
      );
      expect(
        resolveUserAppRedirect(null, UserRoutePaths.parentRequestSent),
        SharedRoutePaths.signIn,
      );
      expect(
        resolveUserAppRedirect(null, UserRoutePaths.parentActiveTuition),
        SharedRoutePaths.signIn,
      );

      const teacherUser = AppUser(
        id: 't-1',
        roles: [UserRole.teacher],
        activeUserRole: UserRole.teacher,
        email: 'teacher@example.com',
      );
      expect(
        resolveUserAppRedirect(
          teacherUser,
          UserRoutePaths.parentActiveTuition,
        ),
        UserRoutePaths.teacherHome,
      );
      expect(
        resolveUserAppRedirect(
          _parentUser,
          UserRoutePaths.parentActiveTuition,
        ),
        isNull,
      );
    });

    testWidgets('ParentRequirementsScreen renders real statuses and filters',
        (tester) async {
      await tester.pumpWidget(_wrap(const ParentRequirementsScreen()));
      await tester.pumpAndSettle();

      expect(find.text('My Requirements'), findsWidgets);
      expect(find.text('All (1)'), findsOneWidget);
      expect(find.text('Open (1)'), findsOneWidget);
      expect(find.text('Class 10 – Mathematics, Science'), findsOneWidget);
      expect(find.text('View Matches'), findsOneWidget);
    });

    testWidgets('ParentRequestConnectScreen stays fail-closed under C-02',
        (tester) async {
      await tester.pumpWidget(
        _wrap(const ParentRequestConnectScreen(teacherId: 't-1')),
      );
      await tester.pumpAndSettle();

      expect(
        find.text('Matching Initiation Pending Approval (C-02)'),
        findsOneWidget,
      );
      expect(
        find.text('Send Request (Pending C-02 Approval)'),
        findsOneWidget,
      );
      expect(find.text('Chat First'), findsOneWidget);
      final button = tester.widget<FilledButton>(
        find.widgetWithText(
          FilledButton,
          'Send Request (Pending C-02 Approval)',
        ),
      );
      expect(button.onPressed, isNull);
    });

    testWidgets(
        'ParentRequestSentScreen strictly gates confirmation on real record',
        (tester) async {
      await tester.pumpWidget(_wrap(const ParentRequestSentScreen()));
      await tester.pumpAndSettle();
      expect(find.text('No Confirmed Request Found'), findsOneWidget);
      expect(find.textContaining('Successfully'), findsNothing);

      await tester.pumpWidget(
        _wrap(
          const ParentRequestSentScreen(
            request: ConfirmedConnectRequest(
              requestId: 'REQ-REAL-101',
              teacherName: 'Karan Sharma',
              statusLabel: 'Proposed',
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Request Sent Successfully!'), findsOneWidget);
      expect(find.text('Request ID: REQ-REAL-101'), findsOneWidget);
    });

    testWidgets(
        'ParentActiveTuitionScreen shows real active match and honest unavailable states',
        (tester) async {
      await tester.pumpWidget(_wrap(const ParentActiveTuitionScreen()));
      await tester.pumpAndSettle();

      expect(find.text('Karan Sharma'), findsOneWidget);
      expect(find.text('Active Tuition'), findsWidgets);
      expect(find.text('Attendance Tracking'), findsOneWidget);
      expect(find.text('Learning Progress'), findsOneWidget);
      expect(find.text('Recurring Tuition Fee Ledger'), findsOneWidget);
      expect(find.text('Study Material Sharing'), findsOneWidget);
      // Confirm no fabricated attendance percentage appears.
      expect(find.textContaining('85%'), findsNothing);
    });
  });
}
