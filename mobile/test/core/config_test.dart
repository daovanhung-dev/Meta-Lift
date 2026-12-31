import 'package:flutter_test/flutter_test.dart';
import 'package:metalift_mobile/core/config.dart';

void main() {
  group('Setting', () {
    test('loads environment values and exposes the metalift server alias', () {
      final setting = Setting(environment: _validEnvironment());

      expect(setting.appEnv, 'test');
      expect(setting.apiBaseUrl.toString(), 'https://metalift.s2w.click');
      expect(setting.servers['metalift'], setting.apiBaseUrl);
      expect(setting.databaseName, 'metalift_test.db');
      expect(setting.connectTimeout.inMilliseconds, 2500);
      expect(setting.receiveTimeout.inMilliseconds, 4000);
      expect(setting.colors.gold.toARGB32(), 0xFFF4B900);
      expect(setting.strings.login, 'Đăng nhập');
    });

    test('uses a separate local database for production', () {
      final environment = _validEnvironment()..['APP_ENV'] = 'production';

      expect(Setting(environment: environment).databaseName, 'metalift.db');
    });

    test('allows approved Dev3 endpoint from .env for non-release builds with test DB isolation', () {
      final environment = Setting.resolveEnvironmentForBuild(
        environment: _validEnvironment()
          ..['APP_ENV'] = 'production'
          ..['API_BASE_URL'] = 'https://metalift.s2w.click',
        isReleaseBuild: false,
        qaApiBaseUrl: '',
      );

      expect(environment['APP_ENV'], 'test');
      expect(environment['API_BASE_URL'], 'https://metalift.s2w.click');
    });

    test('rejects non-approved .env endpoint for non-release builds without QA override', () {
      expect(
        () => Setting.resolveEnvironmentForBuild(
          environment: _validEnvironment()
            ..['API_BASE_URL'] = 'https://prod.example.com',
          isReleaseBuild: false,
          qaApiBaseUrl: '',
        ),
        throwsA(isA<FormatException>()),
      );
      expect(
        () => Setting.resolveEnvironmentForBuild(
          environment: _validEnvironment()..['API_BASE_URL'] = '',
          isReleaseBuild: false,
          qaApiBaseUrl: '',
        ),
        throwsA(isA<FormatException>()),
      );
    });

    test('overrides the packaged production endpoint for QA builds', () {
      final environment = Setting.resolveEnvironmentForBuild(
        environment: _validEnvironment()
          ..['APP_ENV'] = 'production'
          ..['API_BASE_URL'] = 'https://metalift.s2w.click',
        isReleaseBuild: false,
        qaApiBaseUrl: 'http://127.0.0.1:8002',
      );

      expect(environment['APP_ENV'], 'test');
      expect(environment['API_BASE_URL'], 'http://127.0.0.1:8002');
    });

    test('allows the approved HTTPS Dev3 endpoint for QA builds', () {
      final environment = Setting.resolveEnvironmentForBuild(
        environment: _validEnvironment(),
        isReleaseBuild: false,
        qaApiBaseUrl: 'https://metalift.s2w.click',
      );

      expect(environment['APP_ENV'], 'test');
      expect(environment['API_BASE_URL'], 'https://metalift.s2w.click');
    });

    test('rejects remote and malformed QA endpoints', () {
      for (final endpoint in [
        'https://other.example.com',
        'https://metalift.s2w.click.evil.example',
        'http://metalift.s2w.click',
        'http://192.168.1.10:8002',
        'http://user@127.0.0.1:8002',
        'http://127.0.0.1:8002/api',
      ]) {
        expect(
          () => Setting.resolveEnvironmentForBuild(
            environment: _validEnvironment(),
            isReleaseBuild: false,
            qaApiBaseUrl: endpoint,
          ),
          throwsA(isA<FormatException>()),
          reason: endpoint,
        );
      }
    });

    test('release builds retain packaged production configuration only', () {
      final resolved = Setting.resolveEnvironmentForBuild(
        environment: _validEnvironment()
          ..['APP_ENV'] = 'production'
          ..['API_BASE_URL'] = 'https://metalift.s2w.click',
        isReleaseBuild: true,
        qaApiBaseUrl: '',
      );

      expect(resolved['APP_ENV'], 'production');
      expect(resolved['API_BASE_URL'], 'https://metalift.s2w.click');
      expect(
        () => Setting.resolveEnvironmentForBuild(
          environment: _validEnvironment(),
          isReleaseBuild: true,
          qaApiBaseUrl: 'http://127.0.0.1:8002',
        ),
        throwsA(isA<FormatException>()),
      );
    });

    test('rejects an invalid API base URL', () {
      final environment = _validEnvironment()..['API_BASE_URL'] = '/api';

      expect(
        () => Setting(environment: environment),
        throwsA(isA<FormatException>()),
      );
    });

    test('rejects non-positive timeout values', () {
      final environment = _validEnvironment()..['CONNECT_TIMEOUT_MS'] = '0';

      expect(
        () => Setting(environment: environment),
        throwsA(isA<FormatException>()),
      );
    });
  });
}

Map<String, String> _validEnvironment() {
  return {
    'APP_ENV': 'test',
    'API_BASE_URL': 'https://metalift.s2w.click',
    'CONNECT_TIMEOUT_MS': '2500',
    'RECEIVE_TIMEOUT_MS': '4000',
  };
}
