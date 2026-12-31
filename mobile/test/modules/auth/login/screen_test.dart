import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:metalift_mobile/core/config.dart';
import 'package:metalift_mobile/core/query_database/auth.dart';
import 'package:metalift_mobile/design_system/design_system.dart';
import 'package:metalift_mobile/modules/auth/login/controller.dart';
import 'package:metalift_mobile/modules/auth/login/model.dart';
import 'package:metalift_mobile/modules/auth/login/screen.dart';

void main() {
  group('LoginScreen', () {
    testWidgets('reflows at a short viewport with keyboard and large text', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(320, 560));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final controller = _FakeLoginController();

      await tester.pumpWidget(
        MaterialApp(
          home: MediaQuery(
            data: const MediaQueryData(
              size: Size(320, 560),
              viewInsets: EdgeInsets.only(bottom: 240),
              textScaler: TextScaler.linear(1.5),
            ),
            child: LoginScreen(
              setting: _setting,
              controller: controller,
              notice: 'Phiên đăng nhập đã hết hạn.',
            ),
          ),
        ),
      );
      await tester.pump();

      expect(find.byKey(const ValueKey('login-title')), findsOneWidget);
      expect(find.byKey(const ValueKey('login-submit')), findsOneWidget);
      expect(
        tester
            .widget<AutofillGroup>(find.byType(AutofillGroup))
            .onDisposeAction,
        AutofillContextAction.cancel,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('validates required fields before calling the API', (
      tester,
    ) async {
      var loginCalls = 0;
      final controller = _FakeLoginController(
        onLogin: (_) async {
          loginCalls++;
          return _result;
        },
      );
      await tester.pumpWidget(_subject(controller));

      await tester.tap(find.byKey(const ValueKey('login-submit')));
      await tester.pump();

      expect(
        find.text('Nhập số điện thoại hoặc tên đăng nhập.'),
        findsOneWidget,
      );
      expect(find.text('Nhập mật khẩu.'), findsOneWidget);
      expect(loginCalls, 0);
    });

    testWidgets('submits credentials, remember choice, and auth callback', (
      tester,
    ) async {
      LoginModel? submitted;
      var authenticated = false;
      final controller = _FakeLoginController(
        onLogin: (data) async {
          submitted = data;
          return _result;
        },
      );
      await tester.pumpWidget(
        _subject(
          controller,
          onAuthenticated: (_) async {
            authenticated = true;
          },
        ),
      );

      await tester.enterText(
        find.byKey(const ValueKey('login-identifier')),
        ' admin ',
      );
      await tester.enterText(
        find.byKey(const ValueKey('login-password')),
        'correct horse battery',
      );
      await tester.tap(find.text('Ghi nhớ đăng nhập'));
      await tester.tap(find.byKey(const ValueKey('login-password-toggle')));
      await tester.pump();
      final passwordField = find.descendant(
        of: find.byKey(const ValueKey('login-password')),
        matching: find.byType(EditableText),
      );
      expect(tester.widget<EditableText>(passwordField).obscureText, isFalse);

      await tester.tap(find.byKey(const ValueKey('login-submit')));
      await tester.pumpAndSettle();

      expect(submitted?.identifier, 'admin');
      expect(submitted?.password, 'correct horse battery');
      expect(submitted?.rememberLogin, isTrue);
      expect(authenticated, isTrue);
    });

    testWidgets('shows a recoverable server error and keeps entered values', (
      tester,
    ) async {
      final controller = _FakeLoginController(
        onLogin: (_) async =>
            throw const AuthException('Thông tin đăng nhập chưa chính xác.'),
      );
      await tester.pumpWidget(_subject(controller));
      await tester.enterText(
        find.byKey(const ValueKey('login-identifier')),
        'admin',
      );
      await tester.enterText(
        find.byKey(const ValueKey('login-password')),
        'incorrect-password',
      );

      await tester.tap(find.byKey(const ValueKey('login-submit')));
      await tester.pumpAndSettle();

      expect(find.text('Thông tin đăng nhập chưa chính xác.'), findsOneWidget);
      expect(
        tester
            .widget<TextFormField>(
              find.byKey(const ValueKey('login-identifier')),
            )
            .controller
            ?.text,
        'admin',
      );
      expect(
        tester
            .widget<TextFormField>(find.byKey(const ValueKey('login-password')))
            .controller
            ?.text,
        'incorrect-password',
      );
    });

    testWidgets('prevents duplicate submission and exposes busy state', (
      tester,
    ) async {
      final pending = Completer<LoginResult>();
      final controller = _FakeLoginController(onLogin: (_) => pending.future);
      await tester.pumpWidget(_subject(controller));
      await tester.enterText(
        find.byKey(const ValueKey('login-identifier')),
        'admin',
      );
      await tester.enterText(
        find.byKey(const ValueKey('login-password')),
        'correct horse battery',
      );

      await tester.tap(find.byKey(const ValueKey('login-submit')));
      await tester.pump();

      expect(find.text('Đang xác thực...'), findsOneWidget);
      expect(
        tester
            .widget<MlPressable>(find.byKey(const ValueKey('login-submit')))
            .onTap,
        isNull,
      );

      pending.complete(_result);
      await tester.pumpAndSettle();
    });

    testWidgets('keeps the first-login password transition', (tester) async {
      final controller = _FakeLoginController(
        onLogin: (_) async => throw const FirstLoginRequired(),
      );
      await tester.pumpWidget(_subject(controller));
      await tester.enterText(
        find.byKey(const ValueKey('login-identifier')),
        'admin',
      );
      await tester.enterText(
        find.byKey(const ValueKey('login-password')),
        'temporary-password',
      );

      await tester.tap(find.byKey(const ValueKey('login-submit')));
      await tester.pumpAndSettle();

      expect(find.text('Đổi mật khẩu lần đầu'), findsOneWidget);
      expect(
        find.text('Đặt mật khẩu mới gồm ít nhất 12 ký tự để tiếp tục.'),
        findsOneWidget,
      );
    });
  });
}

final _setting = Setting(
  environment: const {
    'APP_ENV': 'test',
    'API_BASE_URL': 'http://localhost:8000',
    'CONNECT_TIMEOUT_MS': '1000',
    'RECEIVE_TIMEOUT_MS': '1000',
  },
);

const _result = LoginResult(
  tokens: TokenPair(accessToken: 'access-token', refreshToken: 'refresh-token'),
  user: AuthUser(id: 'user-1', displayName: 'Admin QA', role: 'ADMIN'),
);

Widget _subject(
  LoginController controller, {
  Future<void> Function(LoginResult result)? onAuthenticated,
}) => MaterialApp(
  home: LoginScreen(
    setting: _setting,
    controller: controller,
    onAuthenticated: onAuthenticated,
  ),
);

class _FakeLoginController implements LoginController {
  _FakeLoginController({
    Future<LoginResult> Function(LoginModel data)? onLogin,
    Future<LoginResult> Function(LoginModel data)? onChangePassword,
  }) : _onLogin = onLogin ?? _unexpectedCall,
       _onChangePassword = onChangePassword ?? _unexpectedCall;

  final Future<LoginResult> Function(LoginModel data) _onLogin;
  final Future<LoginResult> Function(LoginModel data) _onChangePassword;

  @override
  Future<LoginResult> login(LoginModel data) => _onLogin(data);

  @override
  Future<LoginResult> changePassword(LoginModel data) =>
      _onChangePassword(data);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Future<LoginResult> _unexpectedCall(LoginModel _) async {
  throw StateError('Unexpected login controller call.');
}
