import 'package:flutter/foundation.dart';
import 'package:hometutorly_core/hometutorly_core.dart';

/// Registers global Flutter and platform error handlers for the Admin App.
abstract final class AppErrorHandler {
  /// Installs [FlutterError.onError] and [PlatformDispatcher.instance.onError].
  static void install({required AppLogger logger}) {
    FlutterError.onError = (details) {
      logger.error(
        'Unhandled Flutter error: ${details.exceptionAsString()}',
        details.exception,
        details.stack,
      );
      FlutterError.presentError(details);
    };

    PlatformDispatcher.instance.onError = (error, stackTrace) {
      logger.error('Unhandled platform error', error, stackTrace);
      return true;
    };
  }
}
