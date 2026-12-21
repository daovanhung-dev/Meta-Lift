import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:metalift_mobile/app/app.dart';
import 'package:metalift_mobile/core/config/app_config.dart';
import 'package:metalift_mobile/core/constants/api_constants.dart';
import 'package:metalift_mobile/core/constants/business_codes.dart';
import 'package:metalift_mobile/core/logging/app_logger.dart';
import 'package:metalift_mobile/core/network/api_service.dart';
import 'package:metalift_mobile/core/network/dio_provider.dart';
import 'package:metalift_mobile/core/network/interceptors/request_headers_interceptor.dart';
import 'package:metalift_mobile/core/storage/token_service.dart';
import 'package:metalift_mobile/core/storage/token_storage.dart';
import 'package:metalift_mobile/features/auth/data/auth_gateway.dart';
import 'package:metalift_mobile/features/auth/data/login_model.dart';
import 'package:metalift_mobile/features/health/data/health_model.dart';
import 'package:metalift_mobile/features/health/data/health_repository.dart';
import 'package:mocktail/mocktail.dart';

class _MockHealthRepository extends Mock implements HealthRepository {}

/// Mô phỏng response backend để kiểm tra luồng thực tế của Dio mà không gửi mạng.
class _LoginApiAdapter implements HttpClientAdapter {
  _LoginApiAdapter(this._payload, {this.statusCode = 200});

  final Map<String, Object?> _payload;
  final int statusCode;
  RequestOptions? lastRequest;
  String requestBody = '';

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    lastRequest = options;
    if (requestStream != null) {
      requestBody = await utf8.decoder.bind(requestStream).join();
    }
    return ResponseBody.fromString(
      jsonEncode(_payload),
      statusCode,
      headers: <String, List<String>>{
        Headers.contentTypeHeader: <String>[Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

/// Tạo envelope đăng nhập đúng cấu trúc API chung của Meta Lift.
Map<String, Object?> _loginEnvelope({
  required bool success,
  required String businessCode,
  required String message,
  Map<String, Object?>? data,
}) => <String, Object?>{
  'success': success,
  'businessCode': businessCode,
  'message': message,
  'data': data,
  'meta': <String, Object?>{},
  'traceId': 'tr_login_test',
  'errors': <Object>[],
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const loginPath = '/api/v1/auth/login'; // Endpoint giả lập dùng cho test.
  late SecureTokenStorage storage;

  setUp(() {
    FlutterSecureStorage.setMockInitialValues(<String, String>{});
    storage = SecureTokenStorage();
  });

  Dio buildDio(_LoginApiAdapter adapter) {
    final dio = Dio(BaseOptions(baseUrl: 'https://api.metalift.example'))
      ..httpClientAdapter = adapter
      ..interceptors.add(RequestHeadersInterceptor(tokenStorage: storage));
    addTearDown(dio.close);
    return dio;
  }

  AuthGateway buildGateway(
    _LoginApiAdapter adapter, {
    String path = loginPath,
  }) {
    return AuthGateway(
      apiService: ApiService(dio: buildDio(adapter), logger: const AppLogger()),
      tokenService: TokenService(storage),
      loginPath: path,
    );
  }

  testWidgets('login gửi POST, lưu token và đăng xuất trên thiết bị', (
    tester,
  ) async {
    // Mô phỏng token của phiên trước để kiểm tra login không gửi Bearer cũ.
    await storage.saveTokens(
      accessToken: 'old-access',
      refreshToken: 'old-refresh',
    );
    final adapter = _LoginApiAdapter(
      _loginEnvelope(
        success: true,
        businessCode: BusinessCodes.success,
        message: 'Đăng nhập thành công.',
        data: <String, Object?>{
          'accessToken': 'new-access',
          'refreshToken': 'new-refresh',
        },
      ),
    );
    final healthRepository = _MockHealthRepository();
    when(() => healthRepository.check()).thenAnswer(
      (_) async => const HealthCheckResult(
        endpoint: ApiConstants.healthLivePath,
        status: 'live',
        businessCode: BusinessCodes.success,
        message: 'Ứng dụng đang hoạt động.',
        traceId: 'tr_health_test',
      ),
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appConfigProvider.overrideWithValue(
            AppConfig.fromEnvironment(
              apiBaseUrl: 'https://api.metalift.example',
              authLoginPath: loginPath,
            ),
          ),
          dioProvider.overrideWithValue(buildDio(adapter)),
          tokenStorageProvider.overrideWithValue(storage),
          healthRepositoryProvider.overrideWithValue(healthRepository),
        ],
        child: const MetaLiftApp(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Số điện thoại hoặc tài khoản'),
      ' sale01 ',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Mật khẩu'),
      'secret123',
    );
    final loginButton = find.widgetWithText(FilledButton, 'Đăng nhập');
    await tester.ensureVisible(loginButton);
    await tester.tap(loginButton);
    await tester.pumpAndSettle();

    expect(adapter.lastRequest!.method, 'POST');
    expect(adapter.lastRequest!.path, loginPath);
    expect(jsonDecode(adapter.requestBody), <String, Object?>{
      'identifier': 'sale01',
      'password': 'secret123',
    });
    expect(
      adapter.lastRequest!.headers[ApiConstants.authorizationHeader],
      isNull,
    );
    expect(
      adapter.lastRequest!.headers[ApiConstants.traceIdHeader],
      isNotEmpty,
    );
    expect(await storage.readAccessToken(), 'new-access');
    expect(await storage.readRefreshToken(), 'new-refresh');
    expect(find.text('Đăng nhập thành công'), findsOneWidget);

    await tester.tap(
      find.widgetWithText(FilledButton, 'Đăng xuất trên thiết bị'),
    );
    await tester.pumpAndSettle();
    expect(await storage.readAccessToken(), isNull);
    expect(await storage.readRefreshToken(), isNull);
    expect(find.text('Đăng nhập hệ thống'), findsOneWidget);
  });

  test('backend trả 401 thì gateway báo lỗi và không lưu token', () async {
    final adapter = _LoginApiAdapter(
      _loginEnvelope(
        success: false,
        businessCode: BusinessCodes.invalidCredentials,
        message: 'Thông tin xác thực không hợp lệ.',
      ),
      statusCode: 401,
    );
    final result = await buildGateway(adapter)
        .signIn(LoginRequest(identifier: 'sale01', password: 'wrong-password'));
    expect(result, isA<LoginFailure>());
    expect(
      (result as LoginFailure).message,
      'Thông tin xác thực không hợp lệ.',
    );
    expect(await storage.readAccessToken(), isNull);
    expect(await storage.readRefreshToken(), isNull);
  });

  test('response thiếu refresh token không tạo phiên đăng nhập', () async {
    final adapter = _LoginApiAdapter(
      _loginEnvelope(
        success: true,
        businessCode: BusinessCodes.success,
        message: 'Thành công.',
        data: <String, Object?>{'accessToken': 'incomplete-access'},
      ),
    );
    final result = await buildGateway(adapter)
        .signIn(LoginRequest(identifier: 'sale01', password: 'secret123'));
    expect(result, isA<LoginFailure>());
    expect(await storage.readAccessToken(), isNull);
    expect(await storage.readRefreshToken(), isNull);
  });

  test('chưa cấu hình endpoint thì không gửi dữ liệu đăng nhập', () async {
    final adapter = _LoginApiAdapter(<String, Object?>{});
    final result = await buildGateway(
      adapter,
      path: '',
    ).signIn(LoginRequest(identifier: 'sale01', password: 'secret123'));
    expect(result, isA<LoginPendingIntegration>());
    expect(adapter.lastRequest, isNull);
  });

  test('đọc được token cũ và lưu phiên mới theo một cặp', () async {
    FlutterSecureStorage.setMockInitialValues(<String, String>{
      'metalift.auth.access_token': 'legacy-access',
      'metalift.auth.refresh_token': 'legacy-refresh',
    });
    expect(await storage.readAccessToken(), 'legacy-access');
    await storage.saveTokens(accessToken: 'updated-access');
    expect(await storage.readAccessToken(), 'updated-access');
    expect(await storage.readRefreshToken(), 'legacy-refresh');
    await storage.clearTokens();
    expect(await storage.readAccessToken(), isNull);
    expect(await storage.readRefreshToken(), isNull);
  });
}
