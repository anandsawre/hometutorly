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
import 'package:user_app/app/app.dart';
import 'package:user_app/app/router/user_router.dart';
import 'package:user_app/core/config_provider.dart';
import 'package:user_app/features/communication/data/communication_repository.dart';
import 'package:user_app/features/communication/domain/communication_models.dart';
import 'package:user_app/features/parent/data/parent_repository.dart';
import 'package:user_app/features/parent/domain/parent_models.dart';
import 'package:user_app/features/teacher/data/teacher_payment_repository.dart';
import 'package:user_app/features/teacher/data/teacher_repository.dart';
import 'package:user_app/features/teacher/data/teacher_unlock_repository.dart';
import 'package:user_app/features/teacher/domain/teacher_models.dart';
import 'package:user_app/features/teacher/domain/teacher_payment_models.dart';
import 'package:user_app/features/teacher/domain/teacher_unlock_models.dart';

const _qaOutRoot = '../../docs/visual-qa/phase-3g';

const Size _mobile = Size(390, 844);
const Size _tablet = Size(800, 1024);
const Size _desktop = Size(1280, 800);

const _parentUser = AppUser(
  id: 'p-1',
  email: 'asha.sharma@example.com',
  fullName: 'Asha Sharma',
  roles: [UserRole.parent],
  activeUserRole: UserRole.parent,
);

const _teacherUser = AppUser(
  id: 't-1',
  email: 'meera.kulkarni@example.com',
  fullName: 'Dr. Meera Kulkarni',
  roles: [UserRole.teacher],
  activeUserRole: UserRole.teacher,
);

const _dualRoleUser = AppUser(
  id: 'd-1',
  email: 'dual.user@example.com',
  fullName: 'Priya Nair',
  roles: [UserRole.parent, UserRole.teacher],
);

const _noRoleUser = AppUser(
  id: 'o-1',
  email: 'new.user@example.com',
  fullName: 'Karan Verma',
);

const _suspendedUser = AppUser(
  id: 's-1',
  email: 'suspended@example.com',
  fullName: 'Blocked Account',
  roles: [UserRole.parent],
  activeUserRole: UserRole.parent,
  status: AccountStatus.suspended,
);

EnvConfig _qaConfig() => EnvConfig.validated(
      environment: AppEnvironment.development,
      supabaseUrl: 'https://test.supabase.co',
      supabaseAnonKey: 'test-anon-key',
    );

class _QaUserNotifier extends CurrentAppUserNotifier {
  _QaUserNotifier(this._initial);

  final AppUser? _initial;

  @override
  AppUser? build() => _initial;

  @override
  Future<AppUser?> refresh() async => state;
}

class _QaParentRepository extends UninitializedParentRepository {
  const _QaParentRepository({
    this.emptyRequirements = false,
    this.throwOnSearch = false,
  });

  final bool emptyRequirements;
  final bool throwOnSearch;

  static const _addresses = <ParentAddress>[
    ParentAddress(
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
    ParentAddress(
      id: 'addr-2',
      parentId: 'p-1',
      label: 'Grandparents Home',
      addressLine1: '44 Malviya Nagar',
      city: 'Jaipur',
      state: 'Rajasthan',
      postalCode: '302017',
      latitude: 26.85,
      longitude: 75.82,
      isPrimary: false,
    ),
  ];

  static const _requirements = <TuitionRequirement>[
    TuitionRequirement(
      id: 'req-open-1',
      parentId: 'p-1',
      addressId: 'addr-1',
      studentGrade: 'Class 10',
      board: 'CBSE',
      status: RequirementStatus.open,
      budgetMin: 4000,
      budgetMax: 6000,
      sessionsPerWeek: 5,
      subjects: <String>['Mathematics', 'Physics'],
      preferences: TuitionPreferences(
        preferredGender: 'any',
        preferredDays: <int>[1, 3, 5],
        preferredTimeSlot: '5:00 PM – 6:30 PM',
        mode: 'home',
        preferredLanguage: 'English',
      ),
      addressSummary: 'Home — Vidhyadhar Nagar, Jaipur',
    ),
  ];

  static final _notifications = <UserNotificationItem>[
    const UserNotificationItem(
      id: 'n-1',
      type: 'match_update',
      title: 'New Tutor Matched',
      body: 'Dr. Meera Kulkarni matched with Class 10 Mathematics.',
    ),
    UserNotificationItem(
      id: 'n-2',
      type: 'system',
      title: 'Requirement Published',
      body: 'Your Class 8 ICSE tuition request is now live.',
      readAt: DateTime.utc(2026, 6),
    ),
  ];

  static const _teacherListing = ApprovedTeacherListing(
    teacherId: 't-1',
    fullName: 'Dr. Meera Kulkarni',
    headline: 'CBSE & ICSE Mathematics Specialist',
    bio:
        '10 years of board exam preparation, Olympiad coaching, and concept mastery for Classes 9–12.',
    baseCity: 'Jaipur',
    serviceRadiusKm: 12,
    hourlyRateMin: 500,
    hourlyRateMax: 800,
    subjects: <TeacherSubjectSummary>[
      TeacherSubjectSummary(
        subjectName: 'Mathematics',
        gradeLevel: 'Class 10',
        board: 'CBSE',
      ),
      TeacherSubjectSummary(
        subjectName: 'Physics',
        gradeLevel: 'Class 12',
        board: 'CBSE',
      ),
    ],
  );

  static final _match = ParentMatchSummary(
    matchId: 'm-1',
    requirementId: 'req-open-1',
    teacherId: 't-1',
    status: 'contact_unlocked',
    requirementGrade: 'Class 10',
    requirementSubjects: const <String>['Mathematics', 'Physics'],
    teacherSummary: _teacherListing,
    matchScore: 94,
    history: <MatchHistoryEntry>[
      MatchHistoryEntry(
        id: 'h-1',
        toStatus: 'proposed',
        reason: 'Matched by platform coordinator',
        createdAt: DateTime.utc(2026, 6, 8, 10),
      ),
      MatchHistoryEntry(
        id: 'h-2',
        fromStatus: 'proposed',
        toStatus: 'contact_unlocked',
        reason: 'Verified Razorpay capture unlocked contact',
        createdAt: DateTime.utc(2026, 6, 10, 10, 31),
      ),
    ],
  );

  @override
  Future<ParentDashboardSummary> loadDashboardSummary() async =>
      ParentDashboardSummary(
        requirementsCount: emptyRequirements ? 0 : 1,
        openRequirementsCount: emptyRequirements ? 0 : 1,
        matchesCount: 1,
        unreadNotificationsCount: 1,
        approvedTeachersCount: 1,
        addressCount: 2,
        recentRequirements: emptyRequirements ? const [] : _requirements,
        recentNotifications: _notifications,
      );

  @override
  Future<ParentProfileBundle> loadProfileBundle() async =>
      const ParentProfileBundle(
        userId: 'p-1',
        fullName: 'Asha Sharma',
        email: 'asha.sharma@example.com',
        phone: '+919876543210',
        guardianRelation: 'Mother',
        emergencyContactPhone: '+919811112222',
        preferredTutorGender: 'any',
        preferredMode: 'home',
        preferredLanguage: 'English',
        maxDistanceKm: 8,
      );

  @override
  Future<List<ParentAddress>> loadAddresses() async => _addresses;

  @override
  Future<List<TuitionRequirement>> loadRequirements() async =>
      emptyRequirements ? const <TuitionRequirement>[] : _requirements;

  @override
  Future<TuitionRequirement> loadRequirementDetail(
    String requirementId,
  ) async =>
      _requirements.first;

  @override
  Future<List<ApprovedTeacherListing>> listApprovedTeachers(
    TeacherSearchFilter filter,
  ) async {
    if (throwOnSearch) {
      throw const ParentApiException(
        'Could not reach tutor directory service. Please retry.',
        code: 'NETWORK_ERROR',
      );
    }
    return const <ApprovedTeacherListing>[_teacherListing];
  }

  @override
  Future<TeacherPublicDetail> loadTeacherPublicDetail(
    String teacherId, {
    ApprovedTeacherListing? knownListing,
  }) async =>
      TeacherPublicDetail(
        listing: knownListing ?? _teacherListing,
        qualifications: const <TeacherQualificationItem>[
          TeacherQualificationItem(
            id: 'q-1',
            degree: 'M.Sc. Mathematics',
            institution: 'University of Rajasthan',
            graduationYear: 2016,
          ),
        ],
        experience: <TeacherExperienceItem>[
          TeacherExperienceItem(
            id: 'e-1',
            roleTitle: 'Senior Mathematics Teacher',
            organization: 'St. Xavier School',
            startDate: DateTime.utc(2017, 6),
          ),
        ],
        availability: const <TeacherAvailabilitySlot>[
          TeacherAvailabilitySlot(
            id: 'a-1',
            dayOfWeek: 1,
            startTime: '16:00',
            endTime: '18:00',
          ),
        ],
        publishedReviews: <PublishedTeacherReview>[
          PublishedTeacherReview(
            id: 'r-1',
            rating: 5,
            comment: 'Very structured and punctual for board exam preparation.',
            createdAt: DateTime.utc(2026, 6, 5),
          ),
        ],
      );

  @override
  Future<List<ParentMatchSummary>> loadParentMatches() async =>
      <ParentMatchSummary>[_match];

  @override
  Future<ParentMatchSummary> loadParentMatchDetail(String matchId) async =>
      _match;

  @override
  Future<List<UserNotificationItem>> loadNotifications() async =>
      _notifications;
}

class _QaTeacherRepository extends UninitializedTeacherRepository {
  const _QaTeacherRepository();

  static const _profile = TeacherProfileDetails(
    userId: 't-1',
    fullName: 'Dr. Meera Kulkarni',
    email: 'meera.kulkarni@example.com',
    phone: '+919876543210',
    headline: 'CBSE & ICSE Mathematics Specialist',
    bio: '10 years of board exam preparation and Olympiad coaching.',
    verificationStatus: VerificationStatus.approved,
    baseCity: 'Jaipur',
    serviceRadiusKm: 12,
    hourlyRateMin: 500,
    hourlyRateMax: 800,
    hasTeacherRow: true,
  );

  static final _fullProfile = TeacherFullProfile(
    profile: _profile,
    qualifications: const <TeacherQualificationRecord>[
      TeacherQualificationRecord(
        id: 'q-1',
        teacherId: 't-1',
        degree: 'M.Sc. Mathematics',
        institution: 'University of Rajasthan',
        graduationYear: 2016,
      ),
      TeacherQualificationRecord(
        id: 'q-2',
        teacherId: 't-1',
        degree: 'B.Ed.',
        institution: 'Jaipur National University',
        graduationYear: 2018,
      ),
    ],
    experience: <TeacherExperienceRecord>[
      TeacherExperienceRecord(
        id: 'e-1',
        teacherId: 't-1',
        organization: 'St. Xavier School',
        roleTitle: 'Senior Mathematics Teacher',
        startDate: DateTime.utc(2017, 6),
      ),
    ],
    subjects: const <TeacherSubjectRecord>[
      TeacherSubjectRecord(
        id: 's-1',
        teacherId: 't-1',
        subjectName: 'Mathematics',
        gradeLevel: 'Class 10',
        board: 'CBSE',
      ),
      TeacherSubjectRecord(
        id: 's-2',
        teacherId: 't-1',
        subjectName: 'Physics',
        gradeLevel: 'Class 12',
        board: 'CBSE',
      ),
    ],
    availability: const <TeacherAvailabilityRecord>[
      TeacherAvailabilityRecord(
        id: 'a-1',
        teacherId: 't-1',
        dayOfWeek: 1,
        startTime: '16:00',
        endTime: '18:00',
      ),
    ],
    documents: const <TeacherDocumentRecord>[
      TeacherDocumentRecord(
        id: 'd-1',
        teacherId: 't-1',
        documentType: 'government_id',
        storageBucket: TeacherDocumentBucket.teacherDocuments,
        storagePath: 't-1/gov_id.pdf',
        status: VerificationStatus.approved,
      ),
      TeacherDocumentRecord(
        id: 'd-2',
        teacherId: 't-1',
        documentType: 'degree_certificate',
        storageBucket: TeacherDocumentBucket.qualificationCertificates,
        storagePath: 't-1/degree.pdf',
        status: VerificationStatus.pending,
      ),
    ],
    publishedReviewsCount: 6,
    averageRating: 4.9,
  );

  static const _opportunity = TuitionOpportunity(
    id: 'req-1',
    studentGrade: 'Class 10',
    board: 'CBSE',
    budgetMin: 4000,
    budgetMax: 6000,
    sessionsPerWeek: 5,
    notes: 'Focused trigonometry, calculus foundations, and board mock tests.',
    subjects: <String>['Mathematics', 'Physics'],
    preferredDays: <int>[1, 3, 5],
    preferredTimeSlot: '5:00 PM – 6:30 PM',
    mode: 'home',
    preferredLanguage: 'English',
  );

  @override
  Future<TeacherFullProfile> loadFullProfile() async => _fullProfile;

  @override
  Future<TeacherDashboardStats> loadDashboardStats() async =>
      TeacherDashboardStats(
        fullProfile: _fullProfile,
        openOpportunitiesCount: 1,
        assignedMatchesCount: 1,
        unlockedMatchesCount: 1,
        unreadNotificationsCount: 2,
        recentOpportunities: const <TuitionOpportunity>[_opportunity],
      );

  @override
  Future<TuitionOpportunity> loadOpportunityDetail(
    String requirementId,
  ) async =>
      _opportunity;

  @override
  Future<List<TeacherMatchHistoryEntry>> loadMatchHistory(
    String matchId,
  ) async =>
      <TeacherMatchHistoryEntry>[
        TeacherMatchHistoryEntry(
          id: 'mh-1',
          toStatus: 'proposed',
          reason: 'Assigned by matching coordinator',
          createdAt: DateTime.utc(2026, 6, 8),
        ),
      ];
}

class _QaPaymentRepository implements TeacherPaymentRepository {
  const _QaPaymentRepository();

  static final _record = TeacherPaymentRecord(
    recordId: 'tx-captured-1',
    orderId: 'order-captured-1',
    matchId: 'match-1',
    teacherUserId: 't-1',
    purpose: 'contact_unlock',
    amountMinor: 19900,
    currency: 'INR',
    gateway: 'razorpay',
    status: PaymentOrderStatus.captured,
    orderStatus: PaymentOrderStatus.captured,
    createdAt: DateTime.utc(2026, 6, 10, 10, 30),
    gatewayOrderId: 'order_rzp_captured_01',
    transactionId: 'tx-captured-1',
    gatewayPaymentId: 'pay_rzp_captured_01',
    paymentMethod: 'upi',
    verifiedAt: DateTime.utc(2026, 6, 10, 10, 31),
    isContactUnlocked: true,
    unlockedAt: DateTime.utc(2026, 6, 10, 10, 31),
    matchStatus: 'contact_unlocked',
    requirementLabel: 'Class 10 · CBSE · Mathematics',
  );

  @override
  Future<TeacherPaymentDashboardData> loadDashboard() async =>
      TeacherPaymentDashboardData.fromRecords(<TeacherPaymentRecord>[_record]);

  @override
  Future<TeacherPaymentHistoryPage> loadPaymentHistory({
    int page = 0,
    int pageSize = 20,
    TeacherPaymentFilterCategory category = TeacherPaymentFilterCategory.all,
    String searchQuery = '',
  }) async =>
      SupabaseTeacherPaymentRepository.paginateAndFilterRecords(
        <TeacherPaymentRecord>[_record],
        page: page,
        pageSize: pageSize,
        category: category,
        searchQuery: searchQuery,
      );

  @override
  Future<TeacherPaymentRecord> loadPaymentDetail(String paymentId) async =>
      _record;
}

class _QaUnlockRepository implements TeacherUnlockRepository {
  const _QaUnlockRepository({this.emptyMatches = false});

  final bool emptyMatches;

  static const _match = TeacherMatchSummary(
    matchId: 'match-1',
    requirementId: 'req-1',
    parentId: 'p-1',
    teacherId: 't-1',
    status: 'teacher_accepted',
    studentGrade: 'Class 10',
    board: 'CBSE',
    subjects: <String>['Mathematics', 'Physics'],
    sessionsPerWeek: 5,
  );

  @override
  Future<TeacherUnlockOverview> loadTeacherUnlockOverview() async =>
      TeacherUnlockOverview(
        verificationStatus: VerificationStatus.approved,
        matches: emptyMatches ? const [] : const <TeacherMatchSummary>[_match],
      );

  @override
  Future<TeacherMatchSummary> loadMatchSummary(String matchId) async => _match;

  @override
  Future<PaymentOrderSummary> createPaymentOrder({
    required String matchId,
    required String clientIdempotencyKey,
  }) =>
      throw UnimplementedError();

  @override
  Future<PaymentVerificationResult> verifyPayment({
    required String orderId,
    String? gatewayOrderId,
    String? gatewayPaymentId,
    String? gatewaySignature,
  }) =>
      throw UnimplementedError();

  @override
  Future<bool> isContactUnlocked(String matchId) async => false;

  @override
  Future<UnlockedParentContact> getUnlockedParentContact(String matchId) =>
      throw UnimplementedError();
}

class _QaCommunicationRepository extends UninitializedCommunicationRepository {
  const _QaCommunicationRepository();

  static final _conv = ConversationSummary(
    id: 'conv-1',
    matchId: 'm-1',
    participantLabel: 'Dr. Meera Kulkarni',
    matchStatus: 'contact_unlocked',
    requirementLabel: 'Class 10 · CBSE · Mathematics',
    createdAt: DateTime.utc(2026, 6, 10, 9),
    lastMessagePreview: 'Looking forward to Monday at 5 PM.',
    lastMessageAt: DateTime.utc(2026, 6, 11, 14, 20),
    currentUserId: 't-1',
  );

  static final _ticket = SupportTicket(
    id: 'tkt-1',
    userId: 't-1',
    subject: 'Schedule adjustment request',
    description: 'Need guidance updating preferred days for Class 10 tuition.',
    status: SupportTicketStatus.open,
    priority: SupportTicketPriority.normal,
    createdAt: DateTime.utc(2026, 6, 10, 11),
    updatedAt: DateTime.utc(2026, 6, 10, 11),
  );

  @override
  Future<List<ConversationSummary>> listConversations({
    required UserRole role,
  }) async =>
      <ConversationSummary>[_conv];

  @override
  Future<List<PlatformNotificationItem>> loadNotifications() async =>
      <PlatformNotificationItem>[
        PlatformNotificationItem(
          id: 'pn-1',
          type: 'match_update',
          title: 'Contact Unlocked',
          body: 'Parent contact details are ready for Class 10 Mathematics.',
          createdAt: DateTime.utc(2026, 6, 11, 12),
        ),
        PlatformNotificationItem(
          id: 'pn-2',
          type: 'system',
          title: 'Verification Approved',
          body: 'Your government ID document has been approved.',
          createdAt: DateTime.utc(2026, 6, 10, 9),
          readAt: DateTime.utc(2026, 6, 10, 10),
        ),
      ];

  @override
  Future<List<SupportTicket>> listSupportTickets() async =>
      <SupportTicket>[_ticket];

  @override
  Future<SupportTicket> loadSupportTicketDetail(String ticketId) async =>
      _ticket;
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

Future<void> _capture(
  WidgetTester tester, {
  required String relativePath,
  required Size size,
  required AppUser? user,
  required String route,
  ParentRepository parentRepo = const _QaParentRepository(),
  TeacherUnlockRepository unlockRepo = const _QaUnlockRepository(),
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

  final container = ProviderContainer(
    overrides: [
      envConfigProvider.overrideWithValue(_qaConfig()),
      currentAppUserProvider.overrideWith(() => _QaUserNotifier(user)),
      parentRepositoryProvider.overrideWithValue(parentRepo),
      teacherRepositoryProvider.overrideWithValue(const _QaTeacherRepository()),
      teacherPaymentRepositoryProvider
          .overrideWithValue(const _QaPaymentRepository()),
      teacherUnlockRepositoryProvider.overrideWithValue(unlockRepo),
      communicationRepositoryProvider
          .overrideWithValue(const _QaCommunicationRepository()),
    ],
  );
  addTearDown(container.dispose);

  final router = container.read(userRouterProvider);
  router.go(route);

  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: RepaintBoundary(
        key: boundaryKey,
        child: const UserApp(),
      ),
    ),
  );
  await tester.pumpAndSettle(const Duration(milliseconds: 250));

  expect(
    tester.takeException(),
    isNull,
    reason: 'No exception on $relativePath',
  );

  await tester.runAsync(() async {
    final boundary = boundaryKey.currentContext!.findRenderObject()!
        as RenderRepaintBoundary;
    final image = await boundary.toImage();
    final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    final bytes = byteData!.buffer.asUint8List();

    final outFile = File('$_qaOutRoot/$relativePath');
    await outFile.parent.create(recursive: true);
    await outFile.writeAsBytes(bytes);
    expect(bytes.length, greaterThan(500));
  });
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(_loadFonts);

  group('Phase 3G Final Pass — Remaining Parent Screens', () {
    testWidgets(
      'parent_profile_mobile',
      (t) => _capture(
        t,
        relativePath: 'parent/parent_profile_mobile.png',
        size: _mobile,
        user: _parentUser,
        route: UserRoutePaths.parentProfile,
      ),
    );
    testWidgets(
      'parent_edit_profile_tablet',
      (t) => _capture(
        t,
        relativePath: 'parent/parent_edit_profile_tablet.png',
        size: _tablet,
        user: _parentUser,
        route: UserRoutePaths.parentProfileEdit,
      ),
    );
    testWidgets(
      'parent_addresses_mobile',
      (t) => _capture(
        t,
        relativePath: 'parent/parent_addresses_mobile.png',
        size: _mobile,
        user: _parentUser,
        route: UserRoutePaths.parentAddresses,
      ),
    );
    testWidgets(
      'parent_address_setup_mobile',
      (t) => _capture(
        t,
        relativePath: 'parent/parent_address_setup_mobile.png',
        size: _mobile,
        user: _parentUser,
        route: UserRoutePaths.parentAddressSetup,
      ),
    );
    testWidgets(
      'parent_notifications_mobile',
      (t) => _capture(
        t,
        relativePath: 'parent/parent_notifications_mobile.png',
        size: _mobile,
        user: _parentUser,
        route: UserRoutePaths.parentNotifications,
      ),
    );
    testWidgets(
      'parent_requirement_wizard_mobile',
      (t) => _capture(
        t,
        relativePath: 'parent/parent_requirement_wizard_mobile.png',
        size: _mobile,
        user: _parentUser,
        route: UserRoutePaths.parentRequirementNew,
      ),
    );
    testWidgets(
      'parent_requirement_wizard_desktop',
      (t) => _capture(
        t,
        relativePath: 'parent/parent_requirement_wizard_desktop.png',
        size: _desktop,
        user: _parentUser,
        route: UserRoutePaths.parentRequirementNew,
      ),
    );
    testWidgets(
      'parent_requirement_detail_tablet',
      (t) => _capture(
        t,
        relativePath: 'parent/parent_requirement_detail_tablet.png',
        size: _tablet,
        user: _parentUser,
        route: UserRoutePaths.parentRequirementDetailPath('req-open-1'),
      ),
    );
    testWidgets(
      'parent_teacher_detail_desktop',
      (t) => _capture(
        t,
        relativePath: 'parent/parent_teacher_detail_desktop.png',
        size: _desktop,
        user: _parentUser,
        route: UserRoutePaths.parentTeacherDetailPath('t-1'),
      ),
    );
    testWidgets(
      'parent_match_detail_mobile',
      (t) => _capture(
        t,
        relativePath: 'parent/parent_match_detail_mobile.png',
        size: _mobile,
        user: _parentUser,
        route: UserRoutePaths.parentMatchDetailPath('m-1'),
      ),
    );
  });

  group('Phase 3G Final Pass — Remaining Teacher Screens', () {
    testWidgets(
      'teacher_onboarding_wizard_mobile',
      (t) => _capture(
        t,
        relativePath: 'teacher/teacher_onboarding_wizard_mobile.png',
        size: _mobile,
        user: _teacherUser,
        route: UserRoutePaths.teacherOnboarding,
      ),
    );
    testWidgets(
      'teacher_onboarding_wizard_desktop',
      (t) => _capture(
        t,
        relativePath: 'teacher/teacher_onboarding_wizard_desktop.png',
        size: _desktop,
        user: _teacherUser,
        route: UserRoutePaths.teacherOnboarding,
      ),
    );
    testWidgets(
      'teacher_profile_mobile',
      (t) => _capture(
        t,
        relativePath: 'teacher/teacher_profile_mobile.png',
        size: _mobile,
        user: _teacherUser,
        route: UserRoutePaths.teacherProfile,
      ),
    );
    testWidgets(
      'teacher_edit_profile_tablet',
      (t) => _capture(
        t,
        relativePath: 'teacher/teacher_edit_profile_tablet.png',
        size: _tablet,
        user: _teacherUser,
        route: UserRoutePaths.teacherProfileEdit,
      ),
    );
    testWidgets(
      'teacher_qualifications_mobile',
      (t) => _capture(
        t,
        relativePath: 'teacher/teacher_qualifications_mobile.png',
        size: _mobile,
        user: _teacherUser,
        route: UserRoutePaths.teacherQualifications,
      ),
    );
    testWidgets(
      'teacher_experience_tablet',
      (t) => _capture(
        t,
        relativePath: 'teacher/teacher_experience_tablet.png',
        size: _tablet,
        user: _teacherUser,
        route: UserRoutePaths.teacherExperience,
      ),
    );
    testWidgets(
      'teacher_subjects_mobile',
      (t) => _capture(
        t,
        relativePath: 'teacher/teacher_subjects_mobile.png',
        size: _mobile,
        user: _teacherUser,
        route: UserRoutePaths.teacherSubjects,
      ),
    );
    testWidgets(
      'teacher_documents_desktop',
      (t) => _capture(
        t,
        relativePath: 'teacher/teacher_documents_desktop.png',
        size: _desktop,
        user: _teacherUser,
        route: UserRoutePaths.teacherDocuments,
      ),
    );
    testWidgets(
      'teacher_opportunity_detail_tablet',
      (t) => _capture(
        t,
        relativePath: 'teacher/teacher_opportunity_detail_tablet.png',
        size: _tablet,
        user: _teacherUser,
        route: UserRoutePaths.teacherOpportunityDetailPath('req-1'),
      ),
    );
    testWidgets(
      'teacher_matches_mobile',
      (t) => _capture(
        t,
        relativePath: 'teacher/teacher_matches_mobile.png',
        size: _mobile,
        user: _teacherUser,
        route: UserRoutePaths.teacherMatches,
      ),
    );
    testWidgets(
      'teacher_match_unlock_mobile',
      (t) => _capture(
        t,
        relativePath: 'teacher/teacher_match_unlock_mobile.png',
        size: _mobile,
        user: _teacherUser,
        route: UserRoutePaths.teacherMatchUnlockPath('match-1'),
      ),
    );
    testWidgets(
      'teacher_payment_detail_tablet',
      (t) => _capture(
        t,
        relativePath: 'teacher/teacher_payment_detail_tablet.png',
        size: _tablet,
        user: _teacherUser,
        route: UserRoutePaths.teacherPaymentDetailPath('tx-captured-1'),
      ),
    );
    testWidgets(
      'teacher_payment_processing_mobile',
      (t) => _capture(
        t,
        relativePath: 'teacher/teacher_payment_processing_mobile.png',
        size: _mobile,
        user: _teacherUser,
        route: UserRoutePaths.teacherMatchProcessingPath('match-1'),
      ),
    );
    testWidgets(
      'teacher_payment_receipt_tablet',
      (t) => _capture(
        t,
        relativePath: 'teacher/teacher_payment_receipt_tablet.png',
        size: _tablet,
        user: _teacherUser,
        route: UserRoutePaths.teacherPaymentReceiptPath('tx-captured-1'),
      ),
    );
  });

  group('Phase 3G Final Pass — Shared, Auth & States', () {
    testWidgets(
      'conversations_list_mobile',
      (t) => _capture(
        t,
        relativePath: 'shared/conversations_list_mobile.png',
        size: _mobile,
        user: _teacherUser,
        route: UserRoutePaths.teacherMessages,
      ),
    );
    testWidgets(
      'notifications_feed_mobile',
      (t) => _capture(
        t,
        relativePath: 'shared/notifications_feed_mobile.png',
        size: _mobile,
        user: _teacherUser,
        route: UserRoutePaths.teacherNotifications,
      ),
    );
    testWidgets(
      'support_ticket_detail_tablet',
      (t) => _capture(
        t,
        relativePath: 'shared/support_ticket_detail_tablet.png',
        size: _tablet,
        user: _teacherUser,
        route: UserRoutePaths.teacherSupportDetailPath('tkt-1'),
      ),
    );
    testWidgets(
      'app_settings_mobile',
      (t) => _capture(
        t,
        relativePath: 'shared/app_settings_mobile.png',
        size: _mobile,
        user: _teacherUser,
        route: UserRoutePaths.teacherSettings,
      ),
    );
    testWidgets(
      'privacy_policy_mobile',
      (t) => _capture(
        t,
        relativePath: 'shared/privacy_policy_mobile.png',
        size: _mobile,
        user: _teacherUser,
        route: UserRoutePaths.teacherPrivacy,
      ),
    );
    testWidgets(
      'terms_of_service_tablet',
      (t) => _capture(
        t,
        relativePath: 'shared/terms_of_service_tablet.png',
        size: _tablet,
        user: _teacherUser,
        route: UserRoutePaths.teacherTerms,
      ),
    );
    testWidgets(
      'splash_mobile',
      (t) => _capture(
        t,
        relativePath: 'shared/splash_mobile.png',
        size: _mobile,
        user: null,
        route: UserRoutePaths.splash,
      ),
    );
    testWidgets(
      'sign_in_mobile',
      (t) => _capture(
        t,
        relativePath: 'shared/sign_in_mobile.png',
        size: _mobile,
        user: null,
        route: '/sign-in',
      ),
    );
    testWidgets(
      'register_tablet',
      (t) => _capture(
        t,
        relativePath: 'shared/register_tablet.png',
        size: _tablet,
        user: null,
        route: UserRoutePaths.registerWithRole(UserRole.teacher),
      ),
    );
    testWidgets(
      'verification_mobile',
      (t) => _capture(
        t,
        relativePath: 'shared/verification_mobile.png',
        size: _mobile,
        user: null,
        route: UserRoutePaths.verifyContactPath(
          email: 'teacher@example.com',
          role: UserRole.teacher,
        ),
      ),
    );
    testWidgets(
      'forgot_password_mobile',
      (t) => _capture(
        t,
        relativePath: 'shared/forgot_password_mobile.png',
        size: _mobile,
        user: null,
        route: UserRoutePaths.forgotPassword,
      ),
    );
    testWidgets(
      'profile_setup_mobile',
      (t) => _capture(
        t,
        relativePath: 'shared/profile_setup_mobile.png',
        size: _mobile,
        user: _noRoleUser,
        route: UserRoutePaths.onboardingProfileSetup,
      ),
    );
    testWidgets(
      'role_selection_mobile',
      (t) => _capture(
        t,
        relativePath: 'shared/role_selection_mobile.png',
        size: _mobile,
        user: _dualRoleUser,
        route: UserRoutePaths.selectRole,
      ),
    );
    testWidgets(
      'onboarding_required_mobile',
      (t) => _capture(
        t,
        relativePath: 'shared/onboarding_required_mobile.png',
        size: _mobile,
        user: _noRoleUser,
        route: UserRoutePaths.onboarding,
      ),
    );
    testWidgets(
      'account_blocked_mobile',
      (t) => _capture(
        t,
        relativePath: 'shared/account_blocked_mobile.png',
        size: _mobile,
        user: _suspendedUser,
        route: '/account-blocked',
      ),
    );
    testWidgets(
      'state_requirements_empty_mobile',
      (t) => _capture(
        t,
        relativePath: 'states/parent_requirements_empty_mobile.png',
        size: _mobile,
        user: _parentUser,
        route: UserRoutePaths.parentRequirements,
        parentRepo: const _QaParentRepository(emptyRequirements: true),
      ),
    );
    testWidgets(
      'state_teacher_matches_empty_mobile',
      (t) => _capture(
        t,
        relativePath: 'states/teacher_matches_empty_mobile.png',
        size: _mobile,
        user: _teacherUser,
        route: UserRoutePaths.teacherMatches,
        unlockRepo: const _QaUnlockRepository(emptyMatches: true),
      ),
    );
    testWidgets(
      'state_find_teachers_error_mobile',
      (t) => _capture(
        t,
        relativePath: 'states/parent_find_teachers_error_mobile.png',
        size: _mobile,
        user: _parentUser,
        route: UserRoutePaths.parentFindTeachers,
        parentRepo: const _QaParentRepository(throwOnSearch: true),
      ),
    );
  });
}
