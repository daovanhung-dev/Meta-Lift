/// Dữ liệu biểu mẫu tự đăng ký tài khoản khách hàng.
class CustomerRegistrationInput {
  /// Khởi tạo dữ liệu đăng ký đã nhập từ người dùng.
  const CustomerRegistrationInput({
    required this.fullName,
    required this.birthYear,
    required this.phone,
    required this.username,
    required this.password,
  });

  final String fullName;
  final int birthYear;
  final String phone;
  final String username;
  final String password;

  /// Chuyển sang payload JSON đúng hợp đồng API backend.
  Map<String, Object?> toJson() => {
    'fullName': fullName.trim(),
    'birthYear': birthYear,
    'phone': phone.trim(),
    'username': username.trim().toLowerCase(),
    'password': password,
  };
}

/// Kết quả sau khi gửi yêu cầu đăng ký thành công.
class CustomerRegistrationResult {
  /// Khởi tạo kết quả từ phản hồi server.
  const CustomerRegistrationResult({
    required this.registrationId,
    required this.username,
    required this.phone,
    required this.message,
  });

  final String registrationId;
  final String username;
  final String phone;
  final String message;
}
