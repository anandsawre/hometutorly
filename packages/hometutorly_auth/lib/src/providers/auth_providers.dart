import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hometutorly_api/hometutorly_api.dart';
import 'package:hometutorly_core/hometutorly_core.dart' as core;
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

/// Tracks whether the active session just completed initial role provisioning
/// so the router directs first-time Parents/Teachers straight to onboarding.
class PendingOnboardingRoleNotifier extends Notifier<UserRole?> {
  @override
  UserRole? build() => null;

  /// Records [role] as awaiting initial onboarding navigation.
  void setRole(UserRole? role) {
    if (role == UserRole.parent || role == UserRole.teacher || role == null) {
      state = role;
    }
  }

  /// Clears any pending post-provisioning onboarding target.
  void clear() => state = null;
}

/// Provides the newly provisioned role awaiting first-time onboarding routing.
final pendingOnboardingRoleProvider =
    NotifierProvider<PendingOnboardingRoleNotifier, UserRole?>(
  PendingOnboardingRoleNotifier.new,
);

/// Manages the synchronized [AppUser] state (profile + active roles) for routing.
class CurrentAppUserNotifier extends Notifier<AppUser?> {
  Future<AppUser?>? _inFlightRefresh;
  final Set<String> _attemptedAutoProvisionKeys = <String>{};

  @override
  AppUser? build() {
    ref.listen<AsyncValue<AuthState>>(authStateChangesProvider, (_, next) {
      next.whenData((authState) {
        if (authState.session == null) {
          _attemptedAutoProvisionKeys.clear();
          ref.read(pendingOnboardingRoleProvider.notifier).clear();
          state = null;
        } else {
          // Intentionally fire-and-forget hydration upon auth state change.
          unawaited(refresh());
        }
      });
    });
    return null;
  }

  /// Hydrates [state] from [AuthRepository.fetchCurrentAppUser].
  ///
  /// When an active newly registered user has zero user-app roles yet and
  /// holds a valid non-privileged registration `requested_role` (`parent` or
  /// `teacher`), triggers server-side `enable-user-role` provisioning once per
  /// session.
  Future<AppUser?> refresh() => _refreshInternal(retryAutoProvision: false);

  /// Retries server-side registration role provisioning if needed and reloads
  /// [state].
  Future<AppUser?> retryProvisioningAndRefresh() =>
      _refreshInternal(retryAutoProvision: true);

  Future<AppUser?> _refreshInternal({required bool retryAutoProvision}) async {
    final existing = _inFlightRefresh;
    if (existing != null) {
      final result = await existing;
      if (!retryAutoProvision) {
        return result;
      }
    }

    final future = _performRefresh(retryAutoProvision: retryAutoProvision);
    _inFlightRefresh = future;
    try {
      return await future;
    } finally {
      if (identical(_inFlightRefresh, future)) {
        _inFlightRefresh = null;
      }
    }
  }

  Future<AppUser?> _performRefresh({required bool retryAutoProvision}) async {
    final repo = ref.read(authRepositoryProvider);
    var user = await repo.fetchCurrentAppUser();
    final requestedRole = repo.pendingRegistrationRole;

    if (user != null &&
        user.status == AccountStatus.active &&
        user.userAppRoles.isEmpty &&
        !user.roles.contains(UserRole.admin) &&
        !user.roles.contains(UserRole.superAdmin) &&
        requestedRole != null) {
      final attemptKey = '${user.id}:${requestedRole.name}';
      if (retryAutoProvision ||
          !_attemptedAutoProvisionKeys.contains(attemptKey)) {
        _attemptedAutoProvisionKeys.add(attemptKey);
        try {
          final provision = await repo.provisionUserRole(role: requestedRole);
          final refreshed = await repo.fetchCurrentAppUser();
          if (refreshed != null) {
            user = refreshed;
            if (provision.provisioned &&
                refreshed.userAppRoles.contains(provision.role) &&
                (refreshed.activeUserRole == provision.role ||
                    refreshed.userAppRoles.length == 1)) {
              ref
                  .read(pendingOnboardingRoleProvider.notifier)
                  .setRole(provision.role);
            }
          }
        } on core.AppException {
          // Leave user in OnboardingRequiredScreen so errors can be surfaced and retried safely.
        }
      }
    }

    state = user;
    return user;
  }

  /// Explicitly invokes server-side provisioning for non-privileged [role]
  /// (`parent` or `teacher`) and refreshes [state].
  Future<AppUser?> provisionRole(UserRole role) async {
    if (role != UserRole.parent && role != UserRole.teacher) {
      throw const core.AuthException(
        'Self-service onboarding supports only Parent or Teacher roles.',
      );
    }

    final repo = ref.read(authRepositoryProvider);
    final result = await repo.provisionUserRole(role: role);
    final refreshed = await repo.fetchCurrentAppUser();

    if (refreshed != null &&
        result.provisioned &&
        refreshed.userAppRoles.contains(result.role) &&
        (refreshed.activeUserRole == result.role ||
            refreshed.userAppRoles.length == 1)) {
      ref.read(pendingOnboardingRoleProvider.notifier).setRole(result.role);
    }

    state = refreshed;
    return refreshed;
  }

  /// Clears any pending post-provisioning onboarding route target.
  void clearPendingOnboarding() {
    ref.read(pendingOnboardingRoleProvider.notifier).clear();
  }

  /// Signs in with email/password and hydrates [state].
  Future<AppUser?> signInWithEmailPassword({
    required String email,
    required String password,
  }) async {
    final repo = ref.read(authRepositoryProvider);
    await repo.signInWithEmailPassword(email: email, password: password);
    return retryProvisioningAndRefresh();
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
    return retryProvisioningAndRefresh();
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
      await retryProvisioningAndRefresh();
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
    ref.read(pendingOnboardingRoleProvider.notifier).clear();
    final updated = await ref.read(authRepositoryProvider).switchActiveRole(
          role,
        );
    state = updated;
    return updated;
  }

  /// Signs out and clears [state].
  Future<void> signOut() async {
    _attemptedAutoProvisionKeys.clear();
    ref.read(pendingOnboardingRoleProvider.notifier).clear();
    await ref.read(authRepositoryProvider).signOut();
    state = null;
  }
}

/// Provides the current hydrated [AppUser], or `null` when unauthenticated.
final currentAppUserProvider =
    NotifierProvider<CurrentAppUserNotifier, AppUser?>(
  CurrentAppUserNotifier.new,
);
