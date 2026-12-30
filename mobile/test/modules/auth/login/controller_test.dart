import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:metalift_mobile/core/config.dart';
import 'package:metalift_mobile/core/query_database/auth.dart';
import 'package:metalift_mobile/core/service_api.dart';
import 'package:metalift_mobile/modules/auth/login/controller.dart';
import 'package:metalift_mobile/modules/auth/login/model.dart';
import 'package:metalift_mobile/services/metalift_backend/post_auth_first_password_api.dart';
import 'package:metalift_mobile/services/metalift_backend/post_auth_login_api.dart';
import 'package:metalift_mobile/services/metalift_backend/post_auth_refresh_api.dart';

void main() {
  test('shows a connection message when login has no HTTP response', () async {
    final controller = _controllerFor(DioExceptionType.connectionError);

    await expectLater(
      controller.login(_loginData),
      throwsA(
        isA<AuthException>().having(
          (error) => error.message,
          'message',
          'Không kết nối được máy chủ. Kiểm tra mạng rồi thử lại.',
        ),
      ),
    );
  });

  test(
    'keeps the server message when login receives an HTTP response',
    () async {
      final controller = _controllerFor(
        DioExceptionType.badResponse,
        statusCode: 401,
        responseData: {'message': 'Thông tin đăng nhập chưa chính xác.'},
      );

      await expectLater(
        controller.login(_loginData),
        throwsA(
          isA<AuthException>().having(
            (error) => error.message,
            'message',
            'Thông tin đăng nhập chưa chính xác.',
          ),
        ),
      );
    },
  );
}

const _loginData = LoginModel(
  identifier: 'qa-admin',
  password: 'synthetic-password',
  rememberLogin: false,
);

final _setting = Setting(
  environment: const {
    'APP_ENV': 'test',
    'API_BASE_URL': 'http://localhost:8000',
    'CONNECT_TIMEOUT_MS': '1000',
    'RECEIVE_TIMEOUT_MS': '1000',
  },
);

LoginController _controllerFor(
  DioExceptionType type, {
  int? statusCode,
  Object? responseData,
}) {
  final client = Dio(BaseOptions(baseUrl: 'http://localhost:8000'));
  client.interceptors.add(
    InterceptorsWrapper(
      onRequest: (options, handler) {
        final response = statusCode == null
            ? null
            : Response<Object?>(
                requestOptions: options,
                statusCode: statusCode,
                data: responseData,
              );
        handler.reject(
          DioException(requestOptions: options, response: response, type: type),
        );
      },
    ),
  );
  final serviceApi = ServiceApi(
    setting: _setting,
    clients: {'metalift': client},
  );
  final controller = LoginController(
    loginApi: PostAuthLoginApi(serviceApi: serviceApi, setting: _setting),
    refreshApi: PostAuthRefreshApi(serviceApi: serviceApi, setting: _setting),
    firstPasswordApi: PostAuthFirstPasswordApi(
      serviceApi: serviceApi,
      setting: _setting,
    ),
    authTokensQuery: _EmptyAuthTokensQuery(),
  );
  addTearDown(serviceApi.close);
  return controller;
}

class _EmptyAuthTokensQuery implements AuthTokensQuery {
  @override
  Future<TokenPair?> loadTokens() async => null;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
