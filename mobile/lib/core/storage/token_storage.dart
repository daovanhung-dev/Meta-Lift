<<<<<<< HEAD
import 'dart:convert';

=======
>>>>>>> 44f67b6 (feat(mobile): build app codebase)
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

<<<<<<< HEAD
  // Lưu cả cặp token trong cùng một giá trị để tránh lưu dở một nửa phiên.
  static const String _sessionKey = 'metalift.auth.session';
  // Các khóa từ phiên bản app trước vẫn được đọc khi chưa có session mới.
  static const String _legacyAccessTokenKey = 'metalift.auth.access_token';
  static const String _legacyRefreshTokenKey = 'metalift.auth.refresh_token';
=======
  static const String _accessTokenKey = 'metalift.auth.access_token';
  static const String _refreshTokenKey = 'metalift.auth.refresh_token';
>>>>>>> 44f67b6 (feat(mobile): build app codebase)

  final FlutterSecureStorage _storage;

  /// Đọc Access Token từ khóa lưu trữ bảo mật.
  @override
  Future<String?> readAccessToken() {
<<<<<<< HEAD
    return _readToken('accessToken', _legacyAccessTokenKey);
=======
    return _storage.read(key: _accessTokenKey);
>>>>>>> 44f67b6 (feat(mobile): build app codebase)
  }

  /// Đọc Refresh Token từ khóa lưu trữ bảo mật.
  @override
  Future<String?> readRefreshToken() {
<<<<<<< HEAD
    return _readToken('refreshToken', _legacyRefreshTokenKey);
  }

  /// Đọc token từ session đã lưu. Dùng khóa cũ nếu app chưa lưu theo format mới.
  Future<String?> _readToken(String field, String legacyKey) async {
    final session = await _storage.read(key: _sessionKey);
    if (session == null) {
      return _storage.read(key: legacyKey);
    }
    final Object? json = jsonDecode(session);
    if (json is! Map<String, dynamic>) {
      throw const FormatException('Dữ liệu phiên đăng nhập không hợp lệ.');
    }
    final value = json[field];
    return value is String ? value : null;
=======
    return _storage.read(key: _refreshTokenKey);
>>>>>>> 44f67b6 (feat(mobile): build app codebase)
  }

  /// Ghi các token của phiên vào secure storage để dùng cho những request sau.
  @override
  Future<void> saveTokens({
    required String accessToken,
    String? refreshToken,
  }) async {
<<<<<<< HEAD
    // Khi chỉ cấp lại Access Token thì giữ Refresh Token trước đó.
    final currentRefreshToken = refreshToken ?? await readRefreshToken();
    final session = <String, Object?>{
      'accessToken': accessToken,
      'refreshToken': currentRefreshToken,
    };
    // Một lần ghi chứa đầy đủ phiên mới. Mật khẩu không nằm trong dữ liệu lưu.
    await _storage.write(key: _sessionKey, value: jsonEncode(session));
=======
    await _storage.write(key: _accessTokenKey, value: accessToken);
    if (refreshToken != null) {
      await _storage.write(key: _refreshTokenKey, value: refreshToken);
    }
>>>>>>> 44f67b6 (feat(mobile): build app codebase)
  }

  /// Xóa Access Token và Refresh Token khỏi secure storage.
  @override
  Future<void> clearTokens() async {
<<<<<<< HEAD
    // Xóa các khóa cũ trước để tránh đọc nhầm token cũ sau khi xóa session.
    await _storage.delete(key: _legacyAccessTokenKey);
    await _storage.delete(key: _legacyRefreshTokenKey);
    await _storage.delete(key: _sessionKey);
=======
    await _storage.delete(key: _accessTokenKey);
    await _storage.delete(key: _refreshTokenKey);
>>>>>>> 44f67b6 (feat(mobile): build app codebase)
  }
}

/// Cung cấp kho token dùng chung cho interceptor và TokenService.
final tokenStorageProvider = Provider<TokenStorage>((ref) {
  return SecureTokenStorage();
});
