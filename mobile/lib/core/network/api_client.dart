import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:metalift_mobile/core/config/app_config.dart';
import 'package:metalift_mobile/core/constants/api_constants.dart';
import 'package:metalift_mobile/core/constants/business_codes.dart';
import 'package:metalift_mobile/core/logging/app_logger.dart';
import 'package:metalift_mobile/core/network/api_exception.dart';
import 'package:metalift_mobile/core/network/api_response.dart';
import 'package:metalift_mobile/core/network/interceptors/request_headers_interceptor.dart';
import 'package:metalift_mobile/core/storage/token_storage.dart';

/// Shared HTTP client enforcing the Meta Lift request and response contracts.
class ApiClient {
  ApiClient({required this._dio, required this._logger});

  final Dio _dio;
  final AppLogger _logger;

  Future<ApiEnvelope<T>> get<T>(
    String path, {
    Map<String, Object?>? queryParameters,
    T Function(Object? rawData)? dataParser,
    Options? options,
    CancelToken? cancelToken,
  }) {
    return _send<T>(
      method: 'GET',
      path: path,
      queryParameters: queryParameters,
      dataParser: dataParser,
      options: options,
      cancelToken: cancelToken,
    );
  }

  Future<ApiEnvelope<T>> post<T>(
    String path, {
    Object? data,
    Map<String, Object?>? queryParameters,
    T Function(Object? rawData)? dataParser,
    Options? options,
    CancelToken? cancelToken,
  }) {
    return _send<T>(
      method: 'POST',
      path: path,
      data: data,
      queryParameters: queryParameters,
      dataParser: dataParser,
      options: options,
      cancelToken: cancelToken,
    );
  }

  Future<ApiEnvelope<T>> put<T>(
    String path, {
    Object? data,
    Map<String, Object?>? queryParameters,
    T Function(Object? rawData)? dataParser,
    Options? options,
    CancelToken? cancelToken,
  }) {
    return _send<T>(
      method: 'PUT',
      path: path,
      data: data,
      queryParameters: queryParameters,
      dataParser: dataParser,
      options: options,
      cancelToken: cancelToken,
    );
  }

  Future<ApiEnvelope<T>> patch<T>(
    String path, {
    Object? data,
    Map<String, Object?>? queryParameters,
    T Function(Object? rawData)? dataParser,
    Options? options,
    CancelToken? cancelToken,
  }) {
    return _send<T>(
      method: 'PATCH',
      path: path,
      data: data,
      queryParameters: queryParameters,
      dataParser: dataParser,
      options: options,
      cancelToken: cancelToken,
    );
  }

  Future<ApiEnvelope<T>> delete<T>(
    String path, {
    Map<String, Object?>? queryParameters,
    T Function(Object? rawData)? dataParser,
    Options? options,
    CancelToken? cancelToken,
  }) {
    return _send<T>(
      method: 'DELETE',
      path: path,
      queryParameters: queryParameters,
      dataParser: dataParser,
      options: options,
      cancelToken: cancelToken,
    );
  }

  Future<ApiEnvelope<T>> uploadMultipart<T>(
    String path, {
    required FormData formData,
    T Function(Object? rawData)? dataParser,
    Options? options,
    CancelToken? cancelToken,
  }) {
    return _send<T>(
      method: 'POST',
      path: path,
      data: formData,
      dataParser: dataParser,
      options: options,
      cancelToken: cancelToken,
    );
  }

  Future<ApiEnvelope<T>> _send<T>({
    required String method,
    required String path,
    Object? data,
    Map<String, Object?>? queryParameters,
    T Function(Object? rawData)? dataParser,
    Options? options,
    CancelToken? cancelToken,
  }) async {
    final requestOptions = (options ?? Options()).copyWith(method: method);
    try {
      final response = await _dio.request<Object?>(
        path,
        data: data,
        queryParameters: queryParameters,
        options: requestOptions,
        cancelToken: cancelToken,
      );
      return _parseSuccessResponse<T>(response, dataParser);
    } on DioException catch (error) {
      throw _mapDioException(error);
    }
  }

  ApiEnvelope<T> _parseSuccessResponse<T>(
    Response<Object?> response,
    T Function(Object? rawData)? dataParser,
  ) {
    final body = response.data;
    if (body is! Map<String, dynamic>) {
      throw ApiException(
        statusCode: response.statusCode,
        businessCode: BusinessCodes.systemError,
        message: 'Phản hồi từ máy chủ không đúng định dạng.',
        traceId: response.headers.value(ApiConstants.traceIdHeader),
      );
    }

    final envelope = ApiEnvelope<T>.fromJson(body, dataParser);
    if (!envelope.success) {
      throw ApiException(
        statusCode: response.statusCode,
        businessCode: envelope.businessCode.isEmpty
            ? BusinessCodes.systemError
            : envelope.businessCode,
        message: envelope.message.isEmpty
            ? 'Yêu cầu không thể hoàn tất.'
            : envelope.message,
        traceId: envelope.traceId.isEmpty
            ? response.headers.value(ApiConstants.traceIdHeader)
            : envelope.traceId,
        errors: envelope.errors,
        retryAfterSeconds: _parseRetryAfter(response.headers),
      );
    }
    return envelope;
  }

  ApiException _mapDioException(DioException error) {
    final response = error.response;
    final headerTraceId =
        response?.headers.value(ApiConstants.traceIdHeader) ??
        error.requestOptions.headers[ApiConstants.traceIdHeader]?.toString();

    if (response != null && response.data is Map<String, dynamic>) {
      final envelope = ApiEnvelope<Object?>.fromJson(
        response.data as Map<String, dynamic>,
        null,
      );
      final exception = ApiException.fromEnvelope(
        envelope,
        statusCode: response.statusCode,
        retryAfterSeconds: _parseRetryAfter(response.headers),
      );
      _logger.warning(
        'API request failed (${error.requestOptions.method} ${error.requestOptions.path})',
        traceId: exception.traceId ?? headerTraceId,
        context: <String, Object?>{
          'statusCode': exception.statusCode,
          'businessCode': exception.businessCode,
        },
      );
      return exception;
    }

    final isTimeout =
        error.type == DioExceptionType.connectionTimeout ||
        error.type == DioExceptionType.sendTimeout ||
        error.type == DioExceptionType.receiveTimeout;

    _logger.error(
      'Network error (${error.requestOptions.method} ${error.requestOptions.path})',
      traceId: headerTraceId,
      error: error.type.name,
    );

    return ApiException(
      statusCode: response?.statusCode,
      businessCode: isTimeout
          ? BusinessCodes.gatewayTimeout
          : BusinessCodes.clientNetworkError,
      message: isTimeout
          ? 'Kết nối tới máy chủ bị quá thời gian chờ.'
          : 'Không thể kết nối tới máy chủ. Vui lòng kiểm tra mạng.',
      traceId: headerTraceId,
    );
  }

  int? _parseRetryAfter(Headers headers) {
    final raw = headers.value(ApiConstants.retryAfterHeader);
    if (raw == null) {
      return null;
    }
    return int.tryParse(raw.trim());
  }
}

final dioProvider = Provider<Dio>((ref) {
  final config = ref.watch(appConfigProvider);
  final tokenStorage = ref.watch(tokenStorageProvider);

  final dio = Dio(
    BaseOptions(
      baseUrl: config.apiBaseUrl.toString(),
      connectTimeout: config.connectTimeout,
      receiveTimeout: config.receiveTimeout,
      responseType: ResponseType.json,
    ),
  );

  dio.interceptors.add(RequestHeadersInterceptor(tokenStorage: tokenStorage));
  return dio;
});

final apiClientProvider = Provider<ApiClient>((ref) {
  return ApiClient(
    dio: ref.watch(dioProvider),
    logger: ref.watch(appLoggerProvider),
  );
});
