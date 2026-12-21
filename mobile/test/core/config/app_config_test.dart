import 'package:flutter_test/flutter_test.dart';

import 'package:metalift_mobile/core/config/app_config.dart';

void main() {
  group('AppConfig', () {
    test('parses valid environment and trims trailing slash', () {
      final config = AppConfig.fromEnvironment(
        environment: 'staging',
        apiBaseUrl: 'https://api.metalift.example/',
        connectTimeoutMs: 5000,
        receiveTimeoutMs: 8000,
      );

      expect(config.environment, AppEnvironment.staging);
      expect(config.apiBaseUrl.toString(), 'https://api.metalift.example');
      expect(config.isProduction, isFalse);
      expect(config.connectTimeout, const Duration(seconds: 5));
      expect(config.receiveTimeout, const Duration(seconds: 8));
    });

    test('rejects invalid APP_ENV', () {
      expect(
        () => AppConfig.fromEnvironment(environment: 'qa'),
        throwsArgumentError,
      );
    });

    test('rejects non-HTTP API_BASE_URL', () {
      expect(
        () =>
            AppConfig.fromEnvironment(apiBaseUrl: 'ftp://api.metalift.example'),
        throwsArgumentError,
      );
      expect(
        () => AppConfig.fromEnvironment(apiBaseUrl: '/relative/path'),
        throwsArgumentError,
      );
    });

    test('rejects too-small timeout values', () {
      expect(
        () => AppConfig.fromEnvironment(connectTimeoutMs: 500),
        throwsArgumentError,
      );
      expect(
        () => AppConfig.fromEnvironment(receiveTimeoutMs: 999),
        throwsArgumentError,
      );
    });

    test('accepts a versioned login endpoint and rejects external URLs', () {
      final config = AppConfig.fromEnvironment(
        authLoginPath: '/api/v1/auth/login',
      );
      expect(config.authLoginPath, '/api/v1/auth/login');
      expect(
        () => AppConfig.fromEnvironment(
          authLoginPath: 'https://example.com/login',
        ),
        throwsArgumentError,
      );
    });
  });
}
