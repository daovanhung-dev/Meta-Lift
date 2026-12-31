import 'dart:async';

import 'package:flutter/foundation.dart';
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
  ThemeMode _startupThemeMode = ThemeMode.light;

  @override
  void initState() {
    super.initState();
    _initialization = _startInitialization();
    unawaited(
      const MlAppearancePreferences().load().then((settings) {
        if (mounted && settings.themeMode != _startupThemeMode) {
          setState(() => _startupThemeMode = settings.themeMode);
        }
      }),
    );
  }

  /// Lỗi cuối cùng đã được ghi log trong debug để tránh log lặp lại khi rebuild.
  Object? _lastLoggedError;

  /// Chuyển cả lỗi đồng bộ thành Future lỗi để UI có thể hiển thị nút thử lại.
  Future<Widget> _startInitialization() =>
      Future<Widget>.sync(widget.initialize);

  /// Khởi động lại bootstrap khi người dùng yêu cầu thử lại.
  void _retry() {
    _lastLoggedError = null;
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
        if (kDebugMode && !identical(_lastLoggedError, snapshot.error)) {
          _lastLoggedError = snapshot.error;
          debugPrint('Meta Lift bootstrap failed: ${snapshot.error}');
          debugPrintStack(stackTrace: snapshot.stackTrace);
        }
        return AppStartupScreen(
          failed: true,
          onRetry: _retry,
          errorDetail: kDebugMode ? snapshot.error.toString() : null,
          themeMode: _startupThemeMode,
        );
      }
      if (snapshot.hasData) return snapshot.data!;
      return AppStartupScreen(themeMode: _startupThemeMode);
    },
  );
}

/// Hiển thị tiến độ khởi tạo ứng dụng chuẩn Apple Liquid Glass (hỗ trợ Light & Dark).
class AppStartupScreen extends StatelessWidget {
  /// Tạo trạng thái đang khởi động hoặc lỗi có thể thử lại.
  const AppStartupScreen({
    this.failed = false,
    this.onRetry,
    this.errorDetail,
    this.themeMode = ThemeMode.light,
    super.key,
  });

  /// Cho biết bootstrap thất bại và cần người dùng thử lại.
  final bool failed;

  /// Hành động khởi động lại bootstrap sau khi thất bại.
  final VoidCallback? onRetry;

  /// Chi tiết lỗi chẩn đoán (chỉ truyền khi chạy debug build).
  final String? errorDetail;

  /// Chế độ màu hiển thị trong lúc khởi tạo (mặc định Sáng).
  final ThemeMode themeMode;

  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    themeMode: themeMode,
    theme: MlThemeFactory.light(),
    darkTheme: MlThemeFactory.dark(),
    highContrastTheme: MlThemeFactory.highContrastLight(),
    highContrastDarkTheme: MlThemeFactory.highContrastDark(),
    home: _StartupBody(
      failed: failed,
      onRetry: onRetry,
      errorDetail: errorDetail,
    ),
  );
}

class _StartupBody extends StatelessWidget {
  const _StartupBody({required this.failed, this.onRetry, this.errorDetail});

  final bool failed;
  final VoidCallback? onRetry;
  final String? errorDetail;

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
                            if (errorDetail != null &&
                                errorDetail!.trim().isNotEmpty) ...[
                              const SizedBox(height: MlSpacing.sm),
                              SelectableText(
                                errorDetail!,
                                textAlign: TextAlign.center,
                                style: theme.typography.caption1.copyWith(
                                  color: colors.secondaryLabel,
                                ),
                              ),
                            ],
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
