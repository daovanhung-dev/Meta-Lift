import 'package:flutter_test/flutter_test.dart';
import 'package:metalift_mobile/core/config.dart';

void main() {
  group('Setting', () {
    test('loads environment values and exposes the metalift server alias', () {
      final setting = Setting(environment: _validEnvironment());

      expect(setting.appEnv, 'test');
      expect(setting.apiBaseUrl.toString(), 'https://metalift.s2w.click');
      expect(setting.servers['metalift'], setting.apiBaseUrl);
      expect(setting.connectTimeout.inMilliseconds, 2500);
      expect(setting.receiveTimeout.inMilliseconds, 4000);
      expect(setting.colors.gold.toARGB32(), 0xFFF4B900);
      expect(setting.strings.login, 'Đăng nhập');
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
