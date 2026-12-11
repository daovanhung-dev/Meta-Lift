/// Shared Meta Lift HTTP header names, prefixes, and operational routes.
abstract final class ApiConstants {
  static const String apiV1Prefix = '/api/v1';
  static const String healthLivePath = '/health/live';
  static const String healthReadyPath = '/health/ready';

  static const String acceptHeader = 'Accept';
  static const String acceptJsonValue = 'application/json';
  static const String contentTypeHeader = 'Content-Type';
  static const String contentTypeJsonValue = 'application/json; charset=utf-8';
  static const String authorizationHeader = 'Authorization';
  static const String bearerPrefix = 'Bearer ';
  static const String traceIdHeader = 'X-Trace-Id';
  static const String idempotencyKeyHeader = 'Idempotency-Key';
  static const String retryAfterHeader = 'Retry-After';
}
