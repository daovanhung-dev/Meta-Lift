import 'package:dio/dio.dart';
import 'package:metalift_mobile/core/constants/api_constants.dart';
import 'package:metalift_mobile/core/constants/business_codes.dart';
import 'package:metalift_mobile/core/logging/app_logger.dart';
import 'package:metalift_mobile/core/network/api_exception.dart';
import 'package:metalift_mobile/core/network/api_response.dart';

/// Chuẩn hóa dữ liệu server trả về và lỗi mạng thành kiểu dữ liệu của app.
class ApiResponseHandler {
  const ApiResponseHandler(this._logger);

  final AppLogger _logger;

  /// Kiểm tra JSON từ server và chuyển data thành kiểu T mà nơi gọi yêu cầu.
  ApiEnvelope<T> parseSuccessResponse<T>(
    Response<Object?> response,
    T Function(Object? rawData)? dataParser,
  ) {
<<<<<<< HEAD
    // API Meta Lift phải trả một JSON object theo cấu trúc response chung.
=======
>>>>>>> 44f67b6 (feat(mobile): build app codebase)
    final body = response.data;
    if (body is! Map<String, dynamic>) {
      throw ApiException(
        statusCode: response.statusCode,
        businessCode: BusinessCodes.systemError,
        message: 'Phản hồi từ máy chủ không đúng định dạng.',
        traceId: response.headers.value(ApiConstants.traceIdHeader),
      );
    }

<<<<<<< HEAD
    // Chuyển JSON thành đối tượng Dart có kiểu dữ liệu do repository chọn.
    final envelope = ApiEnvelope<T>.fromJson(body, dataParser);

    // HTTP thành công vẫn có thể chứa success=false do quy tắc nghiệp vụ.
=======
    final envelope = ApiEnvelope<T>.fromJson(body, dataParser);
>>>>>>> 44f67b6 (feat(mobile): build app codebase)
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
<<<<<<< HEAD
    // Repository nhận envelope thành công để lấy data và metadata.
=======
>>>>>>> 44f67b6 (feat(mobile): build app codebase)
    return envelope;
  }

  /// Chuyển lỗi HTTP, lỗi kết nối và timeout sang ApiException để UI xử lý.
  ApiException mapDioException(DioException error) {
<<<<<<< HEAD
    // Lấy thông tin request để truy vết khi server trả lỗi hoặc không phản hồi.
=======
>>>>>>> 44f67b6 (feat(mobile): build app codebase)
    final response = error.response;
    final headerTraceId =
        response?.headers.value(ApiConstants.traceIdHeader) ??
        error.requestOptions.headers[ApiConstants.traceIdHeader]?.toString();

<<<<<<< HEAD
    // Nếu server trả JSON lỗi, giữ business code, message và chi tiết lỗi.
=======
>>>>>>> 44f67b6 (feat(mobile): build app codebase)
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

<<<<<<< HEAD
    // Nếu không có envelope lỗi, xác định lỗi timeout hay lỗi kết nối.
=======
>>>>>>> 44f67b6 (feat(mobile): build app codebase)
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

  /// Đọc thời gian chờ thử lại tính bằng giây, nếu server có trả Retry-After.
  int? _parseRetryAfter(Headers headers) {
    final raw = headers.value(ApiConstants.retryAfterHeader);
    if (raw == null) {
      return null;
    }
    return int.tryParse(raw.trim());
  }
}
