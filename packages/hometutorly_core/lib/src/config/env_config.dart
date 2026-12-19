import 'package:meta/meta.dart';

import '../errors/app_exception.dart';
import 'app_environment.dart';

/// Validated runtime configuration for a Home Tutorly application.
///
/// Secrets such as Supabase `service_role` keys must never be placed here.
@immutable
class EnvConfig {
  /// Creates an [EnvConfig] instance.
  const EnvConfig({
    required this.environment,
    required this.supabaseUrl,
    required this.supabaseAnonKey,
    this.apiBaseUrl = '',
    this.enableLogging = true,
  });

  /// Loads configuration from compile-time `--dart-define` variables.
  ///
  /// Throws a [ConfigurationException] if required variables are missing or
  /// malformed.
  factory EnvConfig.fromDartDefine() {
    const rawEnv =
        String.fromEnvironment('APP_ENV', defaultValue: 'development');
    const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
    const supabaseAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY');
    const apiBaseUrl = String.fromEnvironment('API_BASE_URL');
    const enableLogging = bool.fromEnvironment(
      'ENABLE_LOGGING',
      defaultValue: true,
    );

    return EnvConfig.validated(
      environment: AppEnvironment.fromString(rawEnv),
      supabaseUrl: supabaseUrl,
      supabaseAnonKey: supabaseAnonKey,
      apiBaseUrl: apiBaseUrl,
      enableLogging: enableLogging,
    );
  }

  /// Creates and validates an [EnvConfig], throwing [ConfigurationException]
  /// if required fields are missing or invalid.
  factory EnvConfig.validated({
    required AppEnvironment environment,
    required String supabaseUrl,
    required String supabaseAnonKey,
    String? apiBaseUrl,
    bool? enableLogging,
  }) {
    final missing = <String>[];
    if (supabaseUrl.trim().isEmpty) {
      missing.add('SUPABASE_URL');
    }
    if (supabaseAnonKey.trim().isEmpty) {
      missing.add('SUPABASE_ANON_KEY');
    }
    if (missing.isNotEmpty) {
      throw ConfigurationException(
        'Missing required environment configuration: ${missing.join(', ')}. '
        'Run from apps/user_app (or apps/admin_app) with '
        '--dart-define-from-file=../../.env.development.json, '
        'or launch via scripts/run_user_app.ps1.',
      );
    }

    final parsedUri = Uri.tryParse(supabaseUrl.trim());
    if (parsedUri == null || !parsedUri.hasScheme || parsedUri.host.isEmpty) {
      throw ConfigurationException(
        'Invalid SUPABASE_URL "$supabaseUrl". Expected a valid HTTP/HTTPS URL.',
      );
    }

    return EnvConfig(
      environment: environment,
      supabaseUrl: supabaseUrl.trim(),
      supabaseAnonKey: supabaseAnonKey.trim(),
      apiBaseUrl: (apiBaseUrl ?? '').trim(),
      enableLogging: enableLogging ?? true,
    );
  }

  /// Active runtime environment.
  final AppEnvironment environment;

  /// Supabase project URL.
  final String supabaseUrl;

  /// Supabase publishable/anon key (safe for client apps when RLS is enabled).
  final String supabaseAnonKey;

  /// Optional custom API base URL.
  final String apiBaseUrl;

  /// Whether verbose application logging is enabled.
  final bool enableLogging;
}
