import 'package:flutter_test/flutter_test.dart';
import 'package:hometutorly_core/hometutorly_core.dart';

void main() {
  group('EnvConfig', () {
    test('creates valid development config', () {
      final config = EnvConfig.validated(
        environment: AppEnvironment.development,
        supabaseUrl: 'https://example.supabase.co',
        supabaseAnonKey: 'anon-key-placeholder',
      );

      expect(config.environment.isDevelopment, isTrue);
      expect(config.supabaseUrl, 'https://example.supabase.co');
      expect(config.supabaseAnonKey, 'anon-key-placeholder');
    });

    test('throws ConfigurationException when required values are missing', () {
      expect(
        () => EnvConfig.validated(
          environment: AppEnvironment.production,
          supabaseUrl: '',
          supabaseAnonKey: '',
        ),
        throwsA(
          isA<ConfigurationException>().having(
            (e) => e.message,
            'message',
            contains('.env.development.json'),
          ),
        ),
      );
    });

    test('throws ConfigurationException when SUPABASE_URL is invalid', () {
      expect(
        () => EnvConfig.validated(
          environment: AppEnvironment.development,
          supabaseUrl: 'not-a-valid-url',
          supabaseAnonKey: 'anon-key',
        ),
        throwsA(isA<ConfigurationException>()),
      );
    });
  });
}
