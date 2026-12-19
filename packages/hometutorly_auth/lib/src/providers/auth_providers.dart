import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hometutorly_api/hometutorly_api.dart';
import 'package:hometutorly_models/hometutorly_models.dart';

import '../repositories/auth_repository.dart';

/// Provides the initialized [SupabaseClient].
///
/// Must be overridden in `ProviderScope` or only read after
/// [SupabaseInitializer.initialize] has completed.
final supabaseClientProvider = Provider<SupabaseClient>(
  (ref) => Supabase.instance.client,
);

/// Provides the [AuthRepository] used across the application.
///
/// Falls back to [UninitializedAuthRepository] if [SupabaseInitializer] has not
/// been initialized (e.g., isolated widget tests).
final authRepositoryProvider = Provider<AuthRepository>(
  (ref) {
    if (!SupabaseInitializer.isInitialized) {
      return const UninitializedAuthRepository();
    }
    return SupabaseAuthRepository(ref.watch(supabaseClientProvider));
  },
);

/// Emits authentication state changes from [AuthRepository].
final authStateChangesProvider = StreamProvider<AuthState>(
  (ref) => ref.watch(authRepositoryProvider).onAuthStateChange,
);

/// Manages the synchronized [AppUser] state (profile + active roles) for routing.
class CurrentAppUserNotifier extends Notifier<AppUser?> {
  @override
  AppUser? build() {
    ref.listen<AsyncValue<AuthState>>(authStateChangesProvider, (_, next) {
      next.whenData((authState) {
        if (authState.session == null) {
          state = null;
        } else {
          // Intentionally fire-and-forget hydration upon auth state change.
          refresh();
        }
      });
    });
    return null;
  }

  /// Hydrates [state] from [AuthRepository.fetchCurrentAppUser].
  Future<AppUser?> refresh() async {
    final user = await ref.read(authRepositoryProvider).fetchCurrentAppUser();
    state = user;
    return user;
  }

  /// Signs in with email/password and hydrates [state].
  Future<AppUser?> signInWithEmailPassword({
    required String email,
    required String password,
  }) async {
    final repo = ref.read(authRepositoryProvider);
    await repo.signInWithEmailPassword(email: email, password: password);
    return refresh();
  }

  /// Requests a Phone OTP login code for [phone].
  Future<void> signInWithPhoneOtp({
    required String phone,
  }) =>
      ref.read(authRepositoryProvider).signInWithPhoneOtp(phone: phone);

  /// Verifies a Phone OTP [token] for [phone] and hydrates [state].
  Future<AppUser?> verifyPhoneOtp({
    required String phone,
    required String token,
  }) async {
    final repo = ref.read(authRepositoryProvider);
    await repo.verifyPhoneOtp(phone: phone, token: token);
    return refresh();
  }

  /// Registers a new account and hydrates [state] if a session is immediately open.
  Future<SignUpResult> signUpWithEmailPassword({
    required String email,
    required String password,
    required String fullName,
    UserRole? requestedRole,
    String? phone,
  }) async {
    final repo = ref.read(authRepositoryProvider);
    final result = await repo.signUpWithEmailPassword(
      email: email,
      password: password,
      fullName: fullName,
      requestedRole: requestedRole,
      phone: phone,
    );
    if (result.sessionEstablished) {
      await refresh();
    }
    return result;
  }

  /// Re-sends email confirmation instructions to [email].
  Future<void> resendEmailVerification({required String email}) =>
      ref.read(authRepositoryProvider).resendEmailVerification(email: email);

  /// Sends password recovery instructions to [email].
  Future<void> sendPasswordResetEmail({required String email}) =>
      ref.read(authRepositoryProvider).sendPasswordResetEmail(email: email);

  /// Updates user-editable profile details and refreshes [state].
  Future<AppUser> updateProfileSetup({
    required String fullName,
    String? phone,
  }) async {
    final updated = await ref.read(authRepositoryProvider).updateProfileSetup(
          fullName: fullName,
          phone: phone,
        );
    state = updated;
    return updated;
  }

  /// Saves an initial parent address for an active `parent` account.
  Future<void> saveInitialParentAddress(ParentAddressInput input) =>
      ref.read(authRepositoryProvider).saveInitialParentAddress(input);

  /// Switches `profiles.active_user_role` and updates [state].
  Future<AppUser> switchActiveRole(UserRole role) async {
    final updated = await ref.read(authRepositoryProvider).switchActiveRole(
          role,
        );
    state = updated;
    return updated;
  }

  /// Signs out and clears [state].
  Future<void> signOut() async {
    await ref.read(authRepositoryProvider).signOut();
    state = null;
  }
}

/// Provides the current hydrated [AppUser], or `null` when unauthenticated.
final currentAppUserProvider =
    NotifierProvider<CurrentAppUserNotifier, AppUser?>(
  CurrentAppUserNotifier.new,
);
