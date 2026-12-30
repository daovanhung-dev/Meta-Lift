import 'package:flutter/material.dart';
import 'package:metalift_mobile/core/constants/meta_lift_design_tokens.dart';

/// Hàm khởi tạo dependency và trả về app sau khi bootstrap hoàn tất.
typedef AppInitializer = Future<Widget> Function();

/// Giữ một root widget trong khi khởi tạo ứng dụng bất đồng bộ.
class AppBootstrapApp extends StatefulWidget {
  /// Tạo bootstrap root với hàm khởi tạo được inject.
  const AppBootstrapApp({required this.initialize, super.key});

  /// Khởi tạo cấu hình, database và các module của ứng dụng.
  final AppInitializer initialize;

  @override
  State<AppBootstrapApp> createState() => _AppBootstrapAppState();
}

class _AppBootstrapAppState extends State<AppBootstrapApp> {
  late Future<Widget> _initialization;

  @override
  void initState() {
    super.initState();
    _initialization = _startInitialization();
  }

  /// Chuyển cả lỗi đồng bộ thành Future lỗi để UI có thể hiển thị nút thử lại.
  Future<Widget> _startInitialization() =>
      Future<Widget>.sync(widget.initialize);

  /// Khởi động lại bootstrap khi người dùng yêu cầu thử lại.
  void _retry() {
    final initialization = _startInitialization();
    setState(() {
      _initialization = initialization;
    });
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<Widget>(
    future: _initialization,
    builder: (context, snapshot) {
      if (snapshot.hasError) {
        return AppStartupScreen(failed: true, onRetry: _retry);
      }
      if (snapshot.hasData) return snapshot.data!;
      return const AppStartupScreen();
    },
  );
}

/// Hiển thị tiến độ khởi tạo ứng dụng trước khi các module sẵn sàng.
class AppStartupScreen extends StatelessWidget {
  /// Tạo trạng thái đang khởi động hoặc lỗi có thể thử lại.
  const AppStartupScreen({this.failed = false, this.onRetry, super.key});

  /// Cho biết bootstrap thất bại và cần người dùng thử lại.
  final bool failed;

  /// Hành động khởi động lại bootstrap sau khi thất bại.
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    home: Scaffold(
      backgroundColor: MetaLiftDesignTokens.background,
      body: SafeArea(
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'META LIFT',
                style: TextStyle(
                  color: MetaLiftDesignTokens.obsidian,
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 2,
                ),
              ),
              const SizedBox(height: 12),
              if (failed) ...[
                const Icon(
                  Icons.error_outline,
                  color: MetaLiftDesignTokens.error,
                  size: 36,
                ),
                const SizedBox(height: 12),
                const Text(
                  'Chưa thể khởi động ứng dụng. Vui lòng thử lại.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: MetaLiftDesignTokens.text),
                ),
                if (onRetry != null) ...[
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: onRetry,
                    child: const Text('Thử lại'),
                  ),
                ],
              ] else ...[
                const CircularProgressIndicator(
                  color: MetaLiftDesignTokens.gold,
                ),
                const SizedBox(height: 16),
                const Text(
                  'Đang khởi động ứng dụng…',
                  style: TextStyle(color: MetaLiftDesignTokens.secondaryText),
                ),
              ],
            ],
          ),
        ),
      ),
    ),
  );
}
