import 'package:dio/dio.dart';
import 'package:hometutorly_core/hometutorly_core.dart';

/// Factory for configuring [Dio] HTTP clients with standard timeouts and
/// structured logging.
abstract final class DioClientFactory {
  /// Creates a configured [Dio] instance from [config].
  static Dio create({
    required EnvConfig config,
    AppLogger? logger,
    Duration connectTimeout = const Duration(seconds: 15),
    Duration receiveTimeout = const Duration(seconds: 20),
  }) {
    final dio = Dio(
      BaseOptions(
        baseUrl: config.apiBaseUrl,
        connectTimeout: connectTimeout,
        receiveTimeout: receiveTimeout,
        headers: const <String, Object?>{
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
      ),
    );

    if (config.enableLogging && logger != null) {
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            logger.debug('HTTP ${options.method} ${options.uri}');
            handler.next(options);
          },
          onError: (error, handler) {
            logger.error(
              'HTTP error ${error.response?.statusCode ?? ''} ${error.requestOptions.uri}',
              error,
              error.stackTrace,
            );
            handler.next(error);
          },
        ),
      );
    }

    return dio;
  }
}
