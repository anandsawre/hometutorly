import 'package:flutter_test/flutter_test.dart';
import 'package:hometutorly_api/hometutorly_api.dart';
import 'package:hometutorly_auth/hometutorly_auth.dart';
import 'package:hometutorly_core/hometutorly_core.dart' as core;
import 'package:hometutorly_models/hometutorly_models.dart';

class _FakeAuthRepository implements AuthRepository {
  _FakeAuthRepository(this._user);

  AppUser? _user;
  UserRole? switchedTo;
  bool signedOut = false;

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
    return SignUpResult(
      email: email.trim(),
      sessionEstablished: false,
      requestedRole: requestedRole,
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
      repo.signUpWithEmailPassword(
        email: 'bad@example.com',
        password: 'Password123!',
        fullName: 'Attacker',
        requestedRole: UserRole.admin,
      ),
      throwsA(isA<core.AuthException>()),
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
}
