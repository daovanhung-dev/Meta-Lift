import 'package:flutter/material.dart';
import 'package:metalift_mobile/features/auth/login/login_model.dart';

/// Controller quản lý logic của màn hình đăng nhập.
class LoginController extends ChangeNotifier {
  final TextEditingController phonenumberController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();

  bool hidePassword = true;
  bool rememberLogin = false;

  /// Lấy dữ liệu hiện tại và đóng gói thành Model.
  LoginModel get loginData {
    return LoginModel(
      phone: phonenumberController.text.trim(),
      password: passwordController.text,
      rememberLogin: rememberLogin,
    );
  }

  /// Thay đổi trạng thái ẩn/hiện mật khẩu.
  void togglePassword() {
    hidePassword = !hidePassword;
    notifyListeners();
  }

  /// Thay đổi trạng thái ghi nhớ đăng nhập.
  void toggleRemember(bool? value) {
    rememberLogin = value ?? false;
    notifyListeners();
  }

  /// Kiểm tra dữ liệu đăng nhập.
  /// Trả về thông báo lỗi nếu dữ liệu không hợp lệ.
  /// Trả về null nếu các trường bắt buộc đã được nhập.
  String? checkLogin() {
    final data = loginData;

    if (data.phone.isEmpty) {
      return 'Vui lòng nhập số điện thoại';
    }
    if (data.password.isEmpty) {
      return 'Vui lòng nhập mật khẩu';
    }
    return null;
  }

  /// Giải phóng tài nguyên khi Controller không còn được sử dụng.
  @override
  void dispose() {
    phonenumberController.dispose();
    passwordController.dispose();

    super.dispose();
  }
}
