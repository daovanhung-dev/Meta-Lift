/// Mã kết quả nghiệp vụ theo tài liệu docs/lists/core/business_codes.md.
abstract final class BusinessCodes {
  // Nhóm kết quả thành công.
  static const String success = 'ML-COM-000';
  static const String created = 'ML-COM-001';
  static const String accepted = 'ML-COM-002';

  // Nhóm lỗi định dạng request và dữ liệu đầu vào.
  static const String malformedRequest = 'ML-REQ-001';
  static const String requiredFieldMissing = 'ML-REQ-002';
  static const String invalidField = 'ML-REQ-003';
  static const String invalidQueryOrPath = 'ML-REQ-004';
  static const String unsupportedMediaType = 'ML-REQ-005';
  static const String contentTooLarge = 'ML-REQ-006';
  static const String idempotencyConflict = 'ML-REQ-007';
  static const String rateLimited = 'ML-REQ-008';
  static const String missingIdempotencyKey = 'ML-REQ-009';
  static const String methodNotAllowed = 'ML-REQ-010';
  static const String notAcceptable = 'ML-REQ-011';
  static const String requestTimeout = 'ML-REQ-012';

  // Nhóm lỗi xác thực phiên và phân quyền.
  static const String authenticationRequired = 'ML-AUTH-001';
  static const String invalidCredentials = 'ML-AUTH-002';
  static const String sessionRevoked = 'ML-AUTH-003';
  static const String permissionDenied = 'ML-AUTH-004';
  static const String scopeDenied = 'ML-AUTH-005';

  // Nhóm lỗi truy cập và cập nhật tài nguyên nghiệp vụ.
  static const String resourceNotFound = 'ML-RESOURCE-001';
  static const String resourceAlreadyExists = 'ML-RESOURCE-002';
  static const String invalidResourceState = 'ML-RESOURCE-003';
  static const String versionConflict = 'ML-RESOURCE-004';

  // Nhóm lỗi hệ thống, dịch vụ phụ thuộc và kết nối của client.
  static const String systemError = 'ML-SYS-001';
  static const String systemUnavailable = 'ML-SYS-002';
  static const String badGateway = 'ML-SYS-003';
  static const String gatewayTimeout = 'ML-SYS-004';

  static const String clientNetworkError = 'ML-CLIENT-NETWORK';
}
