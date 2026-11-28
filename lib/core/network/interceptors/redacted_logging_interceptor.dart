import 'package:dio/dio.dart';

import '../../utils/app_logger.dart';

/// Interceptor that logs network traffic while guaranteeing that sensitive
/// headers such as Authorization, x-api-key, and bearer tokens are never leaked into logs.
class RedactedLoggingInterceptor extends Interceptor {
  static const Set<String> _sensitiveHeaders = {
    'authorization',
    'x-api-key',
    'api-key',
    'x-goog-api-key',
    'proxy-authorization',
  };

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    final sanitizedHeaders = <String, dynamic>{};
    options.headers.forEach((key, value) {
      if (_sensitiveHeaders.contains(key.toLowerCase())) {
        sanitizedHeaders[key] = '[REDACTED]';
      } else {
        sanitizedHeaders[key] = value;
      }
    });

    AppLogger.debug(
      '--> ${options.method.toUpperCase()} ${options.uri}\nHeaders: $sanitizedHeaders',
      tag: 'DioClient',
    );
    handler.next(options);
  }

  @override
  void onResponse(Response response, ResponseInterceptorHandler handler) {
    AppLogger.debug(
      '<-- ${response.statusCode} ${response.requestOptions.method.toUpperCase()} ${response.requestOptions.uri}',
      tag: 'DioClient',
    );
    handler.next(response);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    AppLogger.warning(
      '<-- ERROR ${err.response?.statusCode ?? 'NO_STATUS'} ${err.requestOptions.method.toUpperCase()} ${err.requestOptions.uri}: ${err.message}',
      tag: 'DioClient',
      error: err.error,
    );
    handler.next(err);
  }
}
