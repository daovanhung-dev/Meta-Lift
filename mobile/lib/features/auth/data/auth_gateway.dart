import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Result returned when attempting to sign in through [AuthGateway].
sealed class LoginSubmissionResult {
  const LoginSubmissionResult();
}

/// Returned when the backend authentication endpoint is not yet available.
class LoginPendingIntegration extends LoginSubmissionResult {
  const LoginPendingIntegration({required this.message});

  final String message;
}

/// Returned when authentication fails with a user-safe message.
class LoginFailure extends LoginSubmissionResult {
  const LoginFailure({required this.message, this.traceId});

  final String message;
  final String? traceId;
}

/// Abstraction for future common authentication API integration.
abstract interface class AuthGateway {
  Future<LoginSubmissionResult> signIn({
    required String identifier,
    required String password,
  });
}

/// Default gateway used until `/api/v1` common authentication APIs exist.
class PendingAuthGateway implements AuthGateway {
  const PendingAuthGateway();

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

final authGatewayProvider = Provider<AuthGateway>((ref) {
  return const PendingAuthGateway();
});
