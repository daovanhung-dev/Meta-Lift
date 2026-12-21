import 'package:dio/dio.dart';

import 'package:metalift_mobile/core/constants/api_constants.dart';
import 'package:metalift_mobile/core/network/trace_id_generator.dart';
import 'package:metalift_mobile/core/storage/token_storage.dart';

/// Bổ sung các HTTP header chuẩn trước khi Dio gửi request đến server.
class RequestHeadersInterceptor extends Interceptor {
  /// Nhận kho token và bộ sinh ID để chuẩn hóa header cho mỗi request.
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

  /// Chạy trước mỗi request và chuyển request đã đủ header sang Dio.
  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    _attachRequestHeaders(options);
    _configureContentType(options);
    await _attachAccessToken(options);
    handler.next(options);
  }

  /// Thêm Accept, Trace ID và Idempotency Key nếu nơi gọi chưa truyền.
  void _attachRequestHeaders(RequestOptions options) {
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
  }

  /// Chọn định dạng body phù hợp với JSON, multipart hoặc request không có body.
  void _configureContentType(RequestOptions options) {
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
  }

  /// Đọc Access Token và gắn Bearer token khi request cần xác thực.
  Future<void> _attachAccessToken(RequestOptions options) async {
    if (!options.headers.containsKey(ApiConstants.authorizationHeader)) {
      final accessToken = await _tokenStorage.readAccessToken();
      if (accessToken != null && accessToken.isNotEmpty) {
        options.headers[ApiConstants.authorizationHeader] =
            '${ApiConstants.bearerPrefix}$accessToken';
      }
    }
  }
}
