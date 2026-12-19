import 'package:flutter/foundation.dart';
import 'package:hometutorly_api/hometutorly_api.dart';
import 'package:hometutorly_core/hometutorly_core.dart' as core;
import 'package:hometutorly_models/hometutorly_models.dart';

/// Outcome emitted after initiating account registration.
@immutable
class SignUpResult {
  /// Creates a [SignUpResult].
  const SignUpResult({
    required this.sessionEstablished,
    this.email,
    this.requestedRole,
  });

  /// Registered email address, if applicable.
  final String? email;

  /// Whether an authenticated session is immediately active (`false` when
  /// email confirmation is required before sign-in).
  final bool sessionEstablished;

  /// Non-privileged role intent requested during registration (`parent` or `teacher`).
  final UserRole? requestedRole;

  /// Whether email/contact confirmation is still pending before session sign-in.
  bool get needsVerification => !sessionEstablished;
}

/// Input payload for creating a Parent's initial address matching
/// `public.parent_addresses`.
@immutable
class ParentAddressInput {
  /// Creates a [ParentAddressInput].
  const ParentAddressInput({
    required this.addressLine1,
    required this.city,
    required this.state,
    required this.postalCode,
    required this.latitude,
    required this.longitude,
    this.label = 'Home',
    this.addressLine2,
    this.isPrimary = true,
  });

  /// Short address label (e.g. `Home`).
  final String label;

  /// Primary street/building line.
  final String addressLine1;

  /// Optional apartment, floor, or landmark line.
  final String? addressLine2;

  /// City name.
  final String city;

  /// State or union territory name.
  final String state;

  /// Postal PIN code.
  final String postalCode;

  /// Latitude in decimal degrees (`-90..90`).
  final double latitude;

  /// Longitude in decimal degrees (`-180..180`).
  final double longitude;

  /// Whether this is the primary address.
  final bool isPrimary;
}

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

  /// Registers a new account using [email], [password], and [fullName].
  ///
  /// Only non-privileged [UserRole.parent] or [UserRole.teacher] may be passed
  /// as [requestedRole]; actual `public.user_roles` provisioning remains
  /// server-enforced.
  Future<SignUpResult> signUpWithEmailPassword({
    required String email,
    required String password,
    required String fullName,
    UserRole? requestedRole,
    String? phone,
  });

  /// Re-sends email confirmation instructions to [email].
  Future<void> resendEmailVerification({required String email});

  /// Sends a password reset email to [email].
  Future<void> sendPasswordResetEmail({required String email});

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

  /// Updates user-editable profile metadata (`full_name` and optional [phone]).
  Future<AppUser> updateProfileSetup({
    required String fullName,
    String? phone,
  });

  /// Saves an initial address into `public.parent_addresses` for an active
  /// `parent` user (ensuring `public.parent_profiles` exists).
  Future<void> saveInitialParentAddress(ParentAddressInput input);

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
  Future<SignUpResult> signUpWithEmailPassword({
    required String email,
    required String password,
    required String fullName,
    UserRole? requestedRole,
    String? phone,
  }) async {
    throw const core.ConfigurationException(
      'Supabase has not been initialized.',
    );
  }

  @override
  Future<void> resendEmailVerification({required String email}) async {
    throw const core.ConfigurationException(
      'Supabase has not been initialized.',
    );
  }

  @override
  Future<void> sendPasswordResetEmail({required String email}) async {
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
  Future<AppUser> updateProfileSetup({
    required String fullName,
    String? phone,
  }) async {
    throw const core.ConfigurationException(
      'Supabase has not been initialized.',
    );
  }

  @override
  Future<void> saveInitialParentAddress(ParentAddressInput input) async {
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
    final normalizedEmail = email.trim();
    final normalizedName = fullName.trim();
    final normalizedPhone = phone?.trim();
    if (normalizedEmail.isEmpty || normalizedName.isEmpty) {
      throw const core.AuthException('Full name and email are required.');
    }

    try {
      final response = await _client.auth.signUp(
        email: normalizedEmail,
        password: password,
        data: <String, Object?>{
          'full_name': normalizedName,
          if (requestedRole != null) 'requested_role': requestedRole.name,
          if (normalizedPhone != null && normalizedPhone.isNotEmpty)
            'phone': normalizedPhone,
        },
      );

      return SignUpResult(
        email: normalizedEmail,
        sessionEstablished: response.session != null,
        requestedRole: requestedRole,
      );
    } on Exception catch (error, stackTrace) {
      throw core.AuthException(
        'Account registration failed. Please verify your details and try again.',
        cause: error,
        stackTrace: stackTrace,
      );
    }
  }

  @override
  Future<void> resendEmailVerification({required String email}) async {
    final normalized = email.trim();
    if (normalized.isEmpty) {
      throw const core.AuthException('Email address is required.');
    }
    try {
      await _client.auth.resend(
        type: OtpType.signup,
        email: normalized,
      );
    } on Exception catch (error, stackTrace) {
      throw core.AuthException(
        'Unable to resend verification email right now.',
        cause: error,
        stackTrace: stackTrace,
      );
    }
  }

  @override
  Future<void> sendPasswordResetEmail({required String email}) async {
    final normalized = email.trim();
    if (normalized.isEmpty) {
      throw const core.AuthException('Email address is required.');
    }
    try {
      await _client.auth.resetPasswordForEmail(normalized);
    } on Exception catch (error, stackTrace) {
      throw core.AuthException(
        'Unable to send password reset instructions right now.',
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
  Future<AppUser> updateProfileSetup({
    required String fullName,
    String? phone,
  }) async {
    final user = _client.auth.currentUser;
    if (user == null) {
      throw const core.AuthException('No authenticated user session.');
    }
    final normalizedName = fullName.trim();
    if (normalizedName.isEmpty) {
      throw const core.AuthException('Full name is required.');
    }

    final payload = <String, Object?>{
      'full_name': normalizedName,
    };
    if (phone != null) {
      final trimmedPhone = phone.trim();
      payload['phone'] = trimmedPhone.isEmpty ? null : trimmedPhone;
    }

    try {
      await _client.from('profiles').update(payload).eq('id', user.id);
      final updated = await fetchCurrentAppUser();
      if (updated == null) {
        throw const core.AuthException(
          'Unable to reload profile after updating setup details.',
        );
      }
      return updated;
    } on core.AuthException {
      rethrow;
    } on Exception catch (error, stackTrace) {
      throw core.AuthException(
        'Failed to save profile details.',
        cause: error,
        stackTrace: stackTrace,
      );
    }
  }

  @override
  Future<void> saveInitialParentAddress(ParentAddressInput input) async {
    final current = await fetchCurrentAppUser();
    if (current == null) {
      throw const core.AuthException('No authenticated user session.');
    }
    if (!current.roles.contains(UserRole.parent)) {
      throw const core.AuthException(
        'Parent role must be provisioned before saving a parent address.',
      );
    }
    if (input.latitude < -90 ||
        input.latitude > 90 ||
        input.longitude < -180 ||
        input.longitude > 180) {
      throw const core.AuthException(
        'Latitude (-90..90) and longitude (-180..180) must be valid coordinates.',
      );
    }

    try {
      await _client
          .from('parent_profiles')
          .upsert({'user_id': current.id}, onConflict: 'user_id');

      await _client.from('parent_addresses').insert({
        'parent_id': current.id,
        'label': input.label.trim().isEmpty ? 'Home' : input.label.trim(),
        'address_line_1': input.addressLine1.trim(),
        'address_line_2':
            input.addressLine2 != null && input.addressLine2!.trim().isNotEmpty
                ? input.addressLine2!.trim()
                : null,
        'city': input.city.trim(),
        'state': input.state.trim(),
        'postal_code': input.postalCode.trim(),
        'latitude': input.latitude,
        'longitude': input.longitude,
        'is_primary': input.isPrimary,
      });
    } on Exception catch (error, stackTrace) {
      throw core.AuthException(
        'Failed to save address under database security policy.',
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
