import 'package:flutter_test/flutter_test.dart';
import 'package:metalift_mobile/core/config.dart';
import 'package:metalift_mobile/modules/auth/register/controller.dart';
import 'package:metalift_mobile/modules/auth/register/model.dart';
import 'package:metalift_mobile/services/metalift_backend/post_guest_registration_api.dart';
import 'package:mocktail/mocktail.dart';

class _MockRegistrationApi extends Mock implements PostGuestRegistrationApi {}

void main() {
  group('CustomerRegistrationController', () {
    late _MockRegistrationApi api;
    late CustomerRegistrationController controller;

    setUp(() {
      api = _MockRegistrationApi();
      controller = CustomerRegistrationController(registrationApi: api);
    });

    test('kiểm tra hợp lệ các trường đăng ký cơ bản', () {
      expect(
        controller.validateInput(
          fullName: 'Nguyễn Văn An',
          birthYearText: '1988',
          phone: '0912345678',
          username: 'nguyenvanan',
          password: 'Password@1234',
          confirmPassword: 'Password@1234',
        ),
        isNull,
      );
      expect(
        controller.validateInput(
          fullName: '',
          birthYearText: '1988',
          phone: '0912345678',
          username: 'nguyenvanan',
          password: 'Password@1234',
          confirmPassword: 'Password@1234',
        ),
        isNotNull,
      );
      expect(
        controller.validateInput(
          fullName: 'Nguyễn Văn An',
          birthYearText: '1988',
          phone: '0912345678',
          username: 'nguyenvanan',
          password: 'short',
          confirmPassword: 'short',
        ),
        isNotNull,
      );
      expect(
        controller.validateInput(
          fullName: 'Nguyễn Văn An',
          birthYearText: '1988',
          phone: '0912345678',
          username: 'nguyenvanan',
          password: 'Password@1234',
          confirmPassword: 'Password@5678',
        ),
        isNotNull,
      );
    });

    test('gửi đăng ký thành công và đọc kết quả đúng', () async {
      when(() => api.call(data: any(named: 'data'))).thenAnswer(
        (_) async => {
          'success': true,
          'message': 'Đã gửi yêu cầu đăng ký.',
          'data': {
            'registrationId': 'reg-1',
            'username': 'nguyenvanan',
            'phone': '+84912345678',
          },
        },
      );
      final result = await controller.submit(
        const CustomerRegistrationInput(
          fullName: 'Nguyễn Văn An',
          birthYear: 1988,
          phone: '0912345678',
          username: 'nguyenvanan',
          password: 'Password@1234',
        ),
      );
      expect(result.registrationId, 'reg-1');
      expect(result.phone, '+84912345678');
      expect(result.username, 'nguyenvanan');
    });
  });

  group('Setting.resolveEnvironmentForBuild', () {
    test('tự dùng origin trình duyệt cho Web PWA khi API_BASE_URL=AUTO', () {
      final resolved = Setting.resolveEnvironmentForBuild(
        environment: const {
          'APP_ENV': 'production',
          'API_BASE_URL': 'AUTO',
          'CONNECT_TIMEOUT_MS': '10000',
          'RECEIVE_TIMEOUT_MS': '15000',
        },
        isReleaseBuild: true,
        qaApiBaseUrl: '',
        isWeb: true,
        webOrigin: Uri.parse('https://new-domain.metalift.vn'),
      );
      expect(resolved['API_BASE_URL'], 'https://new-domain.metalift.vn');
    });

    test('ưu tiên --dart-define=API_BASE_URL khi build release', () {
      final resolved = Setting.resolveEnvironmentForBuild(
        environment: const {
          'APP_ENV': 'production',
          'API_BASE_URL': 'https://old.example.com',
          'CONNECT_TIMEOUT_MS': '10000',
          'RECEIVE_TIMEOUT_MS': '15000',
        },
        isReleaseBuild: true,
        qaApiBaseUrl: '',
        overrideApiBaseUrl: 'https://api.metalift.vn',
      );
      expect(resolved['API_BASE_URL'], 'https://api.metalift.vn');
    });
  });
}
