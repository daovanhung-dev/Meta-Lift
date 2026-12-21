import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Các môi trường mà ứng dụng có thể kết nối tới.
enum AppEnvironment {
  development,
  staging,
  production;

  /// Chuyển APP_ENV dạng chuỗi thành một môi trường hợp lệ.
  static AppEnvironment parse(String raw) {
    final normalized = raw.trim().toLowerCase();
    return switch (normalized) {
      'development' || 'dev' => AppEnvironment.development,
      'staging' || 'stg' => AppEnvironment.staging,
      'production' || 'prod' => AppEnvironment.production,
      _ => throw ArgumentError.value(
        raw,
        'APP_ENV',
        'Unsupported APP_ENV value. Expected development, staging, or production.',
      ),
    };
  }
}

/// Cấu hình domain API và timeout được nạp qua tham số --dart-define.
class AppConfig {
  /// Nhận các giá trị cấu hình đã được kiểm tra trước khi tạo ứng dụng.
  const AppConfig({
    required this.environment,
    required this.apiBaseUrl,
    required this.connectTimeoutMs,
    required this.receiveTimeoutMs,
<<<<<<< HEAD
    this.authLoginPath = '',
=======
>>>>>>> 44f67b6 (feat(mobile): build app codebase)
  });

  /// Đọc các biến môi trường, kiểm tra URL và thời gian chờ rồi tạo AppConfig.
  factory AppConfig.fromEnvironment({
    String environment = const String.fromEnvironment(
      'APP_ENV',
      defaultValue: 'development',
    ),
    String apiBaseUrl = const String.fromEnvironment(
      'API_BASE_URL',
      defaultValue: 'https://metalift.s2w.click',
    ),
    int connectTimeoutMs = const int.fromEnvironment(
      'CONNECT_TIMEOUT_MS',
      defaultValue: 10000,
    ),
    int receiveTimeoutMs = const int.fromEnvironment(
      'RECEIVE_TIMEOUT_MS',
      defaultValue: 15000,
    ),
<<<<<<< HEAD
    String authLoginPath = const String.fromEnvironment('AUTH_LOGIN_PATH'),
  }) {
    // Kiểm tra cấu hình ngay khi app khởi động để tránh gửi sai địa chỉ.
    final parsedEnv = AppEnvironment.parse(environment);
    final normalizedUrl = _validateBaseUrl(apiBaseUrl);
    final loginPath = authLoginPath.trim();

    // Chỉ nhận path API cùng server đã cấu hình. Chuỗi rỗng nghĩa là chưa tích hợp.
    if (loginPath.isNotEmpty) {
      final uri = Uri.tryParse(loginPath);
      if (uri == null ||
          uri.hasScheme ||
          uri.hasAuthority ||
          uri.hasQuery ||
          uri.hasFragment ||
          !uri.path.startsWith('/api/v1/') ||
          uri.path.length <= '/api/v1/'.length ||
          uri.pathSegments.any(
            (segment) => segment == '..' || segment == '.',
          )) {
        throw ArgumentError.value(
          loginPath,
          'AUTH_LOGIN_PATH',
          'AUTH_LOGIN_PATH must be a relative /api/v1/ endpoint.',
        );
      }
    }
=======
  }) {
    final parsedEnv = AppEnvironment.parse(environment);
    final normalizedUrl = _validateBaseUrl(apiBaseUrl);
>>>>>>> 44f67b6 (feat(mobile): build app codebase)
    if (connectTimeoutMs < 1000) {
      throw ArgumentError.value(
        connectTimeoutMs,
        'CONNECT_TIMEOUT_MS',
        'CONNECT_TIMEOUT_MS must be at least 1000 ms.',
      );
    }
    if (receiveTimeoutMs < 1000) {
      throw ArgumentError.value(
        receiveTimeoutMs,
        'RECEIVE_TIMEOUT_MS',
        'RECEIVE_TIMEOUT_MS must be at least 1000 ms.',
      );
    }
    return AppConfig(
      environment: parsedEnv,
      apiBaseUrl: normalizedUrl,
      connectTimeoutMs: connectTimeoutMs,
      receiveTimeoutMs: receiveTimeoutMs,
<<<<<<< HEAD
      authLoginPath: loginPath,
=======
>>>>>>> 44f67b6 (feat(mobile): build app codebase)
    );
  }

  final AppEnvironment environment;
  final Uri apiBaseUrl;
  final int connectTimeoutMs;
  final int receiveTimeoutMs;

<<<<<<< HEAD
  /// Endpoint login đã được xác nhận, hoặc chuỗi rỗng khi chưa có contract.
  final String authLoginPath;

=======
>>>>>>> 44f67b6 (feat(mobile): build app codebase)
  /// Xác định app đang chạy với cấu hình production hay không.
  bool get isProduction => environment == AppEnvironment.production;

  /// Thời gian tối đa chờ kết nối tới máy chủ.
  Duration get connectTimeout => Duration(milliseconds: connectTimeoutMs);

  /// Thời gian tối đa chờ dữ liệu phản hồi từ máy chủ.
  Duration get receiveTimeout => Duration(milliseconds: receiveTimeoutMs);

  /// Kiểm tra URL HTTP/HTTPS hợp lệ và bỏ dấu / thừa ở cuối đường dẫn.
  static Uri _validateBaseUrl(String rawUrl) {
    final trimmed = rawUrl.trim();
    final parsed = Uri.tryParse(trimmed);
    if (parsed == null ||
        !parsed.hasScheme ||
        (parsed.scheme != 'http' && parsed.scheme != 'https') ||
        parsed.host.isEmpty) {
      throw ArgumentError.value(
        rawUrl,
        'API_BASE_URL',
        'API_BASE_URL must be an absolute HTTP/HTTPS URL.',
      );
    }
<<<<<<< HEAD
    // Bỏ dấu / cuối URL để ApiService có thể ghép đường dẫn endpoint.
    final sanitizedPath = parsed.path.endsWith('/')
        ? parsed.path.substring(0, parsed.path.length - 1)
        : parsed.path;
=======
    final sanitizedPath = parsed.path.endsWith('/') && parsed.path.length > 1
        ? parsed.path.substring(0, parsed.path.length - 1)
        : (parsed.path == '/' ? '' : parsed.path);
>>>>>>> 44f67b6 (feat(mobile): build app codebase)
    return parsed.replace(path: sanitizedPath);
  }
}

/// Cung cấp cấu hình môi trường dùng chung cho các thành phần của app.
final appConfigProvider = Provider<AppConfig>((ref) {
  return AppConfig.fromEnvironment();
});
