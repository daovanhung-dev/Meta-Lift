import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:metalift_mobile/features/auth/data/auth_gateway.dart';
import 'package:metalift_mobile/features/auth/data/login_model.dart';

/// Trạng thái giao diện đăng nhập, gồm tiến trình gửi form và thông báo.
class LoginState {
  const LoginState({
    this.isSubmitting = false,
    this.obscurePassword = true,
    this.isAuthenticated = false,
    this.feedbackMessage,
    this.isError = false,
    this.traceId,
  });

  // Riverpod thông báo cho View khi ViewModel gán một LoginState mới.
  final bool isSubmitting;
  final bool obscurePassword;
  // Chỉ chuyển thành true khi backend trả thành công và token đã lưu xong.
  final bool isAuthenticated;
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
      isAuthenticated: state.isAuthenticated,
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
      isAuthenticated: state.isAuthenticated,
    );
  }

  /// Gửi thông tin đăng nhập qua gateway và cập nhật kết quả trên UI.
  Future<void> submit(LoginRequest request) async {
    // Bước 1. Tránh gửi hai request đăng nhập cùng lúc.
    if (state.isSubmitting || state.isAuthenticated) {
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
      final result = await gateway.signIn(request);
      if (!ref.mounted) {
        return;
      }

      // Bước 4. Tạo state mới theo kết quả. isSubmitting mặc định là false.
      switch (result) {
        case LoginSuccess(:final message, :final traceId):
          state = LoginState(
            isAuthenticated: true,
            feedbackMessage: message,
            traceId: traceId,
          );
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

  /// Kết thúc phiên cục bộ rồi trả màn hình về trạng thái đăng nhập.
  Future<void> signOutLocally() async {
    if (!state.isAuthenticated || state.isSubmitting) {
      return;
    }

    state = const LoginState(isAuthenticated: true, isSubmitting: true);
    try {
      // Xóa token đang lưu trên thiết bị trước khi hiện lại form đăng nhập.
      await ref.read(authGatewayProvider).signOutLocally();
      if (ref.mounted) {
        state = const LoginState();
      }
    } catch (_) {
      // Nếu xóa phiên thất bại, giữ màn hình phiên hiện tại để có thể thử lại.
      if (ref.mounted) {
        state = const LoginState(
          isAuthenticated: true,
          isError: true,
          feedbackMessage:
              'Không thể xóa phiên trên thiết bị. Vui lòng thử lại.',
        );
      }
    }
  }
}

/// Riverpod cung cấp ViewModel và state đăng nhập cho màn hình.
final loginViewModelProvider = NotifierProvider<LoginViewModel, LoginState>(
  LoginViewModel.new,
);
