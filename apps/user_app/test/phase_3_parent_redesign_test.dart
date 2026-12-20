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
import 'package:user_app/features/parent/application/parent_phase3_providers.dart';
import 'package:user_app/features/parent/application/parent_providers.dart';
import 'package:user_app/features/parent/domain/parent_models.dart';
import 'package:user_app/features/parent/presentation/parent_compare_tutors_screen.dart';
import 'package:user_app/features/parent/presentation/parent_home_screen.dart';
import 'package:user_app/features/parent/presentation/parent_matches_screen.dart';
import 'package:user_app/features/parent/presentation/parent_saved_tutors_screen.dart';
import 'package:user_app/features/parent/presentation/parent_teacher_detail_screen.dart';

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
  id: 'parent-p3',
  fullName: 'Ananya Verma',
  email: 'ananya@example.com',
  roles: [UserRole.parent],
  activeUserRole: UserRole.parent,
);

const _sampleTeachers = <ApprovedTeacherListing>[
  ApprovedTeacherListing(
    teacherId: 't-101',
    fullName: 'Vikram Mehta',
    headline: 'M.Sc. Mathematics, 5+ yrs coaching',
    bio: 'Focused on concept clarity and board exam readiness.',
    baseCity: 'Jaipur',
    serviceRadiusKm: 8,
    hourlyRateMin: 400,
    hourlyRateMax: 550,
    isAcceptingStudents: true,
    subjects: [
      TeacherSubjectSummary(
        subjectName: 'Mathematics',
        gradeLevel: 'Class 10',
        board: 'CBSE',
      ),
    ],
  ),
  ApprovedTeacherListing(
    teacherId: 't-102',
    fullName: 'Meera Joshi',
    headline: 'B.Ed. Physics & Chemistry',
    bio: 'Structured weekly practice and clear explanations.',
    baseCity: 'Jaipur',
    serviceRadiusKm: 6,
    hourlyRateMin: 450,
    hourlyRateMax: 600,
    isAcceptingStudents: true,
    subjects: [
      TeacherSubjectSummary(
        subjectName: 'Physics',
        gradeLevel: 'Class 12',
        board: 'CBSE',
      ),
    ],
  ),
];

final _sampleSummary = ParentDashboardSummary(
  requirementsCount: 2,
  openRequirementsCount: 1,
  matchesCount: 1,
  unreadNotificationsCount: 2,
  approvedTeachersCount: 2,
  addressCount: 1,
  recentRequirements: [
    TuitionRequirement(
      id: 'req-1',
      parentId: 'parent-p3',
      addressId: 'addr-1',
      studentGrade: 'Class 10',
      board: 'CBSE',
      subjects: const ['Mathematics', 'Science'],
      status: RequirementStatus.open,
    ),
  ],
);

const _sampleMatches = <ParentMatchSummary>[
  ParentMatchSummary(
    matchId: 'match-1',
    requirementId: 'req-1',
    teacherId: 't-101',
    status: 'proposed',
    requirementGrade: 'Class 10',
    requirementSubjects: ['Mathematics', 'Science'],
    teacherSummary: ApprovedTeacherListing(
      teacherId: 't-101',
      fullName: 'Vikram Mehta',
      baseCity: 'Jaipur',
    ),
  ),
];

Widget _wrapWithOverrides(
  Widget child, {
  List<String> initialCompareIds = const [],
  Set<String> initialSavedIds = const {},
}) {
  return ProviderScope(
    overrides: [
      envConfigProvider.overrideWithValue(_testConfig()),
      currentAppUserProvider.overrideWith(() => _FakeUserNotifier(_parentUser)),
      parentDashboardProvider.overrideWith((_) async => _sampleSummary),
      parentAddressesProvider.overrideWith(
        (_) async => const [
          ParentAddress(
            id: 'addr-1',
            parentId: 'parent-p3',
            label: 'Home',
            addressLine1: '12 Park Road',
            city: 'Jaipur',
            state: 'Rajasthan',
            postalCode: '302001',
            latitude: 26.91,
            longitude: 75.78,
            isPrimary: true,
          ),
        ],
      ),
      approvedTeachersProvider.overrideWith((_, __) async => _sampleTeachers),
      parentMatchesProvider.overrideWith((_) async => _sampleMatches),
      teacherPublicDetailProvider.overrideWith(
        (_, __) async => const TeacherPublicDetail(
          listing: ApprovedTeacherListing(
            teacherId: 't-101',
            fullName: 'Vikram Mehta',
            headline: 'M.Sc. Mathematics',
            bio: 'Concept-driven home tutoring.',
            baseCity: 'Jaipur',
            serviceRadiusKm: 8,
            hourlyRateMin: 400,
            hourlyRateMax: 550,
            isAcceptingStudents: true,
            subjects: [
              TeacherSubjectSummary(
                subjectName: 'Mathematics',
                gradeLevel: 'Class 10',
                board: 'CBSE',
              ),
            ],
          ),
          qualifications: [
            TeacherQualificationItem(
              id: 'q-1',
              degree: 'M.Sc. Mathematics',
              institution: 'Rajasthan University',
              graduationYear: 2020,
            ),
          ],
          experience: [],
          availability: [],
          publishedReviews: [
            PublishedTeacherReview(
              id: 'r-1',
              rating: 5,
              comment: 'Explains every concept clearly.',
            ),
          ],
        ),
      ),
      compareTutorIdsProvider
          .overrideWith((_) => CompareTutorIdsNotifier(initialCompareIds)),
      savedTutorIdsProvider
          .overrideWith((_) => SavedTutorIdsNotifier(initialSavedIds)),
    ],
    child: MaterialApp(
      theme: UserTheme.light,
      home: child,
    ),
  );
}

void main() {
  group('Phase 3 providers & RBAC', () {
    test('CompareTutorIdsNotifier enforces max 3 tutors', () {
      final notifier = CompareTutorIdsNotifier();
      expect(notifier.toggle('t-1'), isTrue);
      expect(notifier.toggle('t-2'), isTrue);
      expect(notifier.toggle('t-3'), isTrue);
      expect(notifier.toggle('t-4'), isFalse);
      expect(notifier.state, ['t-1', 't-2', 't-3']);

      notifier.remove('t-2');
      expect(notifier.state, ['t-1', 't-3']);
      expect(notifier.toggle('t-4'), isTrue);
      notifier.clear();
      expect(notifier.state, isEmpty);
    });

    test('SavedTutorIdsNotifier toggles and removes session bookmarks', () {
      final notifier = SavedTutorIdsNotifier()..toggle('t-1');
      expect(notifier.state, {'t-1'});
      notifier.toggle('t-1');
      expect(notifier.state, isEmpty);
    });

    test('Compare & Saved routes stay strictly guarded under Parent RBAC', () {
      expect(
        resolveUserAppRedirect(null, UserRoutePaths.parentCompareTutors),
        SharedRoutePaths.signIn,
      );
      expect(
        resolveUserAppRedirect(null, UserRoutePaths.parentSavedTutors),
        SharedRoutePaths.signIn,
      );

      const teacherUser = AppUser(
        id: 't-1',
        roles: [UserRole.teacher],
        activeUserRole: UserRole.teacher,
        email: 'teacher@example.com',
      );
      expect(
        resolveUserAppRedirect(teacherUser, UserRoutePaths.parentCompareTutors),
        UserRoutePaths.teacherHome,
      );
      expect(
        resolveUserAppRedirect(teacherUser, UserRoutePaths.parentSavedTutors),
        UserRoutePaths.teacherHome,
      );

      expect(
        resolveUserAppRedirect(_parentUser, UserRoutePaths.parentCompareTutors),
        isNull,
      );
      expect(
        resolveUserAppRedirect(_parentUser, UserRoutePaths.parentSavedTutors),
        isNull,
      );
    });
  });

  group('Phase 3 Parent screens render cleanly with real data boundaries', () {
    testWidgets('ParentHomeScreen renders real greeting, metrics & previews',
        (tester) async {
      await tester.pumpWidget(_wrapWithOverrides(const ParentHomeScreen()));
      await tester.pumpAndSettle();

      expect(find.text('Hello, Ananya Verma'), findsOneWidget);
      expect(find.text('Jaipur, Rajasthan'), findsOneWidget);
      expect(find.text('Your Activity'), findsOneWidget);
      expect(find.text('Approved Tutors for You'), findsOneWidget);
      expect(find.text('Vikram Mehta'), findsOneWidget);
      // Confirm no hardcoded reference sample names leak in.
      expect(find.textContaining('Jai Kumar'), findsNothing);
      expect(find.textContaining('Paharpur'), findsNothing);
    });

    testWidgets('ParentMatchesScreen keeps C-02 notice and compare toggle',
        (tester) async {
      await tester.pumpWidget(_wrapWithOverrides(const ParentMatchesScreen()));
      await tester.pumpAndSettle();

      expect(find.text('Matched Tutors (1)'), findsOneWidget);
      expect(
        find.text('Participant Actions Pending Approval (C-02)'),
        findsOneWidget,
      );
      expect(find.text('Vikram Mehta'), findsOneWidget);
      expect(find.text('Compare (0)'), findsOneWidget);
    });

    testWidgets('ParentCompareTutorsScreen compares neutrally without fake Best Match',
        (tester) async {
      await tester.pumpWidget(
        _wrapWithOverrides(
          const ParentCompareTutorsScreen(),
          initialCompareIds: const ['t-101', 't-102'],
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Selected Tutors (2/3)'), findsOneWidget);
      expect(find.text('Vikram Mehta'), findsOneWidget);
      expect(find.text('Meera Joshi'), findsOneWidget);
      expect(find.text('Neutral Side-by-Side Comparison'), findsOneWidget);
      expect(find.text('Best Match'), findsNothing);
    });

    testWidgets('ParentSavedTutorsScreen discloses session-only persistence',
        (tester) async {
      await tester.pumpWidget(
        _wrapWithOverrides(
          const ParentSavedTutorsScreen(),
          initialSavedIds: const {'t-101'},
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Session Shortlist'), findsOneWidget);
      expect(find.text('Vikram Mehta'), findsOneWidget);
      expect(find.text('Mathematics'), findsWidgets);
    });

    testWidgets('ParentTeacherDetailScreen keeps documents private',
        (tester) async {
      await tester.pumpWidget(
        _wrapWithOverrides(
          const ParentTeacherDetailScreen(teacherId: 't-101'),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Vikram Mehta'), findsOneWidget);
      expect(find.text('5.0 (1 review)'), findsOneWidget);
      await tester.ensureVisible(find.text('Documents'));
      await tester.tap(find.text('Documents'));
      await tester.pumpAndSettle();
      expect(
        find.textContaining('never exposed publicly'),
        findsOneWidget,
      );
    });
  });
}
