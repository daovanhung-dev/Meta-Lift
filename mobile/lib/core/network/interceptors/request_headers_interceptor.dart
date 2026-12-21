import 'package:dio/dio.dart';

import 'package:metalift_mobile/core/constants/api_constants.dart';
import 'package:metalift_mobile/core/storage/token_storage.dart';
import 'package:uuid/uuid.dart';

/// Bổ sung các HTTP header chuẩn trước khi Dio gửi request đến server.
class RequestHeadersInterceptor extends Interceptor {
  /// Nhận kho token để đọc phiên hiện tại và UUID để tạo mã request.
  RequestHeadersInterceptor({required this._tokenStorage, Uuid? uuid})
    : _uuid = uuid ?? const Uuid();

  static const Set<String> _idempotentWriteMethods = <String>{
    'POST',
    'PUT',
    'PATCH',
  };

  final TokenStorage _tokenStorage;
  final Uuid _uuid;

  /// Chạy trước mỗi request và chuyển request đã đủ header sang Dio.
  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    // Báo cho server rằng ứng dụng muốn nhận dữ liệu JSON.
    options.headers.putIfAbsent(
      ApiConstants.acceptHeader,
      () => ApiConstants.acceptJsonValue,
    );

    // Trace ID giúp tìm cùng một request trong log mobile và backend.
    final existingTraceId = options.headers[ApiConstants.traceIdHeader];
    if (existingTraceId == null || existingTraceId.toString().trim().isEmpty) {
      options.headers[ApiConstants.traceIdHeader] = _uuid.v4();
    }

    // Với thao tác ghi, giữ key đã truyền để server nhận diện lần gửi lại.
    final method = options.method.toUpperCase();
    final existingKey = options.headers[ApiConstants.idempotencyKeyHeader];
    if (_idempotentWriteMethods.contains(method) &&
        (existingKey == null || existingKey.toString().trim().isEmpty)) {
      options.headers[ApiConstants.idempotencyKeyHeader] = _uuid.v4();
    }

    // Request không có body thì bỏ Content-Type; FormData để Dio tự thiết lập.
    if (options.data == null) {
      options.headers.remove(ApiConstants.contentTypeHeader);
      options.headers.remove(Headers.contentTypeHeader);
      options.contentType = null;
    } else if (options.data is! FormData &&
        (options.contentType == null ||
            options.contentType == Headers.jsonContentType)) {
      options.contentType = ApiConstants.contentTypeJsonValue;
    }

    // API công khai như login không cần gửi Access Token của phiên trước đó.
    if (options.extra[ApiConstants.skipAuthorizationExtra] == true) {
      options.headers.remove(ApiConstants.authorizationHeader);
    } else if (!options.headers.containsKey(ApiConstants.authorizationHeader)) {
      try {
        final accessToken = await _tokenStorage.readAccessToken();
        if (accessToken != null && accessToken.isNotEmpty) {
          options.headers[ApiConstants.authorizationHeader] =
              '${ApiConstants.bearerPrefix}$accessToken';
        }
      } on Exception catch (error, stackTrace) {
        // Nếu kho token lỗi, kết thúc request bằng lỗi để UI không chờ mãi.
        handler.reject(
          DioException(
            requestOptions: options,
            error: error,
            stackTrace: stackTrace,
          ),
        );
        return;
      }
    }

    // Các header đã sẵn sàng, chuyển request cho Dio tiếp tục gửi đi.
    handler.next(options);
  }
}
