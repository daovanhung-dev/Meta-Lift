/// Dữ liệu người dùng nhập để gửi yêu cầu đăng nhập.
class LoginRequest {
  /// Chuẩn hóa tài khoản; giữ nguyên mật khẩu để backend xác thực.
  LoginRequest({required String identifier, required this.password})
    : identifier = identifier.trim();

  final String identifier;
  final String password;

  /// Chuyển model sang JSON body theo thiết kế đăng nhập của mobile.
  /// Tên trường sẽ được đối chiếu với contract xác thực khi tích hợp API.
  Map<String, Object?> toJson() {
    return <String, Object?>{'identifier': identifier, 'password': password};
  }
}

/// Model kết quả đăng nhập mà gateway trả về cho ViewModel.
/// Dữ liệu token từ JSON server được xử lý riêng bởi AuthTokens và TokenService.
sealed class LoginResponse {
  const LoginResponse();
}

/// Backend xác thực thành công và gateway đã lưu cặp token của phiên.
class LoginSuccess extends LoginResponse {
  const LoginSuccess({required this.message, this.traceId});

  final String message;
  final String? traceId;
}

/// Kết quả tạm thời trong lúc backend còn chờ triển khai API đăng nhập.
class LoginPendingIntegration extends LoginResponse {
  const LoginPendingIntegration({required this.message});

  final String message;
}

/// Kết quả lỗi đăng nhập để ViewModel hiển thị thông báo và mã truy vết.
class LoginFailure extends LoginResponse {
  const LoginFailure({required this.message, this.traceId});

  final String message;
  final String? traceId;
}
