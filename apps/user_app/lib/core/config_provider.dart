import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hometutorly_core/hometutorly_core.dart';

/// Provides the validated [EnvConfig] for the User App.
final envConfigProvider = Provider<EnvConfig>(
  (ref) => throw UnimplementedError(
    'envConfigProvider must be overridden in ProviderScope.',
  ),
);

/// Provides the root [AppLogger] for the User App.
final appLoggerProvider = Provider<AppLogger>(
  (ref) => AppLogger(
    'UserApp',
    enabled: ref.watch(envConfigProvider).enableLogging,
  ),
);
