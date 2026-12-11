import 'package:dio/dio.dart';

import 'package:metalift_mobile/core/constants/api_constants.dart';
import 'package:metalift_mobile/core/network/trace_id_generator.dart';
import 'package:metalift_mobile/core/storage/token_storage.dart';

/// Attaches standard Meta Lift headers (`Accept`, `X-Trace-Id`, `Authorization`, `Idempotency-Key`).
class RequestHeadersInterceptor extends Interceptor {
  RequestHeadersInterceptor({
    required this._tokenStorage,
    TraceIdGenerator? traceIdGenerator,
  }) : _traceIdGenerator = traceIdGenerator ?? const TraceIdGenerator();

  static const Set<String> _idempotentWriteMethods = <String>{
    'POST',
    'PUT',
    'PATCH',
  };

  final TokenStorage _tokenStorage;
  final TraceIdGenerator _traceIdGenerator;

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    options.headers.putIfAbsent(
      ApiConstants.acceptHeader,
      () => ApiConstants.acceptJsonValue,
    );

    final existingTraceId = options.headers[ApiConstants.traceIdHeader];
    if (existingTraceId == null || existingTraceId.toString().trim().isEmpty) {
      options.headers[ApiConstants.traceIdHeader] = _traceIdGenerator
          .nextTraceId();
    }

    final method = options.method.toUpperCase();
    if (_idempotentWriteMethods.contains(method)) {
      final existingKey = options.headers[ApiConstants.idempotencyKeyHeader];
      if (existingKey == null || existingKey.toString().trim().isEmpty) {
        options.headers[ApiConstants.idempotencyKeyHeader] = _traceIdGenerator
            .nextIdempotencyKey();
      }
    }

    if (options.data == null) {
      options.headers.remove(ApiConstants.contentTypeHeader);
      options.headers.remove(Headers.contentTypeHeader);
      options.contentType = null;
    } else if (options.data is! FormData) {
      if (options.contentType == null ||
          options.contentType == Headers.jsonContentType) {
        options.contentType = ApiConstants.contentTypeJsonValue;
      }
    }

    if (!options.headers.containsKey(ApiConstants.authorizationHeader)) {
      final accessToken = await _tokenStorage.readAccessToken();
      if (accessToken != null && accessToken.isNotEmpty) {
        options.headers[ApiConstants.authorizationHeader] =
            '${ApiConstants.bearerPrefix}$accessToken';
      }
    }

    handler.next(options);
  }
}
