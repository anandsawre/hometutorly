import 'dart:typed_data';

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
import 'package:user_app/features/teacher/data/teacher_file_picker.dart';
import 'package:user_app/features/teacher/data/teacher_repository.dart';
import 'package:user_app/features/teacher/data/teacher_unlock_repository.dart';
import 'package:user_app/features/teacher/domain/teacher_models.dart';
import 'package:user_app/features/teacher/domain/teacher_unlock_models.dart';

class _TeacherTestUserNotifier extends CurrentAppUserNotifier {
  _TeacherTestUserNotifier(this._initial);

  final AppUser? _initial;
  int refreshCount = 0;

  @override
  AppUser? build() => _initial;

  @override
  Future<AppUser?> refresh() async {
    refreshCount += 1;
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

class _FakeTeacherFilePicker implements TeacherFilePicker {
  PickedUploadFile? nextFile;
  AppException? nextError;

  @override
  Future<PickedUploadFile?> pickDocument() async {
    if (nextError != null) throw nextError!;
    return nextFile;
  }
}

class _FakeTeacherRepository implements TeacherRepository {
  TeacherProfileDetails profile = const TeacherProfileDetails(
    userId: 't-1',
    fullName: 'Dr. Meera Kulkarni',
    email: 'teacher@example.com',
    phone: '+919876543210',
    headline: 'CBSE & ICSE Mathematics Specialist',
    bio: '10 years of board exam preparation.',
    verificationStatus: VerificationStatus.rejected,
    rejectionReason: 'Clearer scan of degree certificate needed.',
    baseCity: 'Jaipur',
    serviceRadiusKm: 12,
    hourlyRateMin: 500,
    hourlyRateMax: 800,
    hasTeacherRow: true,
  );

  List<TeacherQualificationRecord> qualifications =
      <TeacherQualificationRecord>[
    const TeacherQualificationRecord(
      id: 'qual-1',
      teacherId: 't-1',
      degree: 'M.Sc. Mathematics',
      institution: 'University of Rajasthan',
      graduationYear: 2016,
    ),
  ];

  List<TeacherExperienceRecord> experience = <TeacherExperienceRecord>[
    TeacherExperienceRecord(
      id: 'exp-1',
      teacherId: 't-1',
      organization: 'St. Xavier School',
      roleTitle: 'Senior Mathematics Teacher',
      startDate: DateTime.utc(2017, 6),
    ),
  ];

  List<TeacherSubjectRecord> subjects = <TeacherSubjectRecord>[
    const TeacherSubjectRecord(
      id: 'sub-1',
      teacherId: 't-1',
      subjectName: 'Mathematics',
      gradeLevel: 'Class 9–10',
      board: 'CBSE',
    ),
  ];

  List<TeacherAvailabilityRecord> availability = <TeacherAvailabilityRecord>[
    const TeacherAvailabilityRecord(
      id: 'av-1',
      teacherId: 't-1',
      dayOfWeek: 1,
      startTime: '16:00',
      endTime: '18:00',
    ),
  ];

  List<TeacherDocumentRecord> documents = <TeacherDocumentRecord>[
    const TeacherDocumentRecord(
      id: 'doc-approved',
      teacherId: 't-1',
      documentType: 'government_id',
      storageBucket: TeacherDocumentBucket.teacherDocuments,
      storagePath: 't-1/gov_id.pdf',
      status: VerificationStatus.approved,
    ),
    const TeacherDocumentRecord(
      id: 'doc-pending',
      teacherId: 't-1',
      documentType: 'degree_certificate',
      storageBucket: TeacherDocumentBucket.qualificationCertificates,
      storagePath: 't-1/degree.pdf',
      status: VerificationStatus.pending,
    ),
  ];

  List<TuitionOpportunity> opportunities = const <TuitionOpportunity>[
    TuitionOpportunity(
      id: 'req-1',
      studentGrade: 'Class 10',
      board: 'CBSE',
      budgetMin: 4000,
      budgetMax: 6000,
      sessionsPerWeek: 5,
      notes: 'Focused trigonometry and board test prep.',
      subjects: <String>['Mathematics', 'Science'],
      preferredDays: <int>[1, 3, 5],
      preferredTimeSlot: '5:00 PM – 6:30 PM',
      mode: 'home',
      preferredLanguage: 'English',
    ),
    TuitionOpportunity(
      id: 'req-2',
      studentGrade: 'Class 7',
      board: 'ICSE',
      budgetMin: 2500,
      budgetMax: 3500,
      sessionsPerWeek: 3,
      subjects: <String>['English'],
      mode: 'online',
    ),
  ];

  List<TeacherMatchSummary> matches = const <TeacherMatchSummary>[
    TeacherMatchSummary(
      matchId: 'm-1',
      requirementId: 'req-1',
      parentId: 'p-1',
      teacherId: 't-1',
      status: 'proposed',
      studentGrade: 'Class 10',
      board: 'CBSE',
      subjects: <String>['Mathematics'],
      sessionsPerWeek: 5,
    ),
    TeacherMatchSummary(
      matchId: 'm-2',
      requirementId: 'req-2',
      parentId: 'p-2',
      teacherId: 't-1',
      status: 'contact_unlocked',
      studentGrade: 'Class 7',
      board: 'ICSE',
      subjects: <String>['English'],
      sessionsPerWeek: 3,
      isUnlocked: true,
    ),
  ];

  List<TeacherMatchHistoryEntry> matchHistory = <TeacherMatchHistoryEntry>[
    TeacherMatchHistoryEntry(
      id: 'hist-1',
      toStatus: 'proposed',
      reason: 'Assigned by matching coordinator',
      createdAt: DateTime.utc(2026, 2),
    ),
  ];

  TeacherProfileUpdateInput? lastSavedProfile;
  bool? lastAcceptingToggle;
  TeacherDocumentRecord? lastUploadedDoc;
  String? lastSignedUrlRequestedPath;
  String? deletedDocumentId;
  TeacherOpportunityFilter? lastOpportunityFilter;
  bool throwDuplicateSubject = false;

  @override
  Future<TeacherDashboardStats> loadDashboardStats() async {
    final full = await loadFullProfile();
    return TeacherDashboardStats(
      fullProfile: full,
      openOpportunitiesCount: opportunities.length,
      assignedMatchesCount: matches.length,
      unlockedMatchesCount: matches.where((m) => m.isUnlocked).length,
      unreadNotificationsCount: 2,
      recentOpportunities: opportunities.take(3).toList(),
      recentMatches: matches.take(3).toList(),
    );
  }

  @override
  Future<TeacherFullProfile> loadFullProfile() async {
    return TeacherFullProfile(
      profile: profile,
      qualifications: qualifications,
      experience: experience,
      subjects: subjects,
      availability: availability,
      documents: documents,
      publishedReviewsCount: 3,
      averageRating: 4.8,
    );
  }

  @override
  Future<TeacherProfileDetails> upsertTeacherProfile(
    TeacherProfileUpdateInput input,
  ) async {
    lastSavedProfile = input;
    profile = TeacherProfileDetails(
      userId: profile.userId,
      fullName: input.fullName,
      email: profile.email,
      phone: input.phone,
      headline: input.headline,
      bio: input.bio,
      verificationStatus: profile.verificationStatus,
      rejectionReason: profile.rejectionReason,
      baseCity: input.baseCity,
      baseLatitude: input.baseLatitude,
      baseLongitude: input.baseLongitude,
      serviceRadiusKm: input.serviceRadiusKm,
      hourlyRateMin: input.hourlyRateMin,
      hourlyRateMax: input.hourlyRateMax,
      isAcceptingStudents: input.isAcceptingStudents,
      hasTeacherRow: true,
    );
    return profile;
  }

  @override
  Future<void> setAcceptingStudents(bool isAcceptingStudents) async {
    lastAcceptingToggle = isAcceptingStudents;
    profile = TeacherProfileDetails(
      userId: profile.userId,
      fullName: profile.fullName,
      email: profile.email,
      phone: profile.phone,
      headline: profile.headline,
      bio: profile.bio,
      verificationStatus: profile.verificationStatus,
      rejectionReason: profile.rejectionReason,
      baseCity: profile.baseCity,
      serviceRadiusKm: profile.serviceRadiusKm,
      hourlyRateMin: profile.hourlyRateMin,
      hourlyRateMax: profile.hourlyRateMax,
      isAcceptingStudents: isAcceptingStudents,
      hasTeacherRow: true,
    );
  }

  @override
  Future<TeacherQualificationRecord> addQualification(
    TeacherQualificationInput input,
  ) async {
    final created = TeacherQualificationRecord(
      id: 'qual-${qualifications.length + 1}',
      teacherId: 't-1',
      degree: input.degree,
      institution: input.institution,
      graduationYear: input.graduationYear,
      certificatePath: input.certificatePath,
    );
    qualifications = <TeacherQualificationRecord>[...qualifications, created];
    return created;
  }

  @override
  Future<TeacherQualificationRecord> updateQualification(
    String id,
    TeacherQualificationInput input,
  ) async =>
      addQualification(input);

  @override
  Future<void> deleteQualification(String id) async {
    qualifications = qualifications.where((q) => q.id != id).toList();
  }

  @override
  Future<TeacherExperienceRecord> addExperience(
    TeacherExperienceInput input,
  ) async {
    final created = TeacherExperienceRecord(
      id: 'exp-${experience.length + 1}',
      teacherId: 't-1',
      organization: input.organization,
      roleTitle: input.roleTitle,
      startDate: input.startDate,
      endDate: input.endDate,
      description: input.description,
    );
    experience = <TeacherExperienceRecord>[...experience, created];
    return created;
  }

  @override
  Future<TeacherExperienceRecord> updateExperience(
    String id,
    TeacherExperienceInput input,
  ) async =>
      addExperience(input);

  @override
  Future<void> deleteExperience(String id) async {
    experience = experience.where((e) => e.id != id).toList();
  }

  @override
  Future<TeacherSubjectRecord> addSubject(TeacherSubjectInput input) async {
    if (throwDuplicateSubject) {
      throw const TeacherApiException(
        'This subject, class level, and board combination already exists.',
        code: '23505',
      );
    }
    final created = TeacherSubjectRecord(
      id: 'sub-${subjects.length + 1}',
      teacherId: 't-1',
      subjectName: input.subjectName,
      gradeLevel: input.gradeLevel,
      board: input.board,
    );
    subjects = <TeacherSubjectRecord>[...subjects, created];
    return created;
  }

  @override
  Future<void> deleteSubject(String id) async {
    subjects = subjects.where((s) => s.id != id).toList();
  }

  @override
  Future<TeacherAvailabilityRecord> addAvailabilitySlot(
    TeacherAvailabilityInput input,
  ) async {
    final created = TeacherAvailabilityRecord(
      id: 'av-${availability.length + 1}',
      teacherId: 't-1',
      dayOfWeek: input.dayOfWeek,
      startTime: input.startTime,
      endTime: input.endTime,
    );
    availability = <TeacherAvailabilityRecord>[...availability, created];
    return created;
  }

  @override
  Future<void> deleteAvailabilitySlot(String id) async {
    availability = availability.where((a) => a.id != id).toList();
  }

  @override
  Future<TeacherDocumentRecord> uploadVerificationDocument({
    required String documentType,
    required TeacherDocumentBucket bucket,
    required PickedUploadFile file,
  }) async {
    final path = SupabaseTeacherRepository.buildSafeStoragePath(
      userId: 't-1',
      file: file,
      timestampMs: 1700000000000,
    );
    final created = TeacherDocumentRecord(
      id: 'doc-${documents.length + 1}',
      teacherId: 't-1',
      documentType: documentType,
      storageBucket: bucket,
      storagePath: path,
      status: VerificationStatus.pending,
    );
    lastUploadedDoc = created;
    documents = <TeacherDocumentRecord>[created, ...documents];
    return created;
  }

  @override
  Future<String> createSignedDocumentUrl({
    required TeacherDocumentBucket bucket,
    required String storagePath,
  }) async {
    lastSignedUrlRequestedPath = storagePath;
    return 'https://signed.example.test/${bucket.bucketId}/$storagePath?token=abc';
  }

  @override
  Future<void> deleteVerificationDocument(TeacherDocumentRecord doc) async {
    if (!doc.canOwnerDelete) {
      throw const TeacherApiException(
        'Approved documents are locked.',
        code: '42501',
      );
    }
    deletedDocumentId = doc.id;
    documents = documents.where((d) => d.id != doc.id).toList();
  }

  @override
  Future<List<TuitionOpportunity>> listOpenOpportunities(
    TeacherOpportunityFilter filter,
  ) async {
    lastOpportunityFilter = filter;
    final subj = filter.subjectQuery?.trim().toLowerCase() ?? '';
    final grade = filter.gradeQuery?.trim().toLowerCase() ?? '';
    final mode = filter.mode?.trim().toLowerCase() ?? '';

    return opportunities.where((item) {
      final okSubj = subj.isEmpty ||
          item.subjects.any((s) => s.toLowerCase().contains(subj));
      final okGrade =
          grade.isEmpty || item.studentGrade.toLowerCase().contains(grade);
      final okMode = mode.isEmpty || (item.mode?.toLowerCase() == mode);
      final budget = item.budgetMax ?? item.budgetMin;
      final okBudget = filter.minBudget == null ||
          (budget != null && budget >= filter.minBudget!);
      return okSubj && okGrade && okMode && okBudget;
    }).toList();
  }

  @override
  Future<TuitionOpportunity> loadOpportunityDetail(String requirementId) async {
    return opportunities.firstWhere((item) => item.id == requirementId);
  }

  @override
  Future<List<TeacherMatchHistoryEntry>> loadMatchHistory(
    String matchId,
  ) async =>
      matchHistory;
}

class _FakeTeacherUnlockRepo implements TeacherUnlockRepository {
  _FakeTeacherUnlockRepo(this._sourceRepo);

  final _FakeTeacherRepository _sourceRepo;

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
  Future<TeacherMatchSummary> loadMatchSummary(String matchId) async =>
      _sourceRepo.matches.firstWhere((m) => m.matchId == matchId);

  @override
  Future<TeacherUnlockOverview> loadTeacherUnlockOverview() async {
    return TeacherUnlockOverview(
      verificationStatus: _sourceRepo.profile.verificationStatus,
      matches: _sourceRepo.matches,
    );
  }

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

const AppUser _activeTeacher = AppUser(
  id: 't-1',
  email: 'teacher@example.com',
  fullName: 'Dr. Meera Kulkarni',
  roles: <UserRole>[UserRole.teacher],
  activeUserRole: UserRole.teacher,
);

Widget _buildTeacherApp({
  required _FakeTeacherRepository repo,
  _FakeTeacherFilePicker? filePicker,
}) {
  return ProviderScope(
    overrides: [
      envConfigProvider.overrideWithValue(_testConfig()),
      currentAppUserProvider.overrideWith(
        () => _TeacherTestUserNotifier(_activeTeacher),
      ),
      teacherRepositoryProvider.overrideWithValue(repo),
      teacherUnlockRepositoryProvider.overrideWithValue(
        _FakeTeacherUnlockRepo(repo),
      ),
      if (filePicker != null)
        teacherFilePickerProvider.overrideWithValue(filePicker),
    ],
    child: const UserApp(),
  );
}

void main() {
  group('Milestone 3C Storage & Document Security Unit Tests', () {
    test('buildSafeStoragePath enforces 5 MB limit, MIME allowlist & blocks ..',
        () {
      expect(
        () => SupabaseTeacherRepository.buildSafeStoragePath(
          userId: 't-1',
          file: PickedUploadFile(
            fileName: 'empty.pdf',
            bytes: Uint8List(0),
            mimeType: 'application/pdf',
          ),
          timestampMs: 1,
        ),
        throwsA(isA<TeacherApiException>()),
      );

      expect(
        () => SupabaseTeacherRepository.buildSafeStoragePath(
          userId: 't-1',
          file: PickedUploadFile(
            fileName: 'oversize.pdf',
            bytes: Uint8List(TeacherDocumentBucket.maxFileSizeBytes + 1),
            mimeType: 'application/pdf',
          ),
          timestampMs: 1,
        ),
        throwsA(isA<TeacherApiException>()),
      );

      expect(
        () => SupabaseTeacherRepository.buildSafeStoragePath(
          userId: 't-1',
          file: PickedUploadFile(
            fileName: 'script.exe',
            bytes: Uint8List.fromList(<int>[1, 2, 3]),
            mimeType: 'application/octet-stream',
          ),
          timestampMs: 1,
        ),
        throwsA(isA<TeacherApiException>()),
      );

      expect(
        () => SupabaseTeacherRepository.buildSafeStoragePath(
          userId: 't-1',
          file: PickedUploadFile(
            fileName: '../escape.pdf',
            bytes: Uint8List.fromList(<int>[1, 2, 3]),
            mimeType: 'application/pdf',
          ),
          timestampMs: 1,
        ),
        throwsA(isA<TeacherApiException>()),
      );

      final validPath = SupabaseTeacherRepository.buildSafeStoragePath(
        userId: 't-1',
        file: PickedUploadFile(
          fileName: 'MSc Degree (Final).pdf',
          bytes: Uint8List.fromList(<int>[37, 80, 68, 70]),
          mimeType: 'application/pdf',
        ),
        timestampMs: 1700,
      );
      expect(validPath, 't-1/1700_MSc_Degree__Final_.pdf');
    });

    test(
        'TeacherDocumentRecord locks approved documents against owner deletion',
        () {
      const approvedDoc = TeacherDocumentRecord(
        id: 'd1',
        teacherId: 't-1',
        documentType: 'government_id',
        storageBucket: TeacherDocumentBucket.teacherDocuments,
        storagePath: 't-1/id.pdf',
        status: VerificationStatus.approved,
      );
      const resubmissionDoc = TeacherDocumentRecord(
        id: 'd2',
        teacherId: 't-1',
        documentType: 'government_id',
        storageBucket: TeacherDocumentBucket.teacherDocuments,
        storagePath: 't-1/id2.pdf',
        status: VerificationStatus.resubmissionRequired,
      );
      expect(approvedDoc.canOwnerDelete, isFalse);
      expect(resubmissionDoc.canOwnerDelete, isTrue);
    });
  });

  group('Milestone 3C Teacher Route RBAC Guards', () {
    test('blocks Parent & unauthenticated users from all new Teacher routes',
        () {
      const parent = AppUser(
        id: 'p-1',
        email: 'parent@example.com',
        fullName: 'Parent User',
        roles: <UserRole>[UserRole.parent],
        activeUserRole: UserRole.parent,
      );

      final routes = <String>[
        UserRoutePaths.teacherHome,
        UserRoutePaths.teacherOnboarding,
        UserRoutePaths.teacherOpportunities,
        UserRoutePaths.teacherOpportunityDetailPath('req-1'),
        UserRoutePaths.teacherMatches,
        UserRoutePaths.teacherMatchUnlockPath('m-1'),
        UserRoutePaths.teacherProfile,
        UserRoutePaths.teacherProfileEdit,
        UserRoutePaths.teacherQualifications,
        UserRoutePaths.teacherExperience,
        UserRoutePaths.teacherSubjects,
        UserRoutePaths.teacherAvailability,
        UserRoutePaths.teacherDocuments,
      ];

      for (final route in routes) {
        expect(resolveUserAppRedirect(null, route), SharedRoutePaths.signIn);
        expect(
          resolveUserAppRedirect(parent, route),
          UserRoutePaths.parentHome,
        );
        expect(resolveUserAppRedirect(_activeTeacher, route), isNull);
      }
    });
  });

  group('Milestone 3C Teacher Dashboard, Onboarding & Verification Docs', () {
    testWidgets(
      'Dashboard shows live KPIs and rejected verification reason cleanly on mobile',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        final repo = _FakeTeacherRepository();
        await tester.pumpWidget(_buildTeacherApp(repo: repo));
        await tester.pumpAndSettle();

        expect(find.text('Teacher Dashboard'), findsOneWidget);
        expect(find.text('Verification Rejected'), findsOneWidget);
        expect(
          find.textContaining('Clearer scan of degree certificate needed.'),
          findsOneWidget,
        );
        expect(find.text('Open Tuitions'), findsOneWidget);
        expect(find.text('6/6'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      '6-step Teacher Onboarding Wizard saves profile & advances cleanly to completion',
      (tester) async {
        tester.view.physicalSize = const Size(1280, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        final repo = _FakeTeacherRepository();
        await tester.pumpWidget(_buildTeacherApp(repo: repo));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Onboarding Wizard'));
        await tester.pumpAndSettle();

        // Step 1: Personal
        await tester.enterText(
          find.widgetWithText(AppTextField, 'Teaching Headline'),
          'IIT JEE & Board Physics Mentor',
        );
        await tester.ensureVisible(find.text('Save & Continue'));
        await tester.tap(find.text('Save & Continue'));
        await tester.pumpAndSettle();
        expect(
          repo.lastSavedProfile?.headline,
          'IIT JEE & Board Physics Mentor',
        );

        // Step 2: Area & Slots -> Save & Continue
        await tester.ensureVisible(find.text('Save & Continue'));
        await tester.tap(find.text('Save & Continue'));
        await tester.pumpAndSettle();

        // Step 3..5 -> Next Step
        for (var i = 0; i < 3; i++) {
          await tester.ensureVisible(find.text('Next Step'));
          await tester.tap(find.text('Next Step'));
          await tester.pumpAndSettle();
        }

        // Step 6: Finish Onboarding
        expect(find.text('Onboarding Readiness Summary'), findsOneWidget);
        await tester.ensureVisible(find.text('Finish Onboarding'));
        await tester.tap(find.text('Finish Onboarding'));
        await tester.pumpAndSettle();

        expect(find.text('Onboarding Profile Saved'), findsOneWidget);
      },
    );

    testWidgets(
      'Verification Documents uploads PDF, previews signed URL, and locks approved docs',
      (tester) async {
        tester.view.physicalSize = const Size(1280, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        final repo = _FakeTeacherRepository();
        final picker = _FakeTeacherFilePicker()
          ..nextFile = PickedUploadFile(
            fileName: 'bed_certificate.pdf',
            bytes: Uint8List.fromList(<int>[37, 80, 68, 70]),
            mimeType: 'application/pdf',
          );

        await tester.pumpWidget(
          _buildTeacherApp(repo: repo, filePicker: picker),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Verification & Docs'));
        await tester.pumpAndSettle();

        expect(find.text('Uploaded Documents (2)'), findsOneWidget);
        expect(find.text('Locked (Approved)'), findsOneWidget);
        // Only the 1 unapproved document should expose Remove
        expect(find.text('Remove'), findsOneWidget);

        await tester.ensureVisible(
          find.text('Select PDF / Image & Upload'),
        );
        await tester.tap(find.text('Select PDF / Image & Upload'));
        await tester.pumpAndSettle();

        expect(
          repo.lastUploadedDoc?.storageBucket,
          TeacherDocumentBucket.qualificationCertificates,
        );
        expect(find.text('Uploaded Documents (3)'), findsOneWidget);

        await tester.ensureVisible(find.text('Preview (Signed URL)').first);
        await tester.tap(find.text('Preview (Signed URL)').first);
        await tester.pumpAndSettle();

        expect(find.text('Private Document Link Ready'), findsOneWidget);
        expect(repo.lastSignedUrlRequestedPath, isNotNull);
        await tester.tap(find.text('Close'));
        await tester.pumpAndSettle();

        // Remove the pending uploaded document via confirmation dialog
        await tester.ensureVisible(find.text('Remove').first);
        await tester.tap(find.text('Remove').first);
        await tester.pumpAndSettle();
        await tester.tap(
          find.descendant(
            of: find.byType(AlertDialog),
            matching: find.text('Remove'),
          ),
        );
        await tester.pumpAndSettle();
        expect(repo.deletedDocumentId, isNotNull);
      },
    );
  });

  group('Milestone 3C Profile Editors, Opportunities & C-02 Matches', () {
    testWidgets(
      'Profile hub navigates to Edit Profile, Subjects (duplicate check), Qualifications & Availability',
      (tester) async {
        tester.view.physicalSize = const Size(1280, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        final repo = _FakeTeacherRepository();
        await tester.pumpWidget(_buildTeacherApp(repo: repo));
        await tester.pumpAndSettle();

        await tester.tap(find.byIcon(Icons.person_outline));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Edit Profile Details'));
        await tester.pumpAndSettle();
        await tester.enterText(
          find.widgetWithText(AppTextField, 'Base City'),
          'Udaipur',
        );
        await tester.ensureVisible(find.text('Save Profile'));
        await tester.tap(find.text('Save Profile'));
        await tester.pumpAndSettle();
        expect(repo.lastSavedProfile?.baseCity, 'Udaipur');
        expect(
          find.text('Teacher profile updated successfully.'),
          findsOneWidget,
        );

        await tester.ensureVisible(find.text('Back to Profile'));
        await tester.tap(find.text('Back to Profile'));
        await tester.pumpAndSettle();

        await tester.ensureVisible(find.text('Subjects & Class Levels'));
        await tester.tap(find.text('Subjects & Class Levels'));
        await tester.pumpAndSettle();

        repo.throwDuplicateSubject = true;
        await tester.enterText(
          find.widgetWithText(AppTextField, 'Subject Name'),
          'Mathematics',
        );
        await tester.enterText(
          find.widgetWithText(AppTextField, 'Class / Grade Level'),
          'Class 9–10',
        );
        await tester.ensureVisible(find.text('Add Subject'));
        await tester.tap(find.text('Add Subject'));
        await tester.pumpAndSettle();
        expect(find.textContaining('already exists'), findsOneWidget);
      },
    );

    testWidgets(
      'Opportunities filters without PII, and Matches shows C-02 banner + Status History dialog',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        final repo = _FakeTeacherRepository();
        await tester.pumpWidget(_buildTeacherApp(repo: repo));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Opportunities'));
        await tester.pumpAndSettle();

        expect(find.text('Class 10'), findsOneWidget);
        expect(find.text('Class 7'), findsOneWidget);
        expect(tester.takeException(), isNull);

        await tester.enterText(
          find.widgetWithText(AppTextField, 'Subject'),
          'Mathematics',
        );
        await tester.ensureVisible(find.text('Apply Filters'));
        await tester.tap(find.text('Apply Filters'));
        await tester.pumpAndSettle();

        expect(repo.lastOpportunityFilter?.subjectQuery, 'Mathematics');
        expect(find.text('Class 10'), findsOneWidget);
        expect(find.text('Class 7'), findsNothing);

        await tester.ensureVisible(find.text('View Requirement Details'));
        await tester.tap(find.text('View Requirement Details'));
        await tester.pumpAndSettle();

        expect(find.text('Matching & Privacy Policy (C-02)'), findsOneWidget);
        expect(
          find.text('Focused trigonometry and board test prep.'),
          findsOneWidget,
        );
        expect(find.textContaining('+9198'), findsNothing);

        await tester.tap(find.text('Matches'));
        await tester.pumpAndSettle();

        expect(find.text('Match Actions Policy (C-02)'), findsOneWidget);
        expect(find.text('Accept Match'), findsNothing);
        expect(find.text('Reject Match'), findsNothing);

        await tester.ensureVisible(find.text('Status History').first);
        await tester.tap(find.text('Status History').first);
        await tester.pumpAndSettle();

        expect(find.text('Match Status History'), findsOneWidget);
        expect(
          find.text('Assigned by matching coordinator'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'Tablet layout supports Qualifications, Experience, and Availability editors without overflow',
      (tester) async {
        tester.view.physicalSize = const Size(800, 1024);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        final repo = _FakeTeacherRepository();
        await tester.pumpWidget(_buildTeacherApp(repo: repo));
        await tester.pumpAndSettle();
        expect(find.byType(NavigationRail), findsOneWidget);
        expect(tester.takeException(), isNull);

        await tester.tap(find.byIcon(Icons.person_outline));
        await tester.pumpAndSettle();

        // Qualifications screen
        await tester.ensureVisible(find.text('Education & Qualifications'));
        await tester.tap(find.text('Education & Qualifications'));
        await tester.pumpAndSettle();
        await tester.enterText(
          find.widgetWithText(AppTextField, 'Degree / Credential'),
          'B.Ed Honors',
        );
        await tester.enterText(
          find.widgetWithText(AppTextField, 'University / Institution'),
          'Jaipur National University',
        );
        await tester.ensureVisible(find.text('Add Qualification'));
        await tester.tap(find.text('Add Qualification'));
        await tester.pumpAndSettle();
        expect(find.text('B.Ed Honors'), findsOneWidget);
        expect(tester.takeException(), isNull);

        await tester.ensureVisible(find.text('Back to Profile'));
        await tester.tap(find.text('Back to Profile'));
        await tester.pumpAndSettle();

        // Experience screen
        await tester.ensureVisible(find.text('Teaching Experience'));
        await tester.tap(find.text('Teaching Experience'));
        await tester.pumpAndSettle();
        await tester.enterText(
          find.widgetWithText(AppTextField, 'Organization / School'),
          'Modern Academy',
        );
        await tester.enterText(
          find.widgetWithText(AppTextField, 'Role Title'),
          'Mathematics Lecturer',
        );
        await tester.ensureVisible(find.text('Add Experience'));
        await tester.tap(find.text('Add Experience'));
        await tester.pumpAndSettle();
        expect(find.text('Mathematics Lecturer'), findsOneWidget);
        expect(tester.takeException(), isNull);

        await tester.ensureVisible(find.text('Back to Profile'));
        await tester.tap(find.text('Back to Profile'));
        await tester.pumpAndSettle();

        // Service Area & Availability screen
        await tester.ensureVisible(find.text('Service Area & Availability'));
        await tester.tap(find.text('Service Area & Availability'));
        await tester.pumpAndSettle();
        expect(find.text('Base City: Jaipur'), findsOneWidget);
        await tester.ensureVisible(find.text('Add Time Slot'));
        await tester.tap(find.text('Add Time Slot'));
        await tester.pumpAndSettle();
        expect(find.text('Weekly Slots (2)'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  });
}
