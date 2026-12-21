import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:metalift_mobile/core/constants/business_codes.dart';
import 'package:metalift_mobile/core/network/api_exception.dart';
import 'package:metalift_mobile/core/network/api_response.dart';
import 'package:metalift_mobile/core/storage/auth_tokens.dart';
import 'package:metalift_mobile/core/storage/token_storage.dart';

/// Điều phối việc tiếp nhận và lưu token của phiên xác thực.
class TokenService {
  /// Nhận kho lưu trữ token dùng chung để các request đọc đúng phiên hiện tại.
  const TokenService(this._storage);

  final TokenStorage _storage;

  /// Nhận response login/refresh, kiểm tra cặp token và lưu vào secure storage.
  /// Dùng cùng một hàm khi backend trả token lần đầu hoặc cấp lại token.
  Future<void> receiveTokens(ApiEnvelope<Map<String, dynamic>> response) async {
<<<<<<< HEAD
    // Bước 1. Chỉ tiếp nhận token khi response xác thực thành công.
=======
>>>>>>> 44f67b6 (feat(mobile): build app codebase)
    if (!response.success) {
      throw ApiException.fromEnvelope(response);
    }

    final data = response.data;
    if (data == null) {
      throw ApiException(
        businessCode: BusinessCodes.badGateway,
        message: 'Phản hồi xác thực thiếu dữ liệu token.',
        traceId: response.traceId,
      );
    }

<<<<<<< HEAD
    // Bước 2. Kiểm tra đủ Access Token và Refresh Token trước khi lưu.
=======
>>>>>>> 44f67b6 (feat(mobile): build app codebase)
    final AuthTokens tokens;
    try {
      tokens = AuthTokens.fromJson(data);
    } on FormatException {
      throw ApiException(
        businessCode: BusinessCodes.badGateway,
        message: 'Phản hồi xác thực thiếu cặp token hợp lệ.',
        traceId: response.traceId,
      );
    }

<<<<<<< HEAD
    // Bước 3. Lưu cặp token để interceptor sử dụng ở những request tiếp theo.
=======
>>>>>>> 44f67b6 (feat(mobile): build app codebase)
    await _storage.saveTokens(
      accessToken: tokens.accessToken,
      refreshToken: tokens.refreshToken,
    );
  }
<<<<<<< HEAD

  /// Xóa token trên thiết bị khi kết thúc phiên cục bộ.
  Future<void> clearSession() => _storage.clearTokens();
=======
>>>>>>> 44f67b6 (feat(mobile): build app codebase)
}

/// Cung cấp TokenService cho repository xác thực khi nhận response từ backend.
final tokenServiceProvider = Provider<TokenService>((ref) {
  return TokenService(ref.watch(tokenStorageProvider));
});
