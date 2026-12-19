import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hometutorly_api/hometutorly_api.dart';
import 'package:hometutorly_auth/hometutorly_auth.dart';
import 'package:hometutorly_core/hometutorly_core.dart' as core;
import 'package:hometutorly_models/hometutorly_models.dart';

class _FakeAuthRepository implements AuthRepository {
  _FakeAuthRepository(
    this._user, {
    UserRole? pendingRole,
  }) : _pendingRegistrationRole = pendingRole;

  AppUser? _user;
  UserRole? _pendingRegistrationRole;
  UserRole? switchedTo;
  bool signedOut = false;
  int provisionCallCount = 0;
  final List<UserRole?> provisionedRolesRequested = <UserRole?>[];
  core.AppException? provisionError;
  bool nextSessionEstablishedOnSignUp = false;
  Duration provisionDelay = Duration.zero;

  String? resetEmailRequested;
  String? resentVerificationEmail;
  final List<ParentAddressInput> savedAddresses = <ParentAddressInput>[];

  @override
  Stream<AuthState> get onAuthStateChange => const Stream<AuthState>.empty();

  @override
  Session? get currentSession => null;

  @override
  User? get currentUser => null;

  @override
  UserRole? get pendingRegistrationRole => _pendingRegistrationRole;

  @override
  Future<AppUser?> fetchCurrentAppUser() async => _user;

  @override
  Future<void> signInWithEmailPassword({
    required String email,
    required String password,
  }) async {}

  @override
  Future<SignUpResult> signUpWithEmailPassword({
    required String email,
    required String password,
    required String fullName,
    UserRole? requestedRole,
    String? phone,
  }) async {
    if (requestedRole == UserRole.admin ||
        requestedRole == UserRole.superAdmin) {
      throw const core.AuthException('Disallowed registration role.');
    }
    _pendingRegistrationRole = requestedRole;
    if (nextSessionEstablishedOnSignUp) {
      _user = AppUser(
        id: '33333333-3333-3333-3333-333333333333',
        email: email.trim(),
        fullName: fullName.trim(),
        phone: phone?.trim(),
      );
    }
    return SignUpResult(
      email: email.trim(),
      sessionEstablished: nextSessionEstablishedOnSignUp,
      requestedRole: requestedRole,
    );
  }

  @override
  Future<RoleProvisionResult> provisionUserRole({UserRole? role}) async {
    if (role != null && role != UserRole.parent && role != UserRole.teacher) {
      throw const core.AuthException(
        'Self-service onboarding supports only Parent or Teacher roles.',
      );
    }
    provisionCallCount += 1;
    provisionedRolesRequested.add(role);
    if (provisionDelay > Duration.zero) {
      await Future<void>.delayed(provisionDelay);
    }
    if (provisionError != null) {
      throw provisionError!;
    }
    final resolved = role ?? _pendingRegistrationRole;
    if (resolved == null) {
      throw const core.AuthException('No onboarding role provided.');
    }
    final currentRoles = <UserRole>[...?_user?.roles];
    final wasAlreadyAssigned = currentRoles.contains(resolved);
    if (!wasAlreadyAssigned) {
      currentRoles.add(resolved);
    }
    final nextActive =
        _user?.activeUserRole ?? (currentRoles.length == 1 ? resolved : null);
    if (_user != null) {
      _user = _user!.copyWith(
        roles: currentRoles,
        activeUserRole: nextActive,
      );
    }
    return RoleProvisionResult(
      role: resolved,
      provisioned: !wasAlreadyAssigned,
      alreadyAssigned: wasAlreadyAssigned,
      activeUserRole: nextActive,
    );
  }

  @override
  Future<void> resendEmailVerification({required String email}) async {
    resentVerificationEmail = email.trim();
  }

  @override
  Future<void> sendPasswordResetEmail({required String email}) async {
    resetEmailRequested = email.trim();
  }

  @override
  Future<void> signInWithPhoneOtp({required String phone}) async {}

  @override
  Future<void> verifyPhoneOtp({
    required String phone,
    required String token,
  }) async {}

  @override
  Future<AppUser> switchActiveRole(UserRole role) async {
    if (role != UserRole.parent && role != UserRole.teacher) {
      throw const core.AuthException('Disallowed active role.');
    }
    switchedTo = role;
    _user = _user!.copyWith(activeUserRole: role);
    return _user!;
  }

  @override
  Future<AppUser> updateProfileSetup({
    required String fullName,
    String? phone,
  }) async {
    _user = _user!.copyWith(
      fullName: fullName.trim(),
      phone: phone ?? _user!.phone,
    );
    return _user!;
  }

  @override
  Future<void> saveInitialParentAddress(ParentAddressInput input) async {
    if (_user == null || !_user!.roles.contains(UserRole.parent)) {
      throw const core.AuthException('Parent role required.');
    }
    savedAddresses.add(input);
  }

  @override
  Future<void> signOut() async {
    signedOut = true;
    _user = null;
  }
}

void main() {
  test('UninitializedAuthRepository fails closed on auth calls', () async {
    const repo = UninitializedAuthRepository();
    expect(await repo.fetchCurrentAppUser(), isNull);
    await expectLater(
      repo.signInWithEmailPassword(email: 'a@b.com', password: 'secret'),
      throwsA(isA<core.ConfigurationException>()),
    );
    await expectLater(
      repo.signInWithPhoneOtp(phone: '+919800000001'),
      throwsA(isA<core.ConfigurationException>()),
    );
  });

  test('FakeAuthRepository supports role switching and signOut', () async {
    final repo = _FakeAuthRepository(
      const AppUser(
        id: '11111111-1111-1111-1111-111111111111',
        phone: '+919800000001',
        roles: [UserRole.parent, UserRole.teacher],
      ),
    );

    final loaded = await repo.fetchCurrentAppUser();
    expect(loaded?.resolveUserAppRole(), isA<UserAppRoleSelectionRequired>());

    final switched = await repo.switchActiveRole(UserRole.teacher);
    expect(switched.activeUserRole, UserRole.teacher);
    expect(repo.switchedTo, UserRole.teacher);

    await expectLater(
      repo.switchActiveRole(UserRole.admin),
      throwsA(isA<core.AuthException>()),
    );

    await repo.signOut();
    expect(repo.signedOut, isTrue);
    expect(await repo.fetchCurrentAppUser(), isNull);
  });

  test('Registration, password reset, profile update & parent address checks',
      () async {
    final repo = _FakeAuthRepository(
      const AppUser(
        id: '22222222-2222-2222-2222-222222222222',
        email: 'user@example.com',
        roles: [UserRole.teacher],
      ),
    );

    final signUp = await repo.signUpWithEmailPassword(
      email: 'newparent@example.com',
      password: 'Password123!',
      fullName: 'New Parent',
      requestedRole: UserRole.parent,
    );
    expect(signUp.needsVerification, isTrue);
    expect(signUp.requestedRole, UserRole.parent);

    await expectLater(
      repo.provisionUserRole(role: UserRole.admin),
      throwsA(isA<core.AuthException>()),
    );
    await expectLater(
      repo.provisionUserRole(role: UserRole.superAdmin),
      throwsA(isA<core.AuthException>()),
    );
    await expectLater(
      repo.signUpWithEmailPassword(
        email: 'bad2@example.com',
        password: 'Password123!',
        fullName: 'Attacker 2',
        requestedRole: UserRole.superAdmin,
      ),
      throwsA(isA<core.AuthException>()),
    );

    const uninit = UninitializedAuthRepository();
    await expectLater(
      uninit.provisionUserRole(role: UserRole.teacher),
      throwsA(isA<core.ConfigurationException>()),
    );

    await repo.resendEmailVerification(email: 'newparent@example.com');
    await repo.sendPasswordResetEmail(email: 'newparent@example.com');
    expect(repo.resentVerificationEmail, 'newparent@example.com');
    expect(repo.resetEmailRequested, 'newparent@example.com');

    final updated = await repo.updateProfileSetup(
      fullName: 'Updated Name',
      phone: '+919800000002',
    );
    expect(updated.fullName, 'Updated Name');
    expect(updated.phone, '+919800000002');

    // Teacher-only account cannot save parent address
    await expectLater(
      repo.saveInitialParentAddress(
        const ParentAddressInput(
          addressLine1: '12 Main St',
          city: 'Pune',
          state: 'Maharashtra',
          postalCode: '411001',
          latitude: 18.52,
          longitude: 73.85,
        ),
      ),
      throwsA(isA<core.AuthException>()),
    );
  });

  group('Role provisioning helpers & CurrentAppUserNotifier', () {
    test(
        'parseOnboardingUserRole allows only parent/teacher and rejects admin/super_admin',
        () {
      expect(parseOnboardingUserRole('teacher'), UserRole.teacher);
      expect(parseOnboardingUserRole(' PARENT '), UserRole.parent);
      expect(parseOnboardingUserRole('admin'), isNull);
      expect(parseOnboardingUserRole('super_admin'), isNull);
      expect(parseOnboardingUserRole(null), isNull);

      final parsed = SupabaseAuthRepository.parseProvisionRoleResponse(
        <String, dynamic>{
          'ok': true,
          'role': 'teacher',
          'provisioned': true,
          'already_assigned': false,
          'active_user_role': 'teacher',
        },
      );
      expect(parsed.role, UserRole.teacher);
      expect(parsed.provisioned, isTrue);
      expect(parsed.activeUserRole, UserRole.teacher);

      expect(
        () => SupabaseAuthRepository.parseProvisionRoleResponse(
          <String, dynamic>{'ok': true, 'role': 'super_admin'},
        ),
        throwsA(isA<core.AuthException>()),
      );
    });

    test(
        'Teacher sign-in auto-provisions role and sets pending onboarding target',
        () async {
      final repo = _FakeAuthRepository(
        const AppUser(
          id: 'teacher-new-1',
          email: 'newteacher@example.com',
          fullName: 'New Teacher',
        ),
        pendingRole: UserRole.teacher,
      );
      final container = ProviderContainer(
        overrides: [authRepositoryProvider.overrideWithValue(repo)],
      );
      addTearDown(container.dispose);

      // Coalesce concurrent refresh calls into single server provisioning.
      final notifier = container.read(currentAppUserProvider.notifier);
      final results = await Future.wait([
        notifier.refresh(),
        notifier.refresh(),
      ]);

      expect(repo.provisionCallCount, 1);
      expect(repo.provisionedRolesRequested, [UserRole.teacher]);
      expect(results[0]?.roles, [UserRole.teacher]);
      expect(results[0]?.activeUserRole, UserRole.teacher);
      expect(
        container.read(pendingOnboardingRoleProvider),
        UserRole.teacher,
      );

      await notifier.signOut();
      expect(container.read(currentAppUserProvider), isNull);
      expect(container.read(pendingOnboardingRoleProvider), isNull);
    });

    test('Parent signup with immediate session auto-provisions parent role',
        () async {
      final repo = _FakeAuthRepository(null)
        ..nextSessionEstablishedOnSignUp = true;
      final container = ProviderContainer(
        overrides: [authRepositoryProvider.overrideWithValue(repo)],
      );
      addTearDown(container.dispose);

      final result = await container
          .read(currentAppUserProvider.notifier)
          .signUpWithEmailPassword(
            email: 'newparent@example.com',
            password: 'Password123!',
            fullName: 'New Parent',
            requestedRole: UserRole.parent,
          );

      expect(result.sessionEstablished, isTrue);
      expect(repo.provisionCallCount, 1);
      expect(
        container.read(currentAppUserProvider)?.roles,
        [UserRole.parent],
      );
      expect(
        container.read(pendingOnboardingRoleProvider),
        UserRole.parent,
      );
    });

    test(
        'Suspended users, admin-only, and dual-role accounts preserve security invariants',
        () async {
      final suspendedRepo = _FakeAuthRepository(
        const AppUser(
          id: 'susp-1',
          email: 'susp@example.com',
          status: AccountStatus.suspended,
        ),
        pendingRole: UserRole.teacher,
      );
      final suspendedContainer = ProviderContainer(
        overrides: [authRepositoryProvider.overrideWithValue(suspendedRepo)],
      );
      addTearDown(suspendedContainer.dispose);

      final suspendedUser = await suspendedContainer
          .read(currentAppUserProvider.notifier)
          .refresh();
      expect(suspendedUser?.status, AccountStatus.suspended);
      expect(suspendedRepo.provisionCallCount, 0);
      expect(
        suspendedContainer.read(pendingOnboardingRoleProvider),
        isNull,
      );

      final dualRepo = _FakeAuthRepository(
        const AppUser(
          id: 'dual-1',
          email: 'dual@example.com',
          roles: [UserRole.parent, UserRole.teacher],
        ),
        pendingRole: UserRole.teacher,
      );
      final dualContainer = ProviderContainer(
        overrides: [authRepositoryProvider.overrideWithValue(dualRepo)],
      );
      addTearDown(dualContainer.dispose);

      final dualUser =
          await dualContainer.read(currentAppUserProvider.notifier).refresh();
      expect(dualRepo.provisionCallCount, 0);
      expect(dualUser?.activeUserRole, isNull);
      expect(
        dualUser?.resolveUserAppRole(),
        isA<UserAppRoleSelectionRequired>(),
      );

      await expectLater(
        dualContainer
            .read(currentAppUserProvider.notifier)
            .provisionRole(UserRole.admin),
        throwsA(isA<core.AuthException>()),
      );
      await expectLater(
        dualContainer
            .read(currentAppUserProvider.notifier)
            .provisionRole(UserRole.superAdmin),
        throwsA(isA<core.AuthException>()),
      );
    });
  });
}
