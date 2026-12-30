import 'package:flutter/material.dart';
import 'package:metalift_mobile/design_system/design_system.dart';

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

/// Hiển thị tiến độ khởi tạo ứng dụng chuẩn Apple Liquid Glass (hỗ trợ Light & Dark).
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
    theme: MlThemeFactory.light(),
    darkTheme: MlThemeFactory.dark(),
    highContrastTheme: MlThemeFactory.highContrastLight(),
    highContrastDarkTheme: MlThemeFactory.highContrastDark(),
    home: _StartupBody(failed: failed, onRetry: onRetry),
  );
}

class _StartupBody extends StatelessWidget {
  const _StartupBody({required this.failed, this.onRetry});

  final bool failed;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final theme = context.ml;
    final colors = theme.colors;

    return Scaffold(
      backgroundColor: colors.ground,
      body: MlAmbientGround(
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 360),
              child: Padding(
                padding: const EdgeInsets.all(MlSpacing.xxl),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const MlBrandMark(size: 64),
                    const SizedBox(height: MlSpacing.lg),
                    Text(
                      'Meta Lift',
                      style: theme.typography.title1Emphasized.copyWith(
                        color: colors.label,
                      ),
                    ),
                    const SizedBox(height: 6),
                    if (failed) ...[
                      const SizedBox(height: MlSpacing.md),
                      MlCard(
                        padding: const EdgeInsets.all(MlSpacing.xl),
                        child: Column(
                          children: [
                            Icon(
                              Icons.error_outline_rounded,
                              color: colors.error,
                              size: 36,
                            ),
                            const SizedBox(height: MlSpacing.md),
                            Text(
                              'Chưa thể khởi động ứng dụng. Vui lòng thử lại.',
                              textAlign: TextAlign.center,
                              style: theme.typography.subhead.copyWith(
                                color: colors.label,
                              ),
                            ),
                            if (onRetry != null) ...[
                              const SizedBox(height: MlSpacing.lg),
                              FilledButton(
                                onPressed: onRetry,
                                child: const Text('Thử lại'),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ] else ...[
                      Text(
                        'Đang khởi động ứng dụng…',
                        style: theme.typography.footnote.copyWith(
                          color: colors.secondaryLabel,
                        ),
                      ),
                      const SizedBox(height: MlSpacing.xl),
                      SizedBox.square(
                        dimension: 24,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.4,
                          color: colors.accent,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
