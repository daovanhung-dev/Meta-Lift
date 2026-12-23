class LoginModel {
  // Hàm khởi tạo đối tượng LoginModel.
  const LoginModel({
    required this.identifier,
    required this.password,
    required this.rememberLogin,
  });

  final String identifier;
  final String password;
  final bool rememberLogin;

  /// Chuyển đúng hai trường API đăng nhập sang JSON.
  Map<String, dynamic> toJson() {
    return {'identifier': identifier, 'password': password};
  }
}
