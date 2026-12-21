/// Hằng số đường dẫn API và các HTTP header theo chuẩn Meta Lift.
abstract final class ApiConstants {
  // Prefix nghiệp vụ và hai đường dẫn kiểm tra hệ thống.
  static const String apiV1Prefix = '/api/v1';
  static const String healthLivePath = '/health/live';
  static const String healthReadyPath = '/health/ready';

  // Tên và giá trị HTTP header dùng chung cho các request.
  static const String acceptHeader = 'Accept';
  static const String acceptJsonValue = 'application/json';
  static const String contentTypeHeader = 'Content-Type';
  static const String contentTypeJsonValue = 'application/json; charset=utf-8';
  static const String authorizationHeader = 'Authorization';
  static const String bearerPrefix = 'Bearer ';
  static const String traceIdHeader = 'X-Trace-Id';
  static const String idempotencyKeyHeader = 'Idempotency-Key';
  static const String retryAfterHeader = 'Retry-After';
<<<<<<< HEAD

  // Cờ của Dio Options.extra dùng cho các API công khai như đăng nhập.
  static const String skipAuthorizationExtra = 'skipAuthorization';
=======
>>>>>>> 44f67b6 (feat(mobile): build app codebase)
}
