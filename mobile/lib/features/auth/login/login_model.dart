class LoginModel {
  // Hàm khởi tạo đối tượng LoginModel.
  const LoginModel({
    required this.phone,
    required this.password,
    required this.rememberLogin,
  });

  final String phone;
  final String password;
  final bool rememberLogin;

  /// Chuyển dữ liệu Model thành Map.
  /// Có thể sử dụng sau này khi gửi dữ liệu lên API.
  Map<String, dynamic> toJson() {
    return {
      'phone': phone,
      'password': password,
      'remember_login': rememberLogin,
    };
  }
}
