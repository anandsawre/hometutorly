import 'package:hometutorly_core/hometutorly_core.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Handles safe, environment-driven initialization of [Supabase].
abstract final class SupabaseInitializer {
  static bool _isInitialized = false;

  /// Whether [Supabase.initialize] has completed in this process.
  static bool get isInitialized => _isInitialized;

  /// Initializes [Supabase] using the validated [EnvConfig].
  ///
  /// Only uses [EnvConfig.supabaseUrl] and [EnvConfig.supabaseAnonKey].
  /// Never pass a `service_role` key to client applications.
  static Future<SupabaseClient> initialize(
    EnvConfig config, {
    AppLogger? logger,
  }) async {
    if (_isInitialized) {
      return Supabase.instance.client;
    }

    logger?.info(
      'Initializing Supabase for ${config.environment.name} environment',
    );

    await Supabase.initialize(
      url: config.supabaseUrl,
      publishableKey: config.supabaseAnonKey,
      debug: config.environment.isDevelopment && config.enableLogging,
    );

    _isInitialized = true;
    return Supabase.instance.client;
  }
}
