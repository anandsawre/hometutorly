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
}
