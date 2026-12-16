import 'dart:developer' as developer;

/// Severity levels for [AppLogger].
enum LogLevel {
  /// Verbose diagnostic information.
  debug,

  /// General operational events.
  info,

  /// Recoverable or unexpected conditions.
  warning,

  /// Failures that require attention.
  error,
}

/// Lightweight structured logger for Home Tutorly applications.
class AppLogger {
  /// Creates an [AppLogger] scoped to [tag].
  const AppLogger(this.tag, {this.enabled = true});

  /// Component or feature name attached to log records.
  final String tag;

  /// Whether log output is enabled.
  final bool enabled;

  /// Logs a debug message.
  void debug(String message) => _log(LogLevel.debug, message);

  /// Logs an informational message.
  void info(String message) => _log(LogLevel.info, message);

  /// Logs a warning message.
  void warning(String message, [Object? error, StackTrace? stackTrace]) =>
      _log(LogLevel.warning, message, error, stackTrace);

  /// Logs an error message with optional [error] and [stackTrace].
  void error(String message, [Object? error, StackTrace? stackTrace]) =>
      _log(LogLevel.error, message, error, stackTrace);

  void _log(
    LogLevel level,
    String message, [
    Object? error,
    StackTrace? stackTrace,
  ]) {
    if (!enabled) return;
    developer.log(
      '[${level.name.toUpperCase()}] $message',
      name: tag,
      error: error,
      stackTrace: stackTrace,
    );
  }
}
