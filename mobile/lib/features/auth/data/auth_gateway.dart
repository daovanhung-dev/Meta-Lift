import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Kiểu kết quả chung khi người dùng gửi yêu cầu đăng nhập.
sealed class LoginSubmissionResult {
  const LoginSubmissionResult();
}

/// Kết quả tạm thời khi backend chưa cung cấp API đăng nhập.
class LoginPendingIntegration extends LoginSubmissionResult {
  const LoginPendingIntegration({required this.message});

  final String message;
}

/// Kết quả lỗi đăng nhập chứa thông báo phù hợp để hiển thị trên UI.
class LoginFailure extends LoginSubmissionResult {
  const LoginFailure({required this.message, this.traceId});

  final String message;
  final String? traceId;
}

/// Hợp đồng đăng nhập để controller có thể làm việc với service xác thực.
abstract interface class AuthGateway {
  /// Nhận tài khoản và mật khẩu rồi trả kết quả đăng nhập cho controller.
  Future<LoginSubmissionResult> signIn({
    required String identifier,
    required String password,
  });
}

/// Gateway tạm thời trong giai đoạn chờ API xác thực chung của backend.
class PendingAuthGateway implements AuthGateway {
  const PendingAuthGateway();

  /// Trả trạng thái đang chờ tích hợp vì API login chưa có contract hoàn chỉnh.
  @override
  Future<LoginSubmissionResult> signIn({
    required String identifier,
    required String password,
  }) async {
    return const LoginPendingIntegration(
      message: 'Dữ liệu hợp lệ. API đăng nhập chung hiện chưa được triển khai trên Backend; bạn có thể kiểm tra kết nối tại màn hình Trạng thái hệ thống.',
    );
  }
}

/// Cung cấp gateway cho controller; sẽ kết nối API và TokenService khi có contract.
final authGatewayProvider = Provider<AuthGateway>((ref) {
  return const PendingAuthGateway();
});
