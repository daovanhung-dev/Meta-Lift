/// Cặp token do dịch vụ xác thực chung trả về sau login hoặc refresh.
class AuthTokens {
  /// Tạo đối tượng chứa Access Token và Refresh Token của một phiên.
  const AuthTokens({required this.accessToken, required this.refreshToken});

  /// Đọc và kiểm tra cả hai token từ JSON `data` của response xác thực.
  factory AuthTokens.fromJson(Map<String, dynamic> json) {
    final accessToken = json['accessToken'];
    final refreshToken = json['refreshToken'];
    if (accessToken is! String || accessToken.trim().isEmpty) {
      throw const FormatException('Response thiếu accessToken hợp lệ.');
    }
    if (refreshToken is! String || refreshToken.trim().isEmpty) {
      throw const FormatException('Response thiếu refreshToken hợp lệ.');
    }
    return AuthTokens(accessToken: accessToken, refreshToken: refreshToken);
  }

  /// Token gửi kèm Authorization khi gọi API cần xác thực.
  final String accessToken;

  /// Token dùng để yêu cầu cấp lại Access Token khi cần gia hạn phiên.
  final String refreshToken;
}
