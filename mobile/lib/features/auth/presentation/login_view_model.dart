import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:metalift_mobile/features/auth/data/auth_gateway.dart';

/// Trạng thái giao diện đăng nhập, gồm tiến trình gửi form và thông báo.
class LoginState {
  const LoginState({
    this.isSubmitting = false,
    this.obscurePassword = true,
    this.feedbackMessage,
    this.isError = false,
    this.traceId,
  });

  // Riverpod thông báo cho View khi ViewModel gán một LoginState mới.
  final bool isSubmitting;
  final bool obscurePassword;
  final String? feedbackMessage;
  final bool isError;
  final String? traceId;
}

/// Xử lý form đăng nhập và cập nhật trạng thái để màn hình vẽ lại.
class LoginViewModel extends Notifier<LoginState> {
  /// Khởi tạo trạng thái mặc định khi mở màn hình đăng nhập.
  @override
  LoginState build() => const LoginState();

  /// Đổi trạng thái hiển thị hoặc ẩn mật khẩu.
  void togglePasswordVisibility() {
    // Giữ nguyên tiến trình và thông báo, chỉ đảo trạng thái ẩn mật khẩu.
    state = LoginState(
      isSubmitting: state.isSubmitting,
      obscurePassword: !state.obscurePassword,
      feedbackMessage: state.feedbackMessage,
      isError: state.isError,
      traceId: state.traceId,
    );
  }

  /// Xóa thông báo của lần nhập trước khi người dùng sửa dữ liệu.
  void clearFeedback() {
    if (state.feedbackMessage == null && state.traceId == null) {
      return;
    }
    // Các trường thông báo trở về mặc định, giữ nguyên loading và mật khẩu.
    state = LoginState(
      isSubmitting: state.isSubmitting,
      obscurePassword: state.obscurePassword,
    );
  }

  /// Gửi thông tin đăng nhập qua gateway và cập nhật kết quả trên UI.
  Future<void> submit({
    required String identifier,
    required String password,
  }) async {
    // Bước 1. Tránh gửi hai request đăng nhập cùng lúc.
    if (state.isSubmitting) {
      return;
    }
    // Bước 2. Bật loading và xóa kết quả của lần đăng nhập trước.
    state = LoginState(
      isSubmitting: true,
      obscurePassword: state.obscurePassword,
    );

    try {
      // Bước 3. Chuyển dữ liệu form cho gateway xác thực và chờ kết quả.
      final gateway = ref.read(authGatewayProvider);
      final result = await gateway.signIn(
        identifier: identifier.trim(),
        password: password,
      );
      if (!ref.mounted) {
        return;
      }

      // Bước 4. Tạo state mới theo kết quả. isSubmitting mặc định là false.
      switch (result) {
        case LoginPendingIntegration(:final message):
          state = LoginState(
            obscurePassword: state.obscurePassword,
            feedbackMessage: message,
          );
        case LoginFailure(:final message, :final traceId):
          state = LoginState(
            obscurePassword: state.obscurePassword,
            feedbackMessage: message,
            isError: true,
            traceId: traceId,
          );
      }
    } catch (_) {
      // Lỗi ngoài dự kiến được chuyển thành thông báo để View hiển thị.
      if (ref.mounted) {
        state = LoginState(
          obscurePassword: state.obscurePassword,
          feedbackMessage: 'Không thể xử lý yêu cầu đăng nhập lúc này.',
          isError: true,
        );
      }
    }
  }
}

/// Riverpod cung cấp ViewModel và state đăng nhập cho màn hình.
final loginViewModelProvider = NotifierProvider<LoginViewModel, LoginState>(
  LoginViewModel.new,
);
