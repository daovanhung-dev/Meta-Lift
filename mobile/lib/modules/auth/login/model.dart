import 'package:metalift_mobile/core/query_database/auth.dart';

/// Thông tin tài khoản đã được xử lý từ response đăng nhập.
class AuthUser {
  /// Tạo mô hình người dùng để giao diện hiển thị.
  const AuthUser({
    required this.id,
    required this.displayName,
    required this.role,
  });

  final String id;
  final String displayName;
  final String role;
}

/// Kết quả đăng nhập đã được controller xử lý từ data RAW.
class LoginResult {
  /// Tạo kết quả đăng nhập cho screen.
  const LoginResult({
    this.tokens,
    required this.user,
    this.persistenceWarning = false,
  });

  /// Null on Web because refresh credentials stay in an HttpOnly cookie.
  final TokenPair? tokens;
  final AuthUser user;
  final bool persistenceWarning;
}

/// Dữ liệu form dùng khi đăng nhập.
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
