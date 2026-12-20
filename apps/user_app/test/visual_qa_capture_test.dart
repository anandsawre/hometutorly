import 'dart:async';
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
  const _QaParentRepository();

  @override
  Future<ParentDashboardSummary> loadDashboardSummary() async {
    return ParentDashboardSummary(
      requirementsCount: 3,
      openRequirementsCount: 2,
      matchesCount: 2,
      unreadNotificationsCount: 2,
      approvedTeachersCount: 2,
      addressCount: 1,
      recentRequirements: _requirements,
      recentNotifications: _notifications,
    );
  }

  @override
  Future<ParentProfileBundle> loadProfileBundle() async {
    return const ParentProfileBundle(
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
  }

  @override
  Future<List<ParentAddress>> loadAddresses() async => _addresses;

  @override
  Future<List<TuitionRequirement>> loadRequirements() async => _requirements;

  @override
  Future<List<ApprovedTeacherListing>> listApprovedTeachers(
    TeacherSearchFilter filter,
  ) async =>
      _teachers;

  @override
  Future<List<ParentMatchSummary>> loadParentMatches() async => _parentMatches;

  @override
  Future<List<UserNotificationItem>> loadNotifications() async =>
      _notifications;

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
    TuitionRequirement(
      id: 'req-open-2',
      parentId: 'p-1',
      addressId: 'addr-1',
      studentGrade: 'Class 8',
      board: 'ICSE',
      status: RequirementStatus.open,
      budgetMin: 3000,
      budgetMax: 4500,
      sessionsPerWeek: 4,
      subjects: <String>['English', 'Chemistry'],
      preferences: TuitionPreferences(mode: 'online'),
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

  static const _teachers = <ApprovedTeacherListing>[
    ApprovedTeacherListing(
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
    ),
    ApprovedTeacherListing(
      teacherId: 't-2',
      fullName: 'Rohan Joshi',
      headline: 'Science & Chemistry Home Tutor',
      bio:
          'Structured visual explanations and weekly practice tests for middle and high school learners.',
      baseCity: 'Jaipur',
      hourlyRateMin: 400,
      hourlyRateMax: 650,
      subjects: <TeacherSubjectSummary>[
        TeacherSubjectSummary(
          subjectName: 'Chemistry',
          gradeLevel: 'Class 9',
          board: 'ICSE',
        ),
      ],
    ),
  ];

  static final _parentMatches = <ParentMatchSummary>[
    ParentMatchSummary(
      matchId: 'm-1',
      requirementId: 'req-open-1',
      teacherId: 't-1',
      status: 'contact_unlocked',
      requirementGrade: 'Class 10',
      requirementSubjects: const <String>['Mathematics', 'Physics'],
      teacherSummary: _teachers.first,
      matchScore: 94,
    ),
    ParentMatchSummary(
      matchId: 'm-2',
      requirementId: 'req-open-2',
      teacherId: 't-2',
      status: 'proposed',
      requirementGrade: 'Class 8',
      requirementSubjects: const <String>['Chemistry'],
      teacherSummary: _teachers.last,
      matchScore: 86,
    ),
  ];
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
      TeacherAvailabilityRecord(
        id: 'a-2',
        teacherId: 't-1',
        dayOfWeek: 3,
        startTime: '17:00',
        endTime: '19:00',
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
    ],
    publishedReviewsCount: 6,
    averageRating: 4.9,
  );

  static const _opportunities = <TuitionOpportunity>[
    TuitionOpportunity(
      id: 'req-1',
      studentGrade: 'Class 10',
      board: 'CBSE',
      budgetMin: 4000,
      budgetMax: 6000,
      sessionsPerWeek: 5,
      notes:
          'Focused trigonometry, calculus foundations, and board mock tests.',
      subjects: <String>['Mathematics', 'Physics'],
      preferredDays: <int>[1, 3, 5],
      preferredTimeSlot: '5:00 PM – 6:30 PM',
      mode: 'home',
      preferredLanguage: 'English',
    ),
    TuitionOpportunity(
      id: 'req-2',
      studentGrade: 'Class 8',
      board: 'ICSE',
      budgetMin: 3000,
      budgetMax: 4200,
      sessionsPerWeek: 4,
      notes: 'Evening online tutoring with weekly progress updates.',
      subjects: <String>['Mathematics'],
      mode: 'online',
    ),
  ];

  @override
  Future<TeacherFullProfile> loadFullProfile() async => _fullProfile;

  @override
  Future<TeacherDashboardStats> loadDashboardStats() async {
    return TeacherDashboardStats(
      fullProfile: _fullProfile,
      openOpportunitiesCount: 2,
      assignedMatchesCount: 2,
      unlockedMatchesCount: 1,
      unreadNotificationsCount: 2,
      recentOpportunities: _opportunities,
      recentMatches: const <TeacherMatchSummary>[
        TeacherMatchSummary(
          matchId: 'm-1',
          requirementId: 'req-1',
          parentId: 'p-1',
          teacherId: 't-1',
          status: 'contact_unlocked',
          studentGrade: 'Class 10',
          board: 'CBSE',
          subjects: <String>['Mathematics'],
          sessionsPerWeek: 5,
          isUnlocked: true,
        ),
      ],
    );
  }

  @override
  Future<List<TuitionOpportunity>> listOpenOpportunities(
    TeacherOpportunityFilter filter,
  ) async =>
      _opportunities;
}

class _QaPaymentRepository implements TeacherPaymentRepository {
  const _QaPaymentRepository();

  static final _records = <TeacherPaymentRecord>[
    TeacherPaymentRecord(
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
    ),
    TeacherPaymentRecord(
      recordId: 'order-pending-2',
      orderId: 'order-pending-2',
      matchId: 'match-2',
      teacherUserId: 't-1',
      purpose: 'contact_unlock',
      amountMinor: 19900,
      currency: 'INR',
      gateway: 'razorpay',
      status: PaymentOrderStatus.pending,
      orderStatus: PaymentOrderStatus.pending,
      createdAt: DateTime.utc(2026, 6, 11, 9),
      expiresAt: DateTime.utc(2026, 6, 11, 9, 30),
      gatewayOrderId: 'order_rzp_pending_02',
      matchStatus: 'teacher_accepted',
      requirementLabel: 'Class 8 · ICSE · Science',
    ),
    TeacherPaymentRecord(
      recordId: 'order-failed-3',
      orderId: 'order-failed-3',
      matchId: 'match-3',
      teacherUserId: 't-1',
      purpose: 'contact_unlock',
      amountMinor: 19900,
      currency: 'INR',
      gateway: 'razorpay',
      status: PaymentOrderStatus.failed,
      orderStatus: PaymentOrderStatus.failed,
      createdAt: DateTime.utc(2026, 6, 9, 14),
      gatewayOrderId: 'order_rzp_failed_03',
      matchStatus: 'teacher_accepted',
      requirementLabel: 'Class 12 · CBSE · Physics',
    ),
  ];

  @override
  Future<TeacherPaymentDashboardData> loadDashboard() async =>
      TeacherPaymentDashboardData.fromRecords(_records);

  @override
  Future<TeacherPaymentHistoryPage> loadPaymentHistory({
    int page = 0,
    int pageSize = 20,
    TeacherPaymentFilterCategory category = TeacherPaymentFilterCategory.all,
    String searchQuery = '',
  }) async =>
      SupabaseTeacherPaymentRepository.paginateAndFilterRecords(
        _records,
        page: page,
        pageSize: pageSize,
        category: category,
        searchQuery: searchQuery,
      );

  @override
  Future<TeacherPaymentRecord> loadPaymentDetail(String paymentId) async =>
      _records.first;
}

class _QaUnlockRepository implements TeacherUnlockRepository {
  const _QaUnlockRepository();

  @override
  Future<TeacherUnlockOverview> loadTeacherUnlockOverview() async =>
      const TeacherUnlockOverview(
        verificationStatus: VerificationStatus.approved,
        matches: <TeacherMatchSummary>[],
      );

  @override
  Future<TeacherMatchSummary> loadMatchSummary(String matchId) =>
      throw UnimplementedError();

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
  Future<bool> isContactUnlocked(String matchId) async => true;

  @override
  Future<UnlockedParentContact> getUnlockedParentContact(String matchId) =>
      throw UnimplementedError();
}

class _QaCommunicationRepository extends UninitializedCommunicationRepository {
  const _QaCommunicationRepository();

  static final _conversation = ConversationSummary(
    id: 'conv-1',
    matchId: 'm-1',
    participantLabel: 'Dr. Meera Kulkarni',
    matchStatus: 'contact_unlocked',
    requirementLabel: 'Class 10 · CBSE · Mathematics',
    createdAt: DateTime.utc(2026, 6, 10, 9),
    lastMessagePreview:
        'Looking forward to our first session on Monday at 5 PM.',
    lastMessageAt: DateTime.utc(2026, 6, 11, 14, 20),
    currentUserId: 't-1',
  );

  static final _messages = <ChatMessage>[
    ChatMessage(
      id: 'msg-1',
      conversationId: 'conv-1',
      senderId: 't-1',
      body: 'Hello Asha, thank you for connecting on Home Tutorly.',
      createdAt: DateTime.utc(2026, 6, 11, 14, 10),
    ),
    ChatMessage(
      id: 'msg-2',
      conversationId: 'conv-1',
      senderId: 'p-1',
      body:
          'Hi Dr. Meera! Are Monday and Wednesday evenings free for Class 10 Maths?',
      createdAt: DateTime.utc(2026, 6, 11, 14, 15),
    ),
    ChatMessage(
      id: 'msg-3',
      conversationId: 'conv-1',
      senderId: 't-1',
      body:
          'Yes, 5:00 PM – 6:30 PM works great. Looking forward to our first session.',
      createdAt: DateTime.utc(2026, 6, 11, 14, 20),
    ),
  ];

  @override
  Future<List<ConversationSummary>> listConversations({
    required UserRole role,
  }) async =>
      <ConversationSummary>[_conversation];

  @override
  Future<ConversationDetail> loadConversationDetail({
    required String conversationId,
    required UserRole role,
  }) async =>
      ConversationDetail(
        summary: _conversation,
        currentUserId: role == UserRole.parent ? 'p-1' : 't-1',
        messages: _messages,
      );

  @override
  Stream<List<ChatMessage>> watchMessages(String conversationId) =>
      const Stream<List<ChatMessage>>.empty();

  @override
  Future<void> markConversationRead(String conversationId) async {}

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
          title: 'Welcome to Home Tutorly',
          body: 'Your account verification is complete.',
          createdAt: DateTime.utc(2026, 6, 10, 9),
          readAt: DateTime.utc(2026, 6, 10, 10),
        ),
      ];

  @override
  Future<List<SupportTicket>> listSupportTickets() async => <SupportTicket>[
        SupportTicket(
          id: 'tkt-1',
          userId: 'p-1',
          subject: 'Schedule adjustment request',
          description: 'Need guidance updating preferred days for Class 10.',
          status: SupportTicketStatus.open,
          priority: SupportTicketPriority.normal,
          createdAt: DateTime.utc(2026, 6, 10, 11),
          updatedAt: DateTime.utc(2026, 6, 10, 11),
        ),
        SupportTicket(
          id: 'tkt-2',
          userId: 'p-1',
          subject: 'Receipt copy inquiry',
          description: 'Received verified PDF receipt promptly. Thank you!',
          status: SupportTicketStatus.resolved,
          priority: SupportTicketPriority.low,
          createdAt: DateTime.utc(2026, 6, 8, 15),
          updatedAt: DateTime.utc(2026, 6, 9, 9),
        ),
      ];

  @override
  Future<ReviewsOverview> loadReviewsOverview({required UserRole role}) async =>
      ReviewsOverview(
        publishedReviews: <ReviewRecord>[
          ReviewRecord(
            id: 'rev-1',
            matchId: 'm-1',
            reviewerId: 'p-1',
            revieweeId: 't-1',
            rating: 5,
            comment:
                'Clear explanations and very punctual for board prep sessions.',
            isPublished: true,
            createdAt: DateTime.utc(2026, 6, 5),
            matchContextLabel: 'Class 10 · CBSE · Mathematics',
            isSubmittedByCurrentUser: true,
          ),
          ReviewRecord(
            id: 'rev-2',
            matchId: 'm-2',
            reviewerId: 'p-2',
            revieweeId: 't-1',
            rating: 5,
            comment: 'Structured mock tests significantly improved confidence.',
            isPublished: true,
            createdAt: DateTime.utc(2026, 5, 29),
            matchContextLabel: 'Class 12 · CBSE · Physics',
          ),
        ],
        mySubmittedReviews: const <ReviewRecord>[],
        eligibleMatches: const <EligibleReviewMatch>[],
      );
}

Future<void> _loadPlusJakartaSans() async {
  const fontDir = '../../packages/hometutorly_design_system/assets/fonts';
  final files = <String>[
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
  final materialIconsFile = File(materialIconsPath);
  if (await materialIconsFile.exists()) {
    final iconBytes = await materialIconsFile.readAsBytes();
    final iconLoader = FontLoader('MaterialIcons')
      ..addFont(
        Future<ByteData>.value(
          ByteData.sublistView(Uint8List.fromList(iconBytes)),
        ),
      );
    await iconLoader.load();
  }
}

Future<void> _captureScreen(
  WidgetTester tester, {
  required String relativePath,
  required Size size,
  required AppUser? user,
  required String route,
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
      parentRepositoryProvider.overrideWithValue(const _QaParentRepository()),
      teacherRepositoryProvider.overrideWithValue(const _QaTeacherRepository()),
      teacherPaymentRepositoryProvider
          .overrideWithValue(const _QaPaymentRepository()),
      teacherUnlockRepositoryProvider
          .overrideWithValue(const _QaUnlockRepository()),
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
    expect(bytes.length, greaterThan(1000));
  });
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await _loadPlusJakartaSans();
  });

  group('Phase 3G Visual QA Screenshot Capture', () {
    testWidgets('parent/parent_home_mobile', (tester) async {
      await _captureScreen(
        tester,
        relativePath: 'parent/parent_home_mobile.png',
        size: _mobile,
        user: _parentUser,
        route: UserRoutePaths.parentHome,
      );
    });

    testWidgets('parent/parent_home_desktop', (tester) async {
      await _captureScreen(
        tester,
        relativePath: 'parent/parent_home_desktop.png',
        size: _desktop,
        user: _parentUser,
        route: UserRoutePaths.parentHome,
      );
    });

    testWidgets('parent/parent_find_teachers_mobile', (tester) async {
      await _captureScreen(
        tester,
        relativePath: 'parent/parent_find_teachers_mobile.png',
        size: _mobile,
        user: _parentUser,
        route: UserRoutePaths.parentFindTeachers,
      );
    });

    testWidgets('parent/parent_find_teachers_desktop', (tester) async {
      await _captureScreen(
        tester,
        relativePath: 'parent/parent_find_teachers_desktop.png',
        size: _desktop,
        user: _parentUser,
        route: UserRoutePaths.parentFindTeachers,
      );
    });

    testWidgets('parent/parent_requirements_tablet', (tester) async {
      await _captureScreen(
        tester,
        relativePath: 'parent/parent_requirements_tablet.png',
        size: _tablet,
        user: _parentUser,
        route: UserRoutePaths.parentRequirements,
      );
    });

    testWidgets('parent/parent_matches_mobile', (tester) async {
      await _captureScreen(
        tester,
        relativePath: 'parent/parent_matches_mobile.png',
        size: _mobile,
        user: _parentUser,
        route: UserRoutePaths.parentMatches,
      );
    });

    testWidgets('teacher/teacher_home_mobile', (tester) async {
      await _captureScreen(
        tester,
        relativePath: 'teacher/teacher_home_mobile.png',
        size: _mobile,
        user: _teacherUser,
        route: UserRoutePaths.teacherHome,
      );
    });

    testWidgets('teacher/teacher_home_desktop', (tester) async {
      await _captureScreen(
        tester,
        relativePath: 'teacher/teacher_home_desktop.png',
        size: _desktop,
        user: _teacherUser,
        route: UserRoutePaths.teacherHome,
      );
    });

    testWidgets('teacher/teacher_opportunities_desktop', (tester) async {
      await _captureScreen(
        tester,
        relativePath: 'teacher/teacher_opportunities_desktop.png',
        size: _desktop,
        user: _teacherUser,
        route: UserRoutePaths.teacherOpportunities,
      );
    });

    testWidgets('teacher/teacher_availability_tablet', (tester) async {
      await _captureScreen(
        tester,
        relativePath: 'teacher/teacher_availability_tablet.png',
        size: _tablet,
        user: _teacherUser,
        route: UserRoutePaths.teacherAvailability,
      );
    });

    testWidgets('teacher/teacher_payments_dashboard_mobile', (tester) async {
      await _captureScreen(
        tester,
        relativePath: 'teacher/teacher_payments_dashboard_mobile.png',
        size: _mobile,
        user: _teacherUser,
        route: UserRoutePaths.teacherPayments,
      );
    });

    testWidgets('teacher/teacher_payment_history_tablet', (tester) async {
      await _captureScreen(
        tester,
        relativePath: 'teacher/teacher_payment_history_tablet.png',
        size: _tablet,
        user: _teacherUser,
        route: UserRoutePaths.teacherPaymentHistory,
      );
    });

    testWidgets('shared/welcome_mobile', (tester) async {
      await _captureScreen(
        tester,
        relativePath: 'shared/welcome_mobile.png',
        size: _mobile,
        user: null,
        route: UserRoutePaths.welcome,
      );
    });

    testWidgets('shared/chat_mobile', (tester) async {
      await _captureScreen(
        tester,
        relativePath: 'shared/chat_mobile.png',
        size: _mobile,
        user: _teacherUser,
        route: UserRoutePaths.teacherMessageDetailPath('conv-1'),
      );
    });

    testWidgets('shared/reviews_tablet', (tester) async {
      await _captureScreen(
        tester,
        relativePath: 'shared/reviews_tablet.png',
        size: _tablet,
        user: _teacherUser,
        route: UserRoutePaths.teacherReviews,
      );
    });

    testWidgets('shared/support_tickets_desktop', (tester) async {
      await _captureScreen(
        tester,
        relativePath: 'shared/support_tickets_desktop.png',
        size: _desktop,
        user: _teacherUser,
        route: UserRoutePaths.teacherSupport,
      );
    });
  });
}
