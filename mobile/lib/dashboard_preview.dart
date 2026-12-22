import 'package:material_ui/material_ui.dart';
import 'package:metalift_mobile/core/constants/app_colors.dart';
import 'package:metalift_mobile/features/admin/dashboard/dashboard_screen.dart';
import 'package:metalift_mobile/features/guest/dashboard/guest_dashboard_screen.dart';

/// Điểm khởi chạy riêng để kiểm tra hai dashboard trên emulator.
void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const DashboardPreviewApp());
}

class DashboardPreviewApp extends StatelessWidget {
  const DashboardPreviewApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Meta Lift Preview',
      theme: ThemeData(useMaterial3: true, fontFamily: 'Roboto'),
      home: const _DashboardPreviewMenu(),
    );
  }
}

/// Người kiểm thử có thể mở từng màn và quay lại bằng nút Back của Android.
class _DashboardPreviewMenu extends StatelessWidget {
  const _DashboardPreviewMenu();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: DashboardColors.background,
      appBar: AppBar(title: const Text('Meta Lift • Preview')),
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 390),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'Kiểm tra giao diện',
                    style: TextStyle(fontSize: 28, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 20),
                  FilledButton.icon(
                    onPressed: () => Navigator.of(context).push<void>(
                      MaterialPageRoute<void>(
                        builder: (_) => const DashboardScreen(),
                      ),
                    ),
                    icon: const Icon(Icons.dashboard),
                    label: const Text('Admin — Tổng quan'),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: () => Navigator.of(context).push<void>(
                      MaterialPageRoute<void>(
                        builder: (_) => const GuestDashboardScreen(),
                      ),
                    ),
                    icon: const Icon(Icons.home_outlined),
                    label: const Text('Guest — Dự án của tôi'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
