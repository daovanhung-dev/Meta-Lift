/// Dữ liệu kiểm tra kết nối và trạng thái sẵn sàng của backend.
class HealthCheckResult {
  const HealthCheckResult({
    required this.endpoint,
    required this.status,
    required this.businessCode,
    required this.message,
    required this.traceId,
  });

  // Endpoint được gọi và trạng thái server trả về, ví dụ live hoặc ready.
  final String endpoint;
  final String status;

  // Mã nghiệp vụ, thông báo và mã truy vết để hiển thị hoặc debug.
  final String businessCode;
  final String message;
  final String traceId;
}
