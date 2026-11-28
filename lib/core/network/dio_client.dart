import 'package:dio/dio.dart';

import '../errors/app_exception.dart';
import 'interceptors/redacted_logging_interceptor.dart';

/// Centralized HTTP client using Dio.
///
/// Implements standardized timeouts, redacted logging of credentials,
/// and mapping of DioExceptions to typed AppExceptions.
class DioClient {
  final Dio dio;

  DioClient({Dio? dioInstance, String? baseUrl})
    : dio =
          dioInstance ??
          Dio(
            BaseOptions(
              baseUrl: baseUrl ?? '',
              connectTimeout: const Duration(seconds: 30),
              receiveTimeout: const Duration(seconds: 60),
              sendTimeout: const Duration(seconds: 30),
              headers: {
                'Content-Type': 'application/json',
                'Accept': 'application/json',
              },
            ),
          ) {
    dio.interceptors.add(RedactedLoggingInterceptor());
  }

  /// Map DioException into typed AppException.
  AppException mapDioException(DioException error) {
    final statusCode = error.response?.statusCode;
    final responseData = error.response?.data;

    switch (error.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.transformTimeout:
      case DioExceptionType.connectionError:
        return NetworkException(
          'Network connection timed out or failed: ${error.message}',
          code: 'CONNECTION_ERROR',
          details: error.error,
        );
      case DioExceptionType.badResponse:
        if (statusCode == 401 || statusCode == 403) {
          return AuthenticationException(
            'Authentication failed ($statusCode): ${error.message}',
            code: 'AUTH_FAILED',
            details: responseData,
          );
        }
        if (statusCode == 404) {
          return NotFoundException(
            'Resource not found (404): ${error.requestOptions.uri}',
            code: 'NOT_FOUND',
            details: responseData,
          );
        }
        return ServerException(
          'Server returned an error status ($statusCode): ${error.message}',
          statusCode: statusCode,
          code: 'BAD_RESPONSE',
          details: responseData,
        );
      case DioExceptionType.cancel:
        return const NetworkException(
          'Request was cancelled',
          code: 'REQUEST_CANCELLED',
        );
      case DioExceptionType.badCertificate:
        return NetworkException(
          'Certificate validation failed',
          code: 'BAD_CERTIFICATE',
          details: error.error,
        );
      case DioExceptionType.unknown:
        return NetworkException(
          error.message ?? 'An unknown network error occurred',
          code: 'UNKNOWN_NETWORK_ERROR',
          details: error.error,
        );
    }
  }

  Future<Response<T>> get<T>(
    String path, {
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
  }) async {
    try {
      return await dio.get<T>(
        path,
        queryParameters: queryParameters,
        options: options,
        cancelToken: cancelToken,
      );
    } on DioException catch (e) {
      throw mapDioException(e);
    }
  }

  Future<Response<T>> post<T>(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
  }) async {
    try {
      return await dio.post<T>(
        path,
        data: data,
        queryParameters: queryParameters,
        options: options,
        cancelToken: cancelToken,
      );
    } on DioException catch (e) {
      throw mapDioException(e);
    }
  }

  Future<Response<T>> delete<T>(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
  }) async {
    try {
      return await dio.delete<T>(
        path,
        data: data,
        queryParameters: queryParameters,
        options: options,
        cancelToken: cancelToken,
      );
    } on DioException catch (e) {
      throw mapDioException(e);
    }
  }
}
