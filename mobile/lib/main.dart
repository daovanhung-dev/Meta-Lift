import 'package:flutter/material.dart';
import 'package:metalift_mobile/features/admin/dashboard/dashboard_screen.dart';
import 'package:metalift_mobile/features/auth/login/login_screen.dart';
import 'package:metalift_mobile/features/guest/dashboard/guest_dashboard_screen.dart';

void main() {
  // Đảm bảo Flutter khởi tạo đầy đủ trước khi chạy ứng dụng.
  WidgetsFlutterBinding.ensureInitialized();

  // Khởi chạy ứng dụng.
  runApp(const MetaLiftApp());
}

// Widget gốc của toàn bộ ứng dụng.
class MetaLiftApp extends StatelessWidget {
  const MetaLiftApp({super.key});

  @override
  Widget build(BuildContext context) {
    // Chỉ mở trực tiếp dashboard khi chạy bản xem trước giao diện.
    const previewDashboard = bool.fromEnvironment('PREVIEW_ADMIN_DASHBOARD');
    const previewGuest = bool.fromEnvironment('PREVIEW_GUEST_DASHBOARD');
    Widget initialScreen = const LoginScreen();
    if (previewDashboard) {
      initialScreen = const DashboardScreen();
    }
    if (previewGuest) {
      initialScreen = const GuestDashboardScreen();
    }
    return MaterialApp(
      // Tắt chữ DEBUG ở góc màn hình.
      debugShowCheckedModeBanner: false,

      // Tên ứng dụng.
      title: 'Meta Lift Operations',

      // Cấu hình giao diện chung.
      theme: ThemeData(useMaterial3: true, fontFamily: 'Roboto'),

      // Màn hình đầu tiên khi mở ứng dụng.
      home: initialScreen,
    );
  }
}
