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
import 'package:user_app/core/config_provider.dart';
import 'package:user_app/features/parent/data/parent_repository.dart';
import 'package:user_app/features/parent/domain/parent_models.dart';

class _TestUserNotifier extends CurrentAppUserNotifier {
  _TestUserNotifier(this._initial);

  final AppUser? _initial;
  int refreshCalls = 0;

  @override
  AppUser? build() => _initial;

  @override
  Future<AppUser?> refresh() async {
    refreshCalls += 1;
    return state;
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

class _FakeParentRepository implements ParentRepository {
  List<ParentAddress> addresses = <ParentAddress>[
    const ParentAddress(
      id: 'addr-1',
      parentId: 'p-1',
      label: 'Home',
      addressLine1: '12 Vidhyadhar Nagar',
      city: 'Jaipur',
      state: 'Rajasthan',
      postalCode: '302039',
      latitude: 26.96,
      longitude: 75.78,
      isPrimary: true,
    ),
    const ParentAddress(
      id: 'addr-2',
      parentId: 'p-1',
      label: 'Grandparents',
      addressLine1: '44 Malviya Nagar',
      city: 'Jaipur',
      state: 'Rajasthan',
      postalCode: '302017',
      latitude: 26.85,
      longitude: 75.82,
      isPrimary: false,
    ),
  ];

  List<TuitionRequirement> requirements = <TuitionRequirement>[
    const TuitionRequirement(
      id: 'req-open',
      parentId: 'p-1',
      addressId: 'addr-1',
      studentGrade: 'Class 10',
      board: 'CBSE',
      status: RequirementStatus.open,
      budgetMin: 3500,
      budgetMax: 5000,
      sessionsPerWeek: 5,
      subjects: <String>['Mathematics', 'Science'],
      preferences: TuitionPreferences(
        preferredGender: 'any',
        preferredDays: <int>[1, 3, 5],
        preferredTimeSlot: '5:00 PM - 6:00 PM',
        mode: 'home',
        preferredLanguage: 'English',
      ),
      addressSummary: 'Home — 12 Vidhyadhar Nagar, Jaipur',
    ),
    const TuitionRequirement(
      id: 'req-draft',
      parentId: 'p-1',
      addressId: 'addr-1',
      studentGrade: 'Class 8',
      board: 'ICSE',
      status: RequirementStatus.draft,
      sessionsPerWeek: 3,
      subjects: <String>['English'],
      preferences: TuitionPreferences(mode: 'online'),
      addressSummary: 'Home — 12 Vidhyadhar Nagar, Jaipur',
    ),
  ];

  List<UserNotificationItem> notifications = <UserNotificationItem>[
    const UserNotificationItem(
      id: 'notif-1',
      type: 'match_update',
      title: 'Requirement Posted',
      body: 'Your requirement for Class 10 is now open.',
    ),
    UserNotificationItem(
      id: 'notif-2',
      type: 'system',
      title: 'Welcome Parent',
      body: 'Account verification complete.',
      readAt: DateTime.utc(2026, 1, 10),
    ),
  ];

  ParentProfileBundle profile = const ParentProfileBundle(
    userId: 'p-1',
    fullName: 'Asha Sharma',
    email: 'parent@example.com',
    phone: '+919876543210',
    guardianRelation: 'Mother',
    emergencyContactPhone: '+919811112222',
    preferredTutorGender: 'any',
    preferredMode: 'home',
    preferredLanguage: 'English',
    maxDistanceKm: 8,
  );

  List<ApprovedTeacherListing> teachers = const <ApprovedTeacherListing>[
    ApprovedTeacherListing(
      teacherId: 't-1',
      fullName: 'Dr. Meera Kulkarni',
      headline: 'CBSE & ICSE Mathematics Specialist',
      bio: '10 years of board exam preparation and Olympiad coaching.',
      baseCity: 'Jaipur',
      hourlyRateMin: 500,
      hourlyRateMax: 800,
      subjects: <TeacherSubjectSummary>[
        TeacherSubjectSummary(
          subjectName: 'Mathematics',
          gradeLevel: 'Class 10',
          board: 'CBSE',
        ),
      ],
    ),
    ApprovedTeacherListing(
      teacherId: 't-2',
      fullName: 'Rohan Joshi',
      headline: 'Science & Physics Tutor',
      bio: 'Interactive conceptual home tutoring across Classes 8-12.',
      baseCity: 'Delhi',
      serviceRadiusKm: 12,
      hourlyRateMin: 400,
      hourlyRateMax: 650,
      subjects: <TeacherSubjectSummary>[
        TeacherSubjectSummary(
          subjectName: 'Physics',
          gradeLevel: 'Class 12',
          board: 'CBSE',
        ),
      ],
    ),
  ];

  List<ParentMatchSummary> matches = <ParentMatchSummary>[];
  String? primaryAddressSet;
  String? deletedAddressId;
  String? fkBlockedAddressId;
  String? markedReadNotificationId;
  String? deletedNotificationId;
  TuitionRequirementInput? lastCreatedRequirement;
  TuitionRequirementInput? lastUpdatedRequirement;
  RequirementStatus? lastUpdatedStatus;
  String? deletedDraftRequirementId;
  bool emptyReviewsOnTeacher = false;
  TeacherSearchFilter? lastSearchFilter;

  @override
  Future<ParentDashboardSummary> loadDashboardSummary() async {
    return ParentDashboardSummary(
      requirementsCount: requirements.length,
      openRequirementsCount:
          requirements.where((r) => r.status == RequirementStatus.open).length,
      matchesCount: matches.length,
      unreadNotificationsCount: notifications.where((n) => n.isUnread).length,
      approvedTeachersCount: teachers.length,
      addressCount: addresses.length,
      recentNotifications: notifications.take(3).toList(),
      recentRequirements: requirements.take(3).toList(),
    );
  }

  @override
  Future<List<UserNotificationItem>> loadNotifications() async => notifications;

  @override
  Future<void> markNotificationRead(String notificationId) async {
    markedReadNotificationId = notificationId;
    notifications = notifications
        .map(
          (n) => n.id == notificationId
              ? UserNotificationItem(
                  id: n.id,
                  type: n.type,
                  title: n.title,
                  body: n.body,
                  readAt: DateTime.utc(2026, 2),
                  createdAt: n.createdAt,
                )
              : n,
        )
        .toList();
  }

  @override
  Future<void> deleteNotification(String notificationId) async {
    deletedNotificationId = notificationId;
    notifications = notifications.where((n) => n.id != notificationId).toList();
  }

  @override
  Future<ParentProfileBundle> loadProfileBundle() async => profile;

  @override
  Future<ParentProfileBundle> updateProfileBundle({
    required String fullName,
    String? phone,
    String? guardianRelation,
    String? emergencyContactPhone,
    String? preferredTutorGender,
    String? preferredMode,
    String? preferredLanguage,
    int? maxDistanceKm,
  }) async {
    profile = ParentProfileBundle(
      userId: profile.userId,
      fullName: fullName,
      email: profile.email,
      phone: phone,
      guardianRelation: guardianRelation,
      emergencyContactPhone: emergencyContactPhone,
      preferredTutorGender: preferredTutorGender,
      preferredMode: preferredMode,
      preferredLanguage: preferredLanguage,
      maxDistanceKm: maxDistanceKm,
    );
    return profile;
  }

  @override
  Future<List<ParentAddress>> loadAddresses() async => addresses;

  @override
  Future<void> setPrimaryAddress(String addressId) async {
    primaryAddressSet = addressId;
    addresses = addresses
        .map(
          (a) => ParentAddress(
            id: a.id,
            parentId: a.parentId,
            label: a.label,
            addressLine1: a.addressLine1,
            addressLine2: a.addressLine2,
            city: a.city,
            state: a.state,
            postalCode: a.postalCode,
            latitude: a.latitude,
            longitude: a.longitude,
            isPrimary: a.id == addressId,
          ),
        )
        .toList();
  }

  @override
  Future<void> deleteAddress(String addressId) async {
    if (fkBlockedAddressId == addressId) {
      throw const ParentApiException(
        'This address is linked to an existing tuition requirement and cannot be deleted.',
        code: '23503',
      );
    }
    deletedAddressId = addressId;
    addresses = addresses.where((a) => a.id != addressId).toList();
  }

  @override
  Future<List<TuitionRequirement>> loadRequirements() async => requirements;

  @override
  Future<TuitionRequirement> loadRequirementDetail(String requirementId) async {
    return requirements.firstWhere(
      (r) => r.id == requirementId,
      orElse: () => throw const ParentApiException(
        'Requirement not found',
        code: 'NOT_FOUND',
      ),
    );
  }

  @override
  Future<TuitionRequirement> createRequirement(
    TuitionRequirementInput input,
  ) async {
    lastCreatedRequirement = input;
    final created = TuitionRequirement(
      id: 'req-created-${requirements.length + 1}',
      parentId: 'p-1',
      addressId: input.addressId,
      studentGrade: input.studentGrade,
      board: input.board,
      status: input.status,
      budgetMin: input.budgetMin,
      budgetMax: input.budgetMax,
      sessionsPerWeek: input.sessionsPerWeek,
      notes: input.notes,
      subjects: input.subjects,
      preferences: input.preferences,
      addressSummary: addresses
          .firstWhere(
            (a) => a.id == input.addressId,
            orElse: () => addresses.first,
          )
          .shortSummary,
    );
    requirements = <TuitionRequirement>[created, ...requirements];
    return created;
  }

  @override
  Future<TuitionRequirement> updateRequirement(
    String requirementId,
    TuitionRequirementInput input,
  ) async {
    lastUpdatedRequirement = input;
    final updated = TuitionRequirement(
      id: requirementId,
      parentId: 'p-1',
      addressId: input.addressId,
      studentGrade: input.studentGrade,
      board: input.board,
      status: input.status,
      budgetMin: input.budgetMin,
      budgetMax: input.budgetMax,
      sessionsPerWeek: input.sessionsPerWeek,
      notes: input.notes,
      subjects: input.subjects,
      preferences: input.preferences,
      addressSummary: addresses
          .firstWhere(
            (a) => a.id == input.addressId,
            orElse: () => addresses.first,
          )
          .shortSummary,
    );
    requirements =
        requirements.map((r) => r.id == requirementId ? updated : r).toList();
    return updated;
  }

  @override
  Future<TuitionRequirement> updateRequirementStatus(
    String requirementId,
    RequirementStatus status,
  ) async {
    lastUpdatedStatus = status;
    final current = await loadRequirementDetail(requirementId);
    final updated = TuitionRequirement(
      id: current.id,
      parentId: current.parentId,
      addressId: current.addressId,
      studentGrade: current.studentGrade,
      board: current.board,
      status: status,
      budgetMin: current.budgetMin,
      budgetMax: current.budgetMax,
      sessionsPerWeek: current.sessionsPerWeek,
      notes: current.notes,
      subjects: current.subjects,
      preferences: current.preferences,
      addressSummary: current.addressSummary,
    );
    requirements =
        requirements.map((r) => r.id == requirementId ? updated : r).toList();
    return updated;
  }

  @override
  Future<void> deleteDraftRequirement(String requirementId) async {
    deletedDraftRequirementId = requirementId;
    requirements = requirements.where((r) => r.id != requirementId).toList();
  }

  @override
  Future<List<ApprovedTeacherListing>> listApprovedTeachers(
    TeacherSearchFilter filter,
  ) async {
    lastSearchFilter = filter;
    final subjectQuery = filter.subject?.trim().toLowerCase() ?? '';
    final gradeQuery = filter.gradeLevel?.trim().toLowerCase() ?? '';
    final cityQuery = filter.city?.trim().toLowerCase() ?? '';

    final filtered = teachers.where((teacher) {
      final matchCity = cityQuery.isEmpty ||
          (teacher.baseCity?.toLowerCase().contains(cityQuery) ?? false);
      final matchSubject = subjectQuery.isEmpty ||
          teacher.subjects.any(
            (s) => s.subjectName.toLowerCase().contains(subjectQuery),
          );
      final matchGrade = gradeQuery.isEmpty ||
          teacher.subjects.any(
            (s) => s.gradeLevel.toLowerCase().contains(gradeQuery),
          );
      return matchCity && matchSubject && matchGrade;
    }).toList();

    if (filter.offset >= filtered.length) {
      return const <ApprovedTeacherListing>[];
    }
    return filtered.skip(filter.offset).take(filter.limit).toList();
  }

  @override
  Future<TeacherPublicDetail> loadTeacherPublicDetail(
    String teacherId, {
    ApprovedTeacherListing? knownListing,
  }) async {
    final listing = knownListing ??
        teachers.firstWhere(
          (t) => t.teacherId == teacherId,
          orElse: () => throw const ParentApiException(
            'Teacher not found',
            code: 'NOT_FOUND',
          ),
        );
    return TeacherPublicDetail(
      listing: listing,
      qualifications: const <TeacherQualificationItem>[
        TeacherQualificationItem(
          id: 'qual-1',
          degree: 'M.Sc. Mathematics',
          institution: 'University of Rajasthan',
          graduationYear: 2016,
        ),
      ],
      experience: <TeacherExperienceItem>[
        TeacherExperienceItem(
          id: 'exp-1',
          organization: 'St. Xavier School',
          roleTitle: 'Senior Mathematics Teacher',
          startDate: DateTime.utc(2017, 6),
          description: 'Taught CBSE Classes 9 to 12.',
        ),
      ],
      availability: const <TeacherAvailabilitySlot>[
        TeacherAvailabilitySlot(
          id: 'av-1',
          dayOfWeek: 1,
          startTime: '16:00',
          endTime: '19:00',
        ),
      ],
      publishedReviews: emptyReviewsOnTeacher
          ? const <PublishedTeacherReview>[]
          : const <PublishedTeacherReview>[
              PublishedTeacherReview(
                id: 'rev-1',
                rating: 5,
                comment: 'Very clear explanations and punctual.',
              ),
            ],
    );
  }

  @override
  Future<List<ParentMatchSummary>> loadParentMatches() async => matches;

  @override
  Future<ParentMatchSummary> loadParentMatchDetail(String matchId) async {
    return matches.firstWhere(
      (m) => m.matchId == matchId,
      orElse: () => throw const ParentApiException(
        'Match not found',
        code: 'NOT_FOUND',
      ),
    );
  }
}

EnvConfig _testConfig() => EnvConfig.validated(
      environment: AppEnvironment.development,
      supabaseUrl: 'https://test.supabase.co',
      supabaseAnonKey: 'test-anon-key',
    );

const AppUser _activeParent = AppUser(
  id: 'p-1',
  email: 'parent@example.com',
  fullName: 'Asha Sharma',
  roles: <UserRole>[UserRole.parent],
  activeUserRole: UserRole.parent,
);

Widget _buildParentTestApp({
  required _FakeParentRepository repo,
  _TestUserNotifier? userNotifier,
}) {
  return ProviderScope(
    overrides: [
      envConfigProvider.overrideWithValue(_testConfig()),
      currentAppUserProvider.overrideWith(
        () => userNotifier ?? _TestUserNotifier(_activeParent),
      ),
      parentRepositoryProvider.overrideWithValue(repo),
    ],
    child: const UserApp(),
  );
}

void main() {
  group('Milestone 3B RBAC for all Parent routes', () {
    test('blocks teacher and unauthenticated users from every new Parent route',
        () {
      const teacher = AppUser(
        id: 't-1',
        email: 'teacher@example.com',
        fullName: 'Teacher User',
        roles: <UserRole>[UserRole.teacher],
        activeUserRole: UserRole.teacher,
      );

      final parentRoutes = <String>[
        UserRoutePaths.parentHome,
        UserRoutePaths.parentNotifications,
        UserRoutePaths.parentProfile,
        UserRoutePaths.parentProfileEdit,
        UserRoutePaths.parentAddresses,
        UserRoutePaths.parentFindTeachers,
        UserRoutePaths.parentTeacherDetailPath('t-1'),
        UserRoutePaths.parentRequirements,
        UserRoutePaths.parentRequirementNew,
        UserRoutePaths.parentRequirementDetailPath('req-1'),
        UserRoutePaths.parentRequirementEditPath('req-1'),
        UserRoutePaths.parentMatches,
        UserRoutePaths.parentMatchDetailPath('m-1'),
      ];

      for (final route in parentRoutes) {
        expect(resolveUserAppRedirect(null, route), SharedRoutePaths.signIn);
        expect(
          resolveUserAppRedirect(teacher, route),
          UserRoutePaths.teacherHome,
        );
        expect(resolveUserAppRedirect(_activeParent, route), isNull);
      }
    });
  });

  group('Milestone 3B Dashboard, Notifications, Profile & Addresses', () {
    testWidgets(
      'Dashboard renders live metrics, missing-address warning, and Notifications actions work on mobile',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        final repo = _FakeParentRepository()..addresses = <ParentAddress>[];
        await tester.pumpWidget(_buildParentTestApp(repo: repo));
        await tester.pumpAndSettle();

        expect(find.text('Your Activity'), findsOneWidget);
        expect(find.text('Service Address Required'), findsOneWidget);
        expect(find.text('Open\nRequests'), findsOneWidget);
        expect(find.text('Unread\nAlerts'), findsOneWidget);
        expect(tester.takeException(), isNull);

        await tester.ensureVisible(find.text('Unread\nAlerts'));
        await tester.tap(find.text('Unread\nAlerts'));
        await tester.pumpAndSettle();

        expect(find.text('Requirement Posted'), findsOneWidget);
        expect(find.text('Mark Read'), findsOneWidget);

        await tester.tap(find.text('Mark Read'));
        await tester.pumpAndSettle();
        expect(repo.markedReadNotificationId, 'notif-1');
        expect(find.text('Mark Read'), findsNothing);

        await tester.tap(find.text('Dismiss').first);
        await tester.pumpAndSettle();
        expect(repo.deletedNotificationId, 'notif-1');
        expect(find.text('Requirement Posted'), findsNothing);
      },
    );

    testWidgets(
      'Parent Profile edits profile & preferences and Saved Addresses handles primary + FK error',
      (tester) async {
        tester.view.physicalSize = const Size(1280, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        final repo = _FakeParentRepository()..fkBlockedAddressId = 'addr-1';
        await tester.pumpWidget(_buildParentTestApp(repo: repo));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Profile'));
        await tester.pumpAndSettle();
        expect(find.text('Guardian & Learning Preferences'), findsOneWidget);
        expect(find.text('Mother'), findsOneWidget);

        await tester.tap(find.text('Edit Profile & Preferences'));
        await tester.pumpAndSettle();
        expect(find.text('Edit Parent Profile'), findsOneWidget);
        expect(find.text('Edit Profile & Preferences'), findsOneWidget);

        await tester.enterText(
          find.widgetWithText(AppTextField, 'Full Name'),
          'Asha Verma',
        );
        await tester.ensureVisible(find.text('Save Changes'));
        await tester.tap(find.text('Save Changes'));
        await tester.pumpAndSettle();
        expect(repo.profile.fullName, 'Asha Verma');
        await tester.ensureVisible(
          find.text('Parent profile and preferences updated cleanly.'),
        );
        expect(
          find.text('Parent profile and preferences updated cleanly.'),
          findsOneWidget,
        );

        await tester.ensureVisible(find.text('Back to Profile'));
        await tester.tap(find.text('Back to Profile'));
        await tester.pumpAndSettle();

        await tester.tap(
          find.widgetWithText(SecondaryButton, 'Saved Addresses'),
        );
        await tester.pumpAndSettle();
        expect(find.text('Home'), findsWidgets);
        expect(find.text('Grandparents'), findsOneWidget);

        await tester.ensureVisible(find.text('Set as Primary'));
        await tester.tap(find.text('Set as Primary'));
        await tester.pumpAndSettle();
        expect(repo.primaryAddressSet, 'addr-2');

        // Attempting to delete an address referenced by a requirement displays typed error.
        await tester.ensureVisible(find.text('Remove').first);
        await tester.tap(find.text('Remove').first);
        await tester.pumpAndSettle();
        expect(
          find.textContaining('cannot be deleted'),
          findsOneWidget,
        );
      },
    );
  });

  group('Milestone 3B Tuition Requirements Wizard, Detail & Statuses', () {
    testWidgets(
      '6-step creation wizard publishes requirement, then status transitions and draft deletion work',
      (tester) async {
        tester.view.physicalSize = const Size(1280, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        final repo = _FakeParentRepository();
        await tester.pumpWidget(_buildParentTestApp(repo: repo));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Requests'));
        await tester.pumpAndSettle();
        expect(find.text('Class 10 – Mathematics, Science'), findsOneWidget);
        expect(find.text('Class 8 – English'), findsOneWidget);

        // Filter to Draft only
        await tester.ensureVisible(find.text('Draft (1)'));
        await tester.tap(find.text('Draft (1)'));
        await tester.pumpAndSettle();
        expect(find.text('Class 8 – English'), findsOneWidget);
        expect(find.text('Class 10 – Mathematics, Science'), findsNothing);

        // Reset filter to All
        await tester.ensureVisible(find.text('All (2)'));
        await tester.tap(find.text('All (2)'));
        await tester.pumpAndSettle();

        // Launch New Requirement Wizard
        await tester.tap(find.text('New Requirement'));
        await tester.pumpAndSettle();

        // Step 1: Select Grade
        await tester.tap(find.text('Class 9–10'));
        await tester.tap(find.text('CBSE'));
        await tester.ensureVisible(find.text('Next Step'));
        await tester.tap(find.text('Next Step'));
        await tester.pumpAndSettle();

        // Step 2: Subjects + custom subject
        await tester.tap(find.widgetWithText(FilterChip, 'Mathematics'));
        await tester.ensureVisible(
          find.widgetWithText(AppTextField, 'Add Another Subject'),
        );
        await tester.enterText(
          find.widgetWithText(AppTextField, 'Add Another Subject'),
          'Sanskrit',
        );
        await tester.ensureVisible(find.text('Add Subject'));
        await tester.tap(find.text('Add Subject'));
        await tester.ensureVisible(find.text('Next Step'));
        await tester.tap(find.text('Next Step'));
        await tester.pumpAndSettle();

        // Step 3: Schedule
        await tester.ensureVisible(find.text('Next Step'));
        await tester.tap(find.text('Next Step'));
        await tester.pumpAndSettle();

        // Step 4: Location
        await tester.ensureVisible(find.text('Next Step'));
        await tester.tap(find.text('Next Step'));
        await tester.pumpAndSettle();

        // Step 5: Budget
        await tester.ensureVisible(
          find.widgetWithText(AppTextField, 'Minimum Budget (INR, optional)'),
        );
        await tester.enterText(
          find.widgetWithText(AppTextField, 'Minimum Budget (INR, optional)'),
          '4000',
        );
        await tester.enterText(
          find.widgetWithText(AppTextField, 'Maximum Budget (INR, optional)'),
          '6000',
        );
        await tester.ensureVisible(find.text('Next Step'));
        await tester.tap(find.text('Next Step'));
        await tester.pumpAndSettle();

        // Step 6: Review & Publish
        expect(find.text('Review Tuition Requirement'), findsOneWidget);
        expect(find.text('Mathematics, Sanskrit'), findsOneWidget);

        await tester.ensureVisible(find.text('Publish Requirement'));
        await tester.tap(find.text('Publish Requirement'));
        await tester.pumpAndSettle();

        expect(find.text('Requirement Published'), findsOneWidget);
        expect(repo.lastCreatedRequirement?.studentGrade, 'Class 9–10');
        expect(
          repo.lastCreatedRequirement?.subjects,
          <String>['Mathematics', 'Sanskrit'],
        );
        expect(repo.lastCreatedRequirement?.status, RequirementStatus.open);

        // Open created requirement detail and transition Open -> Paused
        await tester.ensureVisible(find.text('View Requirement Details'));
        await tester.tap(find.text('View Requirement Details'));
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.text('Pause Request'));
        await tester.tap(find.text('Pause Request'));
        await tester.pumpAndSettle();
        expect(repo.lastUpdatedStatus, RequirementStatus.paused);

        // Edit the paused requirement via wizard hydration and save changes
        await tester.ensureVisible(find.text('Edit Requirement'));
        await tester.tap(find.text('Edit Requirement'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('6. Review'));
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.text('Save Changes'));
        await tester.tap(find.text('Save Changes'));
        await tester.pumpAndSettle();
        expect(repo.lastUpdatedRequirement?.studentGrade, 'Class 9–10');
        expect(find.text('Requirement Updated'), findsOneWidget);

        await tester.ensureVisible(find.text('View Requirement Details'));
        await tester.tap(find.text('View Requirement Details'));
        await tester.pumpAndSettle();

        // Return to list, open Draft requirement, verify Delete Draft confirmation works
        await tester.tap(find.byTooltip('More options'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('All Requirements'));
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.text('Class 8 – English'));
        await tester.tap(find.text('Class 8 – English'));
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.text('Delete Draft'));
        await tester.tap(find.text('Delete Draft'));
        await tester.pumpAndSettle();
        expect(find.text('Delete Draft Requirement?'), findsOneWidget);
        await tester.tap(
          find.descendant(
            of: find.byType(AlertDialog),
            matching: find.text('Delete Draft'),
          ),
        );
        await tester.pumpAndSettle();
        expect(repo.deletedDraftRequirementId, 'req-draft');
      },
    );
  });

  group('Milestone 3B Teacher Discovery, Profile, Reviews & Read-Only Matches',
      () {
    testWidgets(
      'Find Teachers filters via RPC, displays qualifications/experience/reviews without PII, and enforces empty C-05 state',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        final repo = _FakeParentRepository();
        await tester.pumpWidget(_buildParentTestApp(repo: repo));
        await tester.pumpAndSettle();

        await tester.ensureVisible(find.text('Find\nTutors'));
        await tester.tap(find.text('Find\nTutors'));
        await tester.pumpAndSettle();

        expect(find.text('Dr. Meera Kulkarni'), findsOneWidget);
        expect(find.text('Rohan Joshi'), findsOneWidget);
        expect(tester.takeException(), isNull);

        await tester.enterText(
          find.widgetWithText(AppTextField, 'City'),
          'Jaipur',
        );
        await tester.tap(find.text('Search Tutors'));
        await tester.pumpAndSettle();

        expect(repo.lastSearchFilter?.city, 'Jaipur');
        expect(find.text('Dr. Meera Kulkarni'), findsOneWidget);
        expect(find.text('Rohan Joshi'), findsNothing);

        await tester.ensureVisible(
          find.text('View Profile & Qualifications'),
        );
        await tester.tap(find.text('View Profile & Qualifications'));
        await tester.pumpAndSettle();

        await tester.ensureVisible(
          find.text('Very clear explanations and punctual.'),
        );
        expect(
          find.text('Very clear explanations and punctual.'),
          findsOneWidget,
        );
        await tester.ensureVisible(find.text('Monday: 16:00 – 19:00'));
        expect(find.text('Monday: 16:00 – 19:00'), findsOneWidget);
        await tester.ensureVisible(find.text('Qualification'));
        await tester.tap(find.text('Qualification'));
        await tester.pumpAndSettle();
        expect(find.text('M.Sc. Mathematics'), findsWidgets);
        await tester.tap(find.text('Experience'));
        await tester.pumpAndSettle();
        expect(find.text('Senior Mathematics Teacher'), findsOneWidget);
        // Zero PII or certificate path exposed
        expect(find.textContaining('@example.com'), findsNothing);
        expect(find.textContaining('.pdf'), findsNothing);
      },
    );

    testWidgets(
      'Teacher Profile displays empty state for unpublished reviews under C-05',
      (tester) async {
        final repo = _FakeParentRepository()..emptyReviewsOnTeacher = true;
        await tester.pumpWidget(_buildParentTestApp(repo: repo));
        await tester.pumpAndSettle();

        await tester.ensureVisible(find.text('Find\nTutors'));
        await tester.tap(find.text('Find\nTutors'));
        await tester.pumpAndSettle();
        await tester.ensureVisible(
          find.text('View Profile & Qualifications').first,
        );
        await tester.tap(find.text('View Profile & Qualifications').first);
        await tester.pumpAndSettle();

        await tester.ensureVisible(find.text('No published reviews yet.'));
        expect(find.text('No published reviews yet.'), findsOneWidget);
      },
    );

    testWidgets(
      'Parent Matches shows C-02 pending-approval banner and immutable match history timeline',
      (tester) async {
        tester.view.physicalSize = const Size(1280, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        final repo = _FakeParentRepository();
        repo.matches = <ParentMatchSummary>[
          ParentMatchSummary(
            matchId: 'match-1',
            requirementId: 'req-open',
            teacherId: 't-1',
            status: 'proposed',
            requirementGrade: 'Class 10',
            requirementSubjects: const <String>['Mathematics', 'Science'],
            teacherSummary: repo.teachers.first,
            matchScore: 92.5,
            history: <MatchHistoryEntry>[
              MatchHistoryEntry(
                id: 'hist-1',
                toStatus: 'proposed',
                reason: 'Assigned by matching coordinator',
                createdAt: DateTime.utc(2026, 2, 10, 9),
              ),
            ],
          ),
        ];

        await tester.pumpWidget(_buildParentTestApp(repo: repo));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Matched\nTutors'));
        await tester.pumpAndSettle();

        expect(
          find.text('Participant Actions Pending Approval (C-02)'),
          findsOneWidget,
        );
        expect(find.text('Dr. Meera Kulkarni'), findsOneWidget);

        await tester.tap(find.text('View Match'));
        await tester.pumpAndSettle();

        expect(find.text('Read-Only Match Status (C-02)'), findsOneWidget);
        expect(find.text('Match Status History'), findsOneWidget);
        expect(
          find.text('Assigned by matching coordinator'),
          findsOneWidget,
        );
        expect(find.text('Accept Match'), findsNothing);
        expect(find.text('Reject Match'), findsNothing);
      },
    );
  });
}
