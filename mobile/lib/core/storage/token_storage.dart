import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Hợp đồng đọc, lưu và xóa token để các lớp sử dụng kho lưu trữ thống nhất.
abstract interface class TokenStorage {
  /// Lấy Access Token của phiên hiện tại; null nếu chưa có.
  Future<String?> readAccessToken();

  /// Lấy Refresh Token khi luồng xác thực cần yêu cầu gia hạn phiên.
  Future<String?> readRefreshToken();

  /// Lưu token mới; nếu không truyền Refresh Token thì giữ giá trị hiện có.
  Future<void> saveTokens({required String accessToken, String? refreshToken});

  /// Xóa cả hai token khi kết thúc phiên đăng nhập.
  Future<void> clearTokens();
}

/// Triển khai kho token bằng FlutterSecureStorage của hệ điều hành.
class SecureTokenStorage implements TokenStorage {
  /// Khởi tạo kho lưu trữ bảo mật, có thể truyền một storage riêng nếu cần.
  SecureTokenStorage({FlutterSecureStorage? storage})
    : _storage = storage ?? const FlutterSecureStorage();

  static const String _accessTokenKey = 'metalift.auth.access_token';
  static const String _refreshTokenKey = 'metalift.auth.refresh_token';

  final FlutterSecureStorage _storage;

  /// Đọc Access Token từ khóa lưu trữ bảo mật.
  @override
  Future<String?> readAccessToken() {
    return _storage.read(key: _accessTokenKey);
  }

  /// Đọc Refresh Token từ khóa lưu trữ bảo mật.
  @override
  Future<String?> readRefreshToken() {
    return _storage.read(key: _refreshTokenKey);
  }

  /// Ghi các token của phiên vào secure storage để dùng cho những request sau.
  @override
  Future<void> saveTokens({
    required String accessToken,
    String? refreshToken,
  }) async {
    // Access Token phục vụ các request cần xác thực.
    await _storage.write(key: _accessTokenKey, value: accessToken);
    // Nếu backend cấp lại Refresh Token, lưu giá trị mới cùng phiên.
    if (refreshToken != null) {
      await _storage.write(key: _refreshTokenKey, value: refreshToken);
    }
  }

  /// Xóa Access Token và Refresh Token khỏi secure storage.
  @override
  Future<void> clearTokens() async {
    // Xóa hai khóa của phiên trước khi kết thúc đăng nhập trên thiết bị.
    await _storage.delete(key: _accessTokenKey);
    await _storage.delete(key: _refreshTokenKey);
  }
}

/// Cung cấp kho token dùng chung cho interceptor và TokenService.
final tokenStorageProvider = Provider<TokenStorage>((ref) {
  return SecureTokenStorage();
});
