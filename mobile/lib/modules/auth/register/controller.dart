import 'package:dio/dio.dart';
import 'package:metalift_mobile/modules/auth/login/controller.dart';
import 'package:metalift_mobile/modules/auth/register/model.dart';
import 'package:metalift_mobile/services/metalift_backend/post_guest_registration_api.dart';

/// Điều phối gửi yêu cầu khách hàng tự đăng ký chờ Admin duyệt.
class CustomerRegistrationController {
  /// Khởi tạo controller với API raw từ composition root.
  const CustomerRegistrationController({required this.registrationApi});

  final PostGuestRegistrationApi registrationApi;

  /// Kiểm tra hợp lệ dữ liệu trước khi gửi lên server.
  String? validateInput({
    required String fullName,
    required String birthYearText,
    required String phone,
    required String username,
    required String password,
    required String confirmPassword,
  }) {
    if (fullName.trim().isEmpty) {
      return 'Vui lòng nhập họ và tên.';
    }
    final year = int.tryParse(birthYearText.trim());
    final currentYear = DateTime.now().year;
    if (year == null || year < 1900 || year >= currentYear) {
      return 'Năm sinh cần nằm trong khoảng 1900 đến ${currentYear - 1}.';
    }
    final cleanedPhone = phone.replaceAll(RegExp(r'[\s.-]'), '');
    if (!RegExp(r'^(0[0-9]{9}|\+[1-9][0-9]{7,14})$').hasMatch(cleanedPhone)) {
      return 'Số điện thoại không hợp lệ (ví dụ: 0912345678).';
    }
    final normalizedUser = username.trim().toLowerCase();
    if (!RegExp(r'^[a-z][a-z0-9_.-]{2,99}$').hasMatch(normalizedUser)) {
      return 'Tài khoản bắt đầu bằng chữ cái, dài 3–100 ký tự (chữ, số, ".", "_", "-").';
    }
    if (password.trim().isEmpty || password.length < 12) {
      return 'Mật khẩu cần tối thiểu 12 ký tự.';
    }
    if (password != confirmPassword) {
      return 'Mật khẩu xác nhận chưa khớp.';
    }
    return null;
  }

  /// Gửi yêu cầu đăng ký và xử lý phản hồi envelope an toàn.
  Future<CustomerRegistrationResult> submit(
    CustomerRegistrationInput input,
  ) async {
    try {
      final raw = await registrationApi.call(data: input.toJson());
      final envelope = _asMap(raw);
      if (envelope['success'] != true) {
        throw AuthException(_extractMessage(raw, hasResponse: true));
      }
      final data = _asMap(envelope['data']);
      final message = (envelope['message'] ?? '').toString();
      return CustomerRegistrationResult(
        registrationId: (data['registrationId'] ?? '').toString(),
        username: (data['username'] ?? input.username).toString(),
        phone: (data['phone'] ?? input.phone).toString(),
        message: message.isNotEmpty
            ? message
            : 'Đã gửi yêu cầu đăng ký. Vui lòng chờ Admin duyệt.',
      );
    } on DioException catch (error) {
      throw AuthException(
        _extractMessage(
          error.response?.data,
          hasResponse: error.response != null,
        ),
      );
    }
  }

  Map<String, Object?> _asMap(Object? value) {
    if (value is Map) {
      return {
        for (final entry in value.entries) entry.key.toString(): entry.value,
      };
    }
    throw const AuthException('Phản hồi từ máy chủ không đúng định dạng.');
  }

  String _extractMessage(Object? raw, {required bool hasResponse}) {
    if (!hasResponse) {
      return 'Không kết nối được máy chủ. Vui lòng kiểm tra mạng và thử lại.';
    }
    try {
      final map = _asMap(raw);
      final message = map['message'];
      if (message is String && message.isNotEmpty) return message;
    } on AuthException {
      return 'Dịch vụ đăng ký phản hồi không hợp lệ.';
    }
    return 'Không gửi được yêu cầu đăng ký. Vui lòng thử lại.';
  }
}
