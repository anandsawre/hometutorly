import 'package:hometutorly_api/hometutorly_api.dart';
import 'package:hometutorly_core/hometutorly_core.dart' as core;

/// Contract for authentication operations across Home Tutorly apps.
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

  /// Signs out the current user.
  Future<void> signOut();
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
