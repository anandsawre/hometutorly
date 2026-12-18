import 'package:hometutorly_api/hometutorly_api.dart';
import 'package:hometutorly_core/hometutorly_core.dart' as core;
import 'package:hometutorly_models/hometutorly_models.dart';

/// Contract for authentication and profile-role operations across Home Tutorly apps.
abstract interface class AuthRepository {
  /// Stream of authentication state changes.
  Stream<AuthState> get onAuthStateChange;

  /// Currently active session, if any.
  Session? get currentSession;

  /// Currently signed-in Supabase user, if any.
  User? get currentUser;

  /// Signs in with [email] and [password].
  Future<void> signInWithEmailPassword({
    required String email,
    required String password,
  });

  /// Requests a Phone OTP login code for [phone].
  Future<void> signInWithPhoneOtp({
    required String phone,
  });

  /// Verifies a Phone OTP [token] for [phone].
  Future<void> verifyPhoneOtp({
    required String phone,
    required String token,
  });

  /// Fetches the authenticated user's `public.profiles` row and active
  /// (`revoked_at IS NULL`) `public.user_roles` rows.
  Future<AppUser?> fetchCurrentAppUser();

  /// Switches the user's persisted `profiles.active_user_role` to [role].
  ///
  /// Only `UserRole.parent` and `UserRole.teacher` are permitted; PostgreSQL
  /// trigger `trg_profiles_guard` validates role ownership server-side.
  Future<AppUser> switchActiveRole(UserRole role);

  /// Signs out the current user.
  Future<void> signOut();
}

/// Safe fail-closed [AuthRepository] used when Supabase has not been initialized
/// (for example in isolated widget tests without `ProviderScope` overrides).
class UninitializedAuthRepository implements AuthRepository {
  /// Creates an [UninitializedAuthRepository].
  const UninitializedAuthRepository();

  @override
  Stream<AuthState> get onAuthStateChange => const Stream<AuthState>.empty();

  @override
  Session? get currentSession => null;

  @override
  User? get currentUser => null;

  @override
  Future<AppUser?> fetchCurrentAppUser() async => null;

  @override
  Future<void> signInWithEmailPassword({
    required String email,
    required String password,
  }) async {
    throw const core.ConfigurationException(
      'Supabase has not been initialized.',
    );
  }

  @override
  Future<void> signInWithPhoneOtp({required String phone}) async {
    throw const core.ConfigurationException(
      'Supabase has not been initialized.',
    );
  }

  @override
  Future<void> verifyPhoneOtp({
    required String phone,
    required String token,
  }) async {
    throw const core.ConfigurationException(
      'Supabase has not been initialized.',
    );
  }

  @override
  Future<AppUser> switchActiveRole(UserRole role) async {
    throw const core.ConfigurationException(
      'Supabase has not been initialized.',
    );
  }

  @override
  Future<void> signOut() async {}
}

/// Supabase-backed implementation of [AuthRepository].
class SupabaseAuthRepository implements AuthRepository {
  /// Creates a [SupabaseAuthRepository] using [client].
  const SupabaseAuthRepository(this._client);

  final SupabaseClient _client;

  @override
  Stream<AuthState> get onAuthStateChange => _client.auth.onAuthStateChange;

  @override
  Session? get currentSession => _client.auth.currentSession;

  @override
  User? get currentUser => _client.auth.currentUser;

  @override
  Future<void> signInWithEmailPassword({
    required String email,
    required String password,
  }) async {
    try {
      await _client.auth.signInWithPassword(
        email: email.trim(),
        password: password,
      );
    } on Exception catch (error, stackTrace) {
      throw core.AuthException(
        'Sign-in failed. Please check your credentials and try again.',
        cause: error,
        stackTrace: stackTrace,
      );
    }
  }

  @override
  Future<void> signInWithPhoneOtp({required String phone}) async {
    final normalized = phone.trim();
    if (normalized.isEmpty) {
      throw const core.AuthException('Phone number is required.');
    }
    try {
      await _client.auth.signInWithOtp(phone: normalized);
    } on Exception catch (error, stackTrace) {
      throw core.AuthException(
        'Failed to send OTP. Please verify the phone number and try again.',
        cause: error,
        stackTrace: stackTrace,
      );
    }
  }

  @override
  Future<void> verifyPhoneOtp({
    required String phone,
    required String token,
  }) async {
    final normalizedPhone = phone.trim();
    final normalizedToken = token.trim();
    if (normalizedPhone.isEmpty || normalizedToken.isEmpty) {
      throw const core.AuthException('Phone number and OTP code are required.');
    }
    try {
      await _client.auth.verifyOTP(
        phone: normalizedPhone,
        token: normalizedToken,
        type: OtpType.sms,
      );
    } on Exception catch (error, stackTrace) {
      throw core.AuthException(
        'OTP verification failed. Please check the code and try again.',
        cause: error,
        stackTrace: stackTrace,
      );
    }
  }

  @override
  Future<AppUser?> fetchCurrentAppUser() async {
    final user = _client.auth.currentUser;
    if (user == null) {
      return null;
    }

    try {
      final profileRow = await _client
          .from('profiles')
          .select()
          .eq('id', user.id)
          .maybeSingle();

      if (profileRow == null) {
        return null;
      }

      final List<dynamic> roleRows = await _client
          .from('user_roles')
          .select('role')
          .eq('user_id', user.id)
          .isFilter('revoked_at', null);

      final activeRoles = <String>[];
      for (final row in roleRows) {
        if (row is Map<String, dynamic>) {
          final roleValue = row['role'];
          if (roleValue is String) {
            activeRoles.add(roleValue);
          }
        }
      }

      final merged = Map<String, dynamic>.from(profileRow)
        ..['roles'] = activeRoles;
      final appUser = AppUser.fromJson(merged);
      if (!appUser.hasContactIdentifier) {
        throw const core.AuthException(
          'Profile violates contact invariant (missing email and phone).',
        );
      }
      return appUser;
    } on core.AuthException {
      rethrow;
    } on Exception catch (error, stackTrace) {
      throw core.AuthException(
        'Failed to load authenticated user profile.',
        cause: error,
        stackTrace: stackTrace,
      );
    }
  }

  @override
  Future<AppUser> switchActiveRole(UserRole role) async {
    if (role != UserRole.parent && role != UserRole.teacher) {
      throw const core.AuthException(
        'active_user_role can only be switched to parent or teacher.',
      );
    }

    final user = _client.auth.currentUser;
    if (user == null) {
      throw const core.AuthException('No authenticated user session.');
    }

    try {
      await _client
          .from('profiles')
          .update({'active_user_role': role.name}).eq('id', user.id);

      final updated = await fetchCurrentAppUser();
      if (updated == null) {
        throw const core.AuthException(
          'Unable to reload profile after role switch.',
        );
      }
      return updated;
    } on core.AuthException {
      rethrow;
    } on Exception catch (error, stackTrace) {
      throw core.AuthException(
        'Role switch rejected by database policy.',
        cause: error,
        stackTrace: stackTrace,
      );
    }
  }

  @override
  Future<void> signOut() async {
    try {
      await _client.auth.signOut();
    } on Exception catch (error, stackTrace) {
      throw core.AuthException(
        'Sign-out failed.',
        cause: error,
        stackTrace: stackTrace,
      );
    }
  }
}
