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

  final bool isSubmitting;
  final bool obscurePassword;
  final String? feedbackMessage;
  final bool isError;
  final String? traceId;

  /// Tạo trạng thái mới sau khi cập nhật các trường mà UI cần hiển thị.
  LoginState copyWith({
    bool? isSubmitting,
    bool? obscurePassword,
    String? feedbackMessage,
    bool clearFeedback = false,
    bool? isError,
    String? traceId,
    bool clearTraceId = false,
  }) {
    return LoginState(
      isSubmitting: isSubmitting ?? this.isSubmitting,
      obscurePassword: obscurePassword ?? this.obscurePassword,
      feedbackMessage: clearFeedback
          ? null
          : (feedbackMessage ?? this.feedbackMessage),
      isError: isError ?? this.isError,
      traceId: clearTraceId ? null : (traceId ?? this.traceId),
    );
  }
}

/// Xử lý form đăng nhập và cập nhật trạng thái để màn hình vẽ lại.
class LoginController extends Notifier<LoginState> {
  /// Khởi tạo trạng thái mặc định khi mở màn hình đăng nhập.
  @override
  LoginState build() => const LoginState();

  /// Đổi trạng thái hiển thị hoặc ẩn mật khẩu.
  void togglePasswordVisibility() {
    state = state.copyWith(obscurePassword: !state.obscurePassword);
  }

  /// Xóa thông báo của lần nhập trước khi người dùng sửa dữ liệu.
  void clearFeedback() {
    if (state.feedbackMessage != null || state.traceId != null) {
      state = state.copyWith(
        clearFeedback: true,
        clearTraceId: true,
        isError: false,
      );
    }
  }

  /// Gửi thông tin đăng nhập qua gateway và cập nhật kết quả trên UI.
  Future<void> submit({
    required String identifier,
    required String password,
  }) async {
    if (state.isSubmitting) {
      return;
    }
    state = state.copyWith(
      isSubmitting: true,
      clearFeedback: true,
      clearTraceId: true,
      isError: false,
    );

    try {
      final gateway = ref.read(authGatewayProvider);
      final result = await gateway.signIn(
        identifier: identifier.trim(),
        password: password,
      );
      switch (result) {
        case LoginPendingIntegration(:final message):
          state = state.copyWith(
            isSubmitting: false,
            feedbackMessage: message,
            isError: false,
          );
        case LoginFailure(:final message, :final traceId):
          state = state.copyWith(
            isSubmitting: false,
            feedbackMessage: message,
            isError: true,
            traceId: traceId,
          );
      }
    } catch (_) {
      state = state.copyWith(
        isSubmitting: false,
        feedbackMessage: 'Không thể xử lý yêu cầu đăng nhập lúc này.',
        isError: true,
      );
    }
  }
}

/// Cung cấp controller và trạng thái đăng nhập cho màn hình.
final loginControllerProvider = NotifierProvider<LoginController, LoginState>(
  LoginController.new,
);
