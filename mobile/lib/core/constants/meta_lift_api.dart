/// Đường dẫn các endpoint hiện đã được triển khai trong backend Meta Lift.
class MetaLiftApi {
  /// Tạo bộ endpoint bất biến dùng chung qua Setting.
  const MetaLiftApi();

  /// Endpoint kiểm tra tiến trình sống của server.
  final String healthLive = '/health/live';

  /// Endpoint kiểm tra server đã sẵn sàng nhận request.
  final String healthReady = '/health/ready';

  /// Endpoint xác thực tài khoản và cấp cặp token.
  final String authLogin = '/api/v1/auth/login';

  /// Endpoint xoay refresh token và cấp cặp token mới.
  final String authRefresh = '/api/v1/auth/refresh';
}
