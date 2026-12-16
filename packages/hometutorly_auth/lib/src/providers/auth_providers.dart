import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hometutorly_api/hometutorly_api.dart';

import '../repositories/auth_repository.dart';

/// Provides the initialized [SupabaseClient].
///
/// Must be overridden in `ProviderScope` or only read after
/// [SupabaseInitializer.initialize] has completed.
final supabaseClientProvider = Provider<SupabaseClient>(
  (ref) => Supabase.instance.client,
);

/// Provides the [AuthRepository] used across the application.
final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => SupabaseAuthRepository(ref.watch(supabaseClientProvider)),
);

/// Emits authentication state changes from [AuthRepository].
final authStateChangesProvider = StreamProvider<AuthState>(
  (ref) => ref.watch(authRepositoryProvider).onAuthStateChange,
);
