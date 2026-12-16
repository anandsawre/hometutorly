/// Base exception type for Home Tutorly domain and infrastructure errors.
abstract class AppException implements Exception {
  /// Creates an [AppException] with a human-readable [message].
  const AppException(this.message, {this.cause, this.stackTrace});

  /// Human-readable description of the error.
  final String message;

  /// Optional underlying error object.
  final Object? cause;

  /// Optional stack trace captured when the error occurred.
  final StackTrace? stackTrace;

  @override
  String toString() => '$runtimeType: $message';
}

/// Thrown when required environment or application configuration is missing
/// or invalid.
class ConfigurationException extends AppException {
  /// Creates a [ConfigurationException].
  const ConfigurationException(super.message, {super.cause, super.stackTrace});
}

/// Thrown when a network or API call fails.
class NetworkException extends AppException {
  /// Creates a [NetworkException] with an optional HTTP [statusCode].
  const NetworkException(
    super.message, {
    this.statusCode,
    super.cause,
    super.stackTrace,
  });

  /// Optional HTTP status code associated with the failure.
  final int? statusCode;
}

/// Thrown when authentication or authorization fails.
class AuthException extends AppException {
  /// Creates an [AuthException].
  const AuthException(super.message, {super.cause, super.stackTrace});
}
