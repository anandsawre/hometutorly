/// Supported runtime environments for Home Tutorly applications.
enum AppEnvironment {
  /// Local or shared development environment.
  development,

  /// Production environment.
  production;

  /// Parses an environment string (defaults to [development] when empty).
  static AppEnvironment fromString(String value) {
    final normalized = value.trim().toLowerCase();
    return switch (normalized) {
      'production' || 'prod' => AppEnvironment.production,
      'development' || 'dev' || '' => AppEnvironment.development,
      _ => throw ArgumentError.value(
          value,
          'value',
          'Unsupported APP_ENV value. Expected "development" or "production".',
        ),
    };
  }

  /// Whether this environment is production.
  bool get isProduction => this == AppEnvironment.production;

  /// Whether this environment is development.
  bool get isDevelopment => this == AppEnvironment.development;
}
