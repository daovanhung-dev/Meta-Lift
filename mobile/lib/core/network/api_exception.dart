import 'package:metalift_mobile/core/constants/business_codes.dart';
import 'package:metalift_mobile/core/network/api_response.dart';

/// Kiểu lỗi chung để repository và UI xử lý các request thất bại.
class ApiException implements Exception {
  const ApiException({
    required this.businessCode,
    required this.message,
    this.statusCode,
    this.traceId,
    this.errors = const <ApiErrorDetail>[],
    this.retryAfterSeconds,
  });

  /// Tạo lỗi từ envelope server trả về kèm HTTP status và thời gian thử lại.
  factory ApiException.fromEnvelope(
    ApiEnvelope<Object?> envelope, {
    int? statusCode,
    int? retryAfterSeconds,
  }) {
    return ApiException(
      statusCode: statusCode,
      businessCode: envelope.businessCode.isEmpty
          ? BusinessCodes.systemError
          : envelope.businessCode,
      message: envelope.message.isEmpty
          ? 'Hệ thống chưa thể xử lý yêu cầu.'
          : envelope.message,
      traceId: envelope.traceId.isEmpty ? null : envelope.traceId,
      errors: envelope.errors,
      retryAfterSeconds: retryAfterSeconds,
    );
  }

  final int? statusCode;
  final String businessCode;
  final String message;
  final String? traceId;
  final List<ApiErrorDetail> errors;
  final int? retryAfterSeconds;

  /// Nhận biết trường hợp phiên hoặc thông tin xác thực không hợp lệ.
  bool get isUnauthorized => statusCode == 401;

  /// Nhận biết trường hợp tài khoản thiếu quyền sử dụng API.
  bool get isForbidden => statusCode == 403;

  /// Nhận biết lỗi tạm thời có thể được xử lý bằng một lần thử lại.
  bool get isRetryable =>
      statusCode == 408 ||
      statusCode == 429 ||
      statusCode == 502 ||
      statusCode == 503 ||
      statusCode == 504 ||
      businessCode == BusinessCodes.clientNetworkError;

  /// Hiển thị thông tin lỗi phục vụ việc đọc log và debug.
  @override
  String toString() {
    return 'ApiException(statusCode: $statusCode, businessCode: $businessCode, '
        'traceId: $traceId, message: $message)';
  }
}
