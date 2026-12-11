import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Supported runtime environments for the Meta Lift mobile client.
enum AppEnvironment {
  development,
  staging,
  production;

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

/// Validated runtime configuration loaded from compile-time `--dart-define` flags.
class AppConfig {
  const AppConfig({
    required this.environment,
    required this.apiBaseUrl,
    required this.connectTimeoutMs,
    required this.receiveTimeoutMs,
  });

  /// Builds and validates [AppConfig] from compile-time environment values.
  factory AppConfig.fromEnvironment({
    String environment = const String.fromEnvironment(
      'APP_ENV',
      defaultValue: 'development',
    ),
    String apiBaseUrl = const String.fromEnvironment(
      'API_BASE_URL',
      defaultValue: 'http://10.0.2.2:8000',
    ),
    int connectTimeoutMs = const int.fromEnvironment(
      'CONNECT_TIMEOUT_MS',
      defaultValue: 10000,
    ),
    int receiveTimeoutMs = const int.fromEnvironment(
      'RECEIVE_TIMEOUT_MS',
      defaultValue: 15000,
    ),
  }) {
    final parsedEnv = AppEnvironment.parse(environment);
    final normalizedUrl = _validateBaseUrl(apiBaseUrl);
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
    );
  }

  final AppEnvironment environment;
  final Uri apiBaseUrl;
  final int connectTimeoutMs;
  final int receiveTimeoutMs;

  bool get isProduction => environment == AppEnvironment.production;

  Duration get connectTimeout => Duration(milliseconds: connectTimeoutMs);

  Duration get receiveTimeout => Duration(milliseconds: receiveTimeoutMs);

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
    final sanitizedPath = parsed.path.endsWith('/') && parsed.path.length > 1
        ? parsed.path.substring(0, parsed.path.length - 1)
        : (parsed.path == '/' ? '' : parsed.path);
    return parsed.replace(path: sanitizedPath);
  }
}

final appConfigProvider = Provider<AppConfig>((ref) {
  return AppConfig.fromEnvironment();
});
