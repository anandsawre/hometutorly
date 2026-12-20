import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hometutorly_api/hometutorly_api.dart';
import 'package:hometutorly_auth/hometutorly_auth.dart';
import 'package:hometutorly_core/hometutorly_core.dart' as core;
import 'package:hometutorly_models/hometutorly_models.dart';
import 'package:hometutorly_routing/hometutorly_routing.dart';
import 'package:user_app/app/app.dart';
import 'package:user_app/app/router/user_router.dart';
import 'package:user_app/app/theme/user_theme.dart';
import 'package:user_app/core/config_provider.dart';
import 'package:user_app/features/authentication/presentation/onboarding_required_screen.dart';
import 'package:user_app/features/parent/application/parent_providers.dart';
import 'package:user_app/features/parent/domain/parent_models.dart';
import 'package:user_app/features/teacher/application/teacher_providers.dart';
import 'package:user_app/features/teacher/domain/teacher_models.dart';

class _InMemoryFlowAuthRepository implements AuthRepository {
  _InMemoryFlowAuthRepository({
    this.initialUser,
    UserRole? initialPendingRole,
    this.sessionEstablishedOnSignUp = false,
  })  : _currentUser = initialUser,
        _pendingRegistrationRole = initialPendingRole;

  final AppUser? initialUser;
  AppUser? _currentUser;
  UserRole? _pendingRegistrationRole;
  bool sessionEstablishedOnSignUp;
  core.AppException? nextProvisionError;

  final StreamController<AuthState> _authStreamController =
      StreamController<AuthState>.broadcast();
  final List<UserRole?> provisionedCalls = <UserRole?>[];
  final List<ParentAddressInput> savedAddresses = <ParentAddressInput>[];
  String? registeredEmail;

  void dispose() {
    _authStreamController.close();
  }

  @override
  Stream<AuthState> get onAuthStateChange => _authStreamController.stream;

  @override
  Session? get currentSession => null;

  @override
  User? get currentUser => null;

  @override
  UserRole? get pendingRegistrationRole => _pendingRegistrationRole;

  @override
  Future<AppUser?> fetchCurrentAppUser() async => _currentUser;

  @override
  Future<SignUpResult> signUpWithEmailPassword({
    required String email,
    required String password,
    required String fullName,
    UserRole? requestedRole,
    String? phone,
  }) async {
    if (requestedRole != null &&
        requestedRole != UserRole.parent &&
        requestedRole != UserRole.teacher) {
      throw const core.AuthException(
        'Self-registration supports only Parent or Teacher onboarding.',
      );
    }
    registeredEmail = email.trim();
    _pendingRegistrationRole = requestedRole;

    // Simulates handle_new_user() creating profiles with zero user_roles rows.
    _currentUser = AppUser(
      id: '33333333-3333-3333-3333-333333333333',
      email: email.trim(),
      fullName: fullName.trim(),
      phone: phone?.trim(),
    );

    return SignUpResult(
      email: email.trim(),
      sessionEstablished: sessionEstablishedOnSignUp,
      requestedRole: requestedRole,
    );
  }

  @override
  Future<void> signInWithEmailPassword({
    required String email,
    required String password,
  }) async {
    // Email confirmation completed -> authenticated user still starts with 0 roles
    // until enable-user-role server-side provisioning runs.
    _currentUser ??= AppUser(
      id: '33333333-3333-3333-3333-333333333333',
      email: email.trim(),
      fullName: 'Registered User',
    );
  }

  @override
  Future<RoleProvisionResult> provisionUserRole({UserRole? role}) async {
    if (role != null && role != UserRole.parent && role != UserRole.teacher) {
      throw const core.AuthException(
        'Self-service onboarding supports only Parent or Teacher roles.',
      );
    }
    provisionedCalls.add(role);
    if (nextProvisionError != null) {
      throw nextProvisionError!;
    }
    final target = role ?? _pendingRegistrationRole;
    if (target == null) {
      throw const core.AuthException('No onboarding role requested.');
    }
    final updatedRoles = <UserRole>[...?_currentUser?.roles];
    final inserted = !updatedRoles.contains(target);
    if (inserted) {
      updatedRoles.add(target);
    }
    final active = _currentUser?.activeUserRole ??
        (updatedRoles.length == 1 ? target : null);
    if (_currentUser != null) {
      _currentUser = _currentUser!.copyWith(
        roles: updatedRoles,
        activeUserRole: active,
      );
    }
    return RoleProvisionResult(
      role: target,
      provisioned: inserted,
      alreadyAssigned: !inserted,
      activeUserRole: active,
    );
  }

  @override
  Future<void> resendEmailVerification({required String email}) async {}

  @override
  Future<void> sendPasswordResetEmail({required String email}) async {}

  @override
  Future<void> signInWithPhoneOtp({required String phone}) async {}

  @override
  Future<void> verifyPhoneOtp({
    required String phone,
    required String token,
  }) async {}

  @override
  Future<AppUser> switchActiveRole(UserRole role) async {
    _currentUser = _currentUser!.copyWith(activeUserRole: role);
    return _currentUser!;
  }

  @override
  Future<AppUser> updateProfileSetup({
    required String fullName,
    String? phone,
  }) async {
    _currentUser = _currentUser!.copyWith(
      fullName: fullName.trim(),
      phone: phone ?? _currentUser!.phone,
    );
    return _currentUser!;
  }

  @override
  Future<void> saveInitialParentAddress(ParentAddressInput input) async {
    if (_currentUser == null ||
        !_currentUser!.roles.contains(UserRole.parent)) {
      throw const core.AuthException('Parent role required.');
    }
    savedAddresses.add(input);
  }

  @override
  Future<void> signOut() async {
    _currentUser = null;
  }
}

core.EnvConfig _testConfig() => core.EnvConfig.validated(
      environment: core.AppEnvironment.development,
      supabaseUrl: 'https://test.supabase.co',
      supabaseAnonKey: 'test-anon-key',
    );

TeacherFullProfile _emptyTeacherProfile() => const TeacherFullProfile(
      profile: TeacherProfileDetails(
        userId: '33333333-3333-3333-3333-333333333333',
        fullName: 'Teacher Priya',
        email: 'priya@example.com',
        hasTeacherRow: true,
      ),
    );

class _SeededNotifier extends CurrentAppUserNotifier {
  _SeededNotifier(this._seeded);

  final AppUser? _seeded;

  @override
  AppUser? build() => _seeded;

  @override
  Future<AppUser?> refresh() async => state;
}

void main() {
  group('resolveUserAppRedirect post-provisioning onboarding & RBAC', () {
    test('routes newly provisioned Teacher straight to /teacher/onboarding',
        () {
      const teacher = AppUser(
        id: 't-new',
        email: 'tnew@example.com',
        roles: [UserRole.teacher],
        activeUserRole: UserRole.teacher,
      );

      expect(
        resolveUserAppRedirect(
          teacher,
          SharedRoutePaths.signIn,
          pendingOnboardingRole: UserRole.teacher,
        ),
        UserRoutePaths.teacherOnboarding,
      );
      expect(
        resolveUserAppRedirect(
          teacher,
          UserRoutePaths.onboarding,
          pendingOnboardingRole: UserRole.teacher,
        ),
        UserRoutePaths.teacherOnboarding,
      );
      // Blocks Parent routes even while in Teacher onboarding
      expect(
        resolveUserAppRedirect(
          teacher,
          UserRoutePaths.parentHome,
          pendingOnboardingRole: UserRole.teacher,
        ),
        UserRoutePaths.teacherOnboarding,
      );
      // Allows Teacher onboarding route without redirect loop
      expect(
        resolveUserAppRedirect(
          teacher,
          UserRoutePaths.teacherOnboarding,
          pendingOnboardingRole: UserRole.teacher,
        ),
        isNull,
      );
    });

    test('routes newly provisioned Parent straight to /parent/profile-setup',
        () {
      const parent = AppUser(
        id: 'p-new',
        email: 'pnew@example.com',
        roles: [UserRole.parent],
        activeUserRole: UserRole.parent,
      );

      expect(
        resolveUserAppRedirect(
          parent,
          SharedRoutePaths.signIn,
          pendingOnboardingRole: UserRole.parent,
        ),
        UserRoutePaths.parentProfileSetup,
      );
      // Blocks Teacher routes cleanly
      expect(
        resolveUserAppRedirect(
          parent,
          UserRoutePaths.teacherOnboarding,
          pendingOnboardingRole: UserRole.parent,
        ),
        UserRoutePaths.parentProfileSetup,
      );
      expect(
        resolveUserAppRedirect(
          parent,
          UserRoutePaths.parentProfileSetup,
          pendingOnboardingRole: UserRole.parent,
        ),
        isNull,
      );
    });

    test('keeps existing single-role & dual-role accounts unchanged', () {
      const existingTeacher = AppUser(
        id: 't-old',
        email: 'told@example.com',
        roles: [UserRole.teacher],
        activeUserRole: UserRole.teacher,
      );
      expect(
        resolveUserAppRedirect(existingTeacher, SharedRoutePaths.signIn),
        UserRoutePaths.teacherHome,
      );

      const dualUser = AppUser(
        id: 'dual-1',
        email: 'dual@example.com',
        roles: [UserRole.parent, UserRole.teacher],
      );
      expect(
        resolveUserAppRedirect(
          dualUser,
          SharedRoutePaths.signIn,
          pendingOnboardingRole: UserRole.teacher,
        ),
        UserRoutePaths.selectRole,
      );
    });
  });

  group('End-to-end Role Provisioning Widget Flows', () {
    testWidgets(
      'Teacher registration -> verification -> sign-in provisions Teacher role and routes to Teacher Onboarding Wizard',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        final repo = _InMemoryFlowAuthRepository();
        addTearDown(repo.dispose);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              envConfigProvider.overrideWithValue(_testConfig()),
              authRepositoryProvider.overrideWithValue(repo),
              userInitialRouteProvider
                  .overrideWithValue(SharedRoutePaths.signIn),
              teacherFullProfileProvider.overrideWith(
                (ref) async => _emptyTeacherProfile(),
              ),
            ],
            child: const UserApp(),
          ),
        );
        await tester.pumpAndSettle();

        // 1. Tap Register as Teacher on SignInScreen
        await tester.ensureVisible(find.text('Register as Teacher'));
        await tester.tap(find.text('Register as Teacher'));
        await tester.pumpAndSettle();
        expect(find.text('Teacher Registration'), findsOneWidget);

        await tester.enterText(
          find.widgetWithText(TextFormField, 'Enter your full legal name'),
          'Teacher Priya',
        );
        await tester.enterText(
          find.widgetWithText(TextFormField, 'you@example.com'),
          'priya@example.com',
        );
        await tester.enterText(
          find.widgetWithText(TextFormField, 'Minimum 8 characters'),
          'StrongPass1!',
        );
        await tester.enterText(
          find.widgetWithText(TextFormField, 'Re-enter your password'),
          'StrongPass1!',
        );
        await tester.ensureVisible(find.text('Create Teacher Account'));
        await tester.tap(find.text('Create Teacher Account'));
        await tester.pumpAndSettle();

        // 2. Verify selected Teacher role is communicated cleanly on VerificationScreen
        expect(find.text('Verify Your Email'), findsOneWidget);
        expect(
          find.textContaining('Teacher onboarding role will activate'),
          findsOneWidget,
        );

        // 3. Return to Sign In after confirming email link
        await tester.ensureVisible(find.text('Proceed to Sign In'));
        await tester.tap(find.text('Proceed to Sign In'));
        await tester.pumpAndSettle();

        await tester.enterText(
          find.widgetWithText(TextFormField, 'you@example.com'),
          'priya@example.com',
        );
        await tester.enterText(
          find.widgetWithText(TextFormField, 'Enter your password'),
          'StrongPass1!',
        );
        await tester.ensureVisible(find.text('Sign In with Email'));
        await tester.tap(find.text('Sign In with Email'));
        await tester.pumpAndSettle();

        // 4. Server provisioning succeeded -> user lands directly in Teacher Onboarding Wizard, NOT OnboardingRequiredScreen!
        expect(repo.provisionedCalls, [UserRole.teacher]);
        expect(find.text('Teacher Onboarding'), findsOneWidget);
        expect(find.text('No Parent or Teacher Role Assigned'), findsNothing);
      },
    );

    testWidgets(
      'Parent registration with immediate session routes to Parent Profile Setup -> Address Setup -> Parent Dashboard',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        final repo = _InMemoryFlowAuthRepository(
          sessionEstablishedOnSignUp: true,
        );
        addTearDown(repo.dispose);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              envConfigProvider.overrideWithValue(_testConfig()),
              authRepositoryProvider.overrideWithValue(repo),
              userInitialRouteProvider
                  .overrideWithValue(SharedRoutePaths.signIn),
              parentDashboardProvider.overrideWith(
                (ref) async => const ParentDashboardSummary(
                  requirementsCount: 0,
                  openRequirementsCount: 0,
                  matchesCount: 0,
                  unreadNotificationsCount: 0,
                  approvedTeachersCount: 0,
                  addressCount: 1,
                ),
              ),
            ],
            child: const UserApp(),
          ),
        );
        await tester.pumpAndSettle();

        await tester.ensureVisible(find.text('Register as Parent'));
        await tester.tap(find.text('Register as Parent'));
        await tester.pumpAndSettle();
        expect(find.text('Parent Registration'), findsOneWidget);

        await tester.enterText(
          find.widgetWithText(TextFormField, 'Enter your full legal name'),
          'Parent Asha',
        );
        await tester.enterText(
          find.widgetWithText(TextFormField, 'you@example.com'),
          'asha@example.com',
        );
        await tester.enterText(
          find.widgetWithText(TextFormField, 'Minimum 8 characters'),
          'StrongPass1!',
        );
        await tester.enterText(
          find.widgetWithText(TextFormField, 'Re-enter your password'),
          'StrongPass1!',
        );
        await tester.ensureVisible(find.text('Create Parent Account'));
        await tester.tap(find.text('Create Parent Account'));
        await tester.pumpAndSettle();

        // Lands on Parent Profile Setup onboarding step
        expect(repo.provisionedCalls, [UserRole.parent]);
        expect(find.text('Basic Profile Details'), findsOneWidget);
        expect(find.text('Continue to Address Setup'), findsOneWidget);

        await tester.ensureVisible(find.text('Continue to Address Setup'));
        await tester.tap(find.text('Continue to Address Setup'));
        await tester.pumpAndSettle();

        expect(find.text('Parent Service Address'), findsOneWidget);
        await tester.enterText(
          find.widgetWithText(TextFormField, 'House / Flat / Street'),
          '15 Park Street',
        );
        await tester.enterText(
          find.widgetWithText(TextFormField, 'Bengaluru'),
          'Kolkata',
        );
        await tester.enterText(
          find.widgetWithText(TextFormField, 'Karnataka'),
          'West Bengal',
        );
        await tester.enterText(
          find.widgetWithText(TextFormField, '560001'),
          '700016',
        );
        await tester.enterText(
          find.widgetWithText(TextFormField, '12.9716'),
          '22.5535',
        );
        await tester.enterText(
          find.widgetWithText(TextFormField, '77.5946'),
          '88.3533',
        );
        await tester.ensureVisible(find.text('Save Address'));
        await tester.tap(find.text('Save Address'));
        await tester.pumpAndSettle();

        expect(find.text('Address Saved'), findsOneWidget);
        expect(repo.savedAddresses.single.city, 'Kolkata');

        await tester.ensureVisible(find.text('Continue to Parent Dashboard'));
        await tester.tap(find.text('Continue to Parent Dashboard'));
        await tester.pumpAndSettle();

        expect(find.text('Parent Dashboard'), findsOneWidget);
      },
    );

    testWidgets(
      'OnboardingRequiredScreen isolates admin accounts without self-provisioning actions',
      (tester) async {
        const adminOnly = AppUser(
          id: 'admin-1',
          email: 'admin@example.com',
          roles: [UserRole.admin],
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              envConfigProvider.overrideWithValue(_testConfig()),
              currentAppUserProvider.overrideWith(
                () => _SeededNotifier(adminOnly),
              ),
            ],
            child: const UserApp(),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('No Parent or Teacher Role Assigned'), findsOneWidget);
        expect(find.text('Continue Onboarding as Teacher'), findsNothing);
        expect(find.text('Continue Onboarding as Parent'), findsNothing);
      },
    );

    testWidgets(
      'OnboardingRequiredScreen surfaces server error and recovers role setup cleanly on retry',
      (tester) async {
        const rolelessTeacher = AppUser(
          id: '33333333-3333-3333-3333-333333333333',
          email: 't@example.com',
          fullName: 'Teacher Two',
        );
        final recoveryRepo = _InMemoryFlowAuthRepository(
          initialUser: rolelessTeacher,
          initialPendingRole: UserRole.teacher,
        )..nextProvisionError = const core.AuthException(
            'Temporary provisioning failure.',
          );
        addTearDown(recoveryRepo.dispose);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              envConfigProvider.overrideWithValue(_testConfig()),
              authRepositoryProvider.overrideWithValue(recoveryRepo),
              teacherFullProfileProvider.overrideWith(
                (ref) async => _emptyTeacherProfile(),
              ),
            ],
            child: MaterialApp(
              theme: UserTheme.light,
              home: const OnboardingRequiredScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.ensureVisible(find.text('Complete Teacher Role Setup'));
        await tester.tap(find.text('Complete Teacher Role Setup'));
        await tester.pumpAndSettle();
        expect(find.text('Temporary provisioning failure.'), findsOneWidget);

        recoveryRepo.nextProvisionError = null;
        await tester.ensureVisible(find.text('Complete Teacher Role Setup'));
        await tester.tap(find.text('Complete Teacher Role Setup'));
        await tester.pumpAndSettle();
        expect(recoveryRepo.provisionedCalls, [
          UserRole.teacher,
          UserRole.teacher,
        ]);
        expect(
          (await recoveryRepo.fetchCurrentAppUser())?.roles,
          [UserRole.teacher],
        );
      },
    );
  });
}
