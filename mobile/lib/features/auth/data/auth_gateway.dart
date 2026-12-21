import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:metalift_mobile/core/config/app_config.dart';
import 'package:metalift_mobile/core/constants/api_constants.dart';
import 'package:metalift_mobile/core/network/api_exception.dart';
import 'package:metalift_mobile/core/network/api_service.dart';
import 'package:metalift_mobile/core/storage/token_service.dart';
import 'package:metalift_mobile/features/auth/data/login_model.dart';

/// Repository xác thực: gửi LoginRequest đến API và lưu token của phiên.
class AuthGateway {
  const AuthGateway({
    required this._apiService,
    required this._tokenService,
    required this._loginPath,
  });

  final ApiService _apiService;
  final TokenService _tokenService;
  final String _loginPath;

  /// Gọi API login công khai, tiếp nhận token và trả kết quả cho ViewModel.
  Future<LoginResponse> signIn(LoginRequest request) async {
    // Bước 1. Chờ cấu hình endpoint chính thức trước khi gửi thông tin đăng nhập.
    if (_loginPath.isEmpty) {
      return const LoginPendingIntegration(
        message: 'Dữ liệu hợp lệ. API đăng nhập chung hiện chưa được triển khai trên Backend; bạn có thể kiểm tra kết nối tại màn hình Trạng thái hệ thống.',
      );
    }

    try {
      // Bước 2. Chuyển model thành JSON và gửi POST. Login là API công khai.
      final response = await _apiService.post<Map<String, dynamic>>(
        _loginPath,
        data: request.toJson(),
        options: Options(
          extra: <String, Object?>{ApiConstants.skipAuthorizationExtra: true},
          followRedirects: false,
        ),
      );

      // Bước 3. Kiểm tra đủ hai token và lưu phiên cục bộ trước khi báo thành công.
      await _tokenService.receiveTokens(response);

      // Bước 4. Chuyển kết quả về ViewModel. Token được giữ trong secure storage.
      return LoginSuccess(
        message: response.message.trim().isEmpty
            ? 'Đăng nhập thành công.'
            : response.message,
        traceId: response.traceId,
      );
    } on ApiException catch (error) {
      // Backend có thể từ chối thông tin đăng nhập hoặc trả lỗi kết nối.
      return LoginFailure(message: error.message, traceId: error.traceId);
    } catch (_) {
      // Nếu phản hồi sai định dạng hoặc kho token lỗi, không tạo phiên đăng nhập.
      return const LoginFailure(
        message: 'Không thể hoàn thành đăng nhập. Vui lòng thử lại.',
      );
    }
  }

  /// Kết thúc phiên đăng nhập trên thiết bị. API thu hồi phiên còn chờ contract.
  Future<void> signOutLocally() => _tokenService.clearSession();
}

/// Riverpod cấp repository xác thực cùng các dependency cần thiết cho ViewModel.
final authGatewayProvider = Provider<AuthGateway>((ref) {
  return AuthGateway(
    apiService: ref.watch(apiServiceProvider),
    tokenService: ref.watch(tokenServiceProvider),
    loginPath: ref.watch(appConfigProvider).authLoginPath,
  );
});
