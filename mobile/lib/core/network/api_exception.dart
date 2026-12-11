import 'package:metalift_mobile/core/constants/business_codes.dart';
import 'package:metalift_mobile/core/network/api_response.dart';

/// Normalized exception raised for failed HTTP requests or unsuccessful API envelopes.
class ApiException implements Exception {
  const ApiException({
    required this.businessCode,
    required this.message,
    this.statusCode,
    this.traceId,
    this.errors = const <ApiErrorDetail>[],
    this.retryAfterSeconds,
  });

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

  bool get isUnauthorized => statusCode == 401;

  bool get isForbidden => statusCode == 403;

  bool get isRetryable =>
      statusCode == 408 ||
      statusCode == 429 ||
      statusCode == 502 ||
      statusCode == 503 ||
      statusCode == 504 ||
      businessCode == BusinessCodes.clientNetworkError;

  @override
  String toString() {
    return 'ApiException(statusCode: $statusCode, businessCode: $businessCode, '
        'traceId: $traceId, message: $message)';
  }
}
