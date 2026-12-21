import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:metalift_mobile/app/app.dart';
import 'package:metalift_mobile/core/config/app_config.dart';
import 'package:metalift_mobile/core/constants/api_constants.dart';
import 'package:metalift_mobile/core/constants/business_codes.dart';
import 'package:metalift_mobile/core/network/api_exception.dart';
import 'package:metalift_mobile/features/health/data/health_model.dart';
import 'package:metalift_mobile/features/health/data/health_repository.dart';
import 'package:mocktail/mocktail.dart';

class _MockHealthRepository extends Mock implements HealthRepository {}

void main() {
  late _MockHealthRepository mockHealthRepo;
  late AppConfig testConfig;

  setUp(() {
    mockHealthRepo = _MockHealthRepository();
    testConfig = AppConfig.fromEnvironment(
      environment: 'development',
      apiBaseUrl: 'http://localhost:8000',
      authLoginPath: '',
    );
  });

  Widget buildApp() {
    return ProviderScope(
      overrides: [
        appConfigProvider.overrideWithValue(testConfig),
        healthRepositoryProvider.overrideWithValue(mockHealthRepo),
      ],
      child: const MetaLiftApp(),
    );
  }

  group('LoginScreen', () {
    testWidgets('renders login UI and checks backend liveness status', (
      WidgetTester tester,
    ) async {
      when(() => mockHealthRepo.check()).thenAnswer(
        (_) async => const HealthCheckResult(
          endpoint: ApiConstants.healthLivePath,
          status: 'live',
          businessCode: BusinessCodes.success,
          message: 'Ứng dụng đang hoạt động.',
          traceId: 'tr_login_live',
        ),
      );

      await tester.pumpWidget(buildApp());
      await tester.pumpAndSettle();

      expect(find.text('Meta Lift'), findsOneWidget);
      expect(find.text('Đăng nhập hệ thống'), findsOneWidget);
      expect(find.text('Máy chủ: live (ML-COM-000)'), findsOneWidget);
    });

    testWidgets('validates empty fields and short password before submitting', (
      WidgetTester tester,
    ) async {
      when(() => mockHealthRepo.check()).thenThrow(
        const ApiException(
          businessCode: BusinessCodes.clientNetworkError,
          message: 'Không thể kết nối tới máy chủ.',
        ),
      );

      await tester.pumpWidget(buildApp());
      await tester.pumpAndSettle();

      expect(find.text('Máy chủ chưa kết nối được'), findsOneWidget);

      final loginButton = find.widgetWithText(FilledButton, 'Đăng nhập');
      await tester.ensureVisible(loginButton);
      await tester.tap(loginButton);
      await tester.pumpAndSettle();

      expect(
        find.text('Vui lòng nhập số điện thoại hoặc tài khoản.'),
        findsOneWidget,
      );
      expect(find.text('Vui lòng nhập mật khẩu.'), findsOneWidget);

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Số điện thoại hoặc tài khoản'),
        '0901234567',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Mật khẩu'),
        '123',
      );
      await tester.ensureVisible(loginButton);
      await tester.tap(loginButton);
      await tester.pumpAndSettle();

      expect(find.text('Mật khẩu phải có ít nhất 6 ký tự.'), findsOneWidget);
    });

    testWidgets(
      'toggles password visibility, submits valid form, and navigates to health screen',
      (WidgetTester tester) async {
        when(() => mockHealthRepo.check()).thenAnswer(
          (_) async => const HealthCheckResult(
            endpoint: ApiConstants.healthLivePath,
            status: 'live',
            businessCode: BusinessCodes.success,
            message: 'Ứng dụng đang hoạt động.',
            traceId: 'tr_login_live',
          ),
        );

        await tester.pumpWidget(buildApp());
        await tester.pumpAndSettle();

        await tester.enterText(
          find.widgetWithText(TextFormField, 'Số điện thoại hoặc tài khoản'),
          'sale01',
        );
        await tester.enterText(
          find.widgetWithText(TextFormField, 'Mật khẩu'),
          'secret123',
        );

        final togglePasswordButton = find.byTooltip('Hiện mật khẩu');
        await tester.ensureVisible(togglePasswordButton);
        await tester.tap(togglePasswordButton);
        await tester.pump();
        expect(find.byTooltip('Ẩn mật khẩu'), findsOneWidget);

        final loginButton = find.widgetWithText(FilledButton, 'Đăng nhập');
        await tester.ensureVisible(loginButton);
        await tester.tap(loginButton);
        await tester.pumpAndSettle();

        expect(
          find.textContaining('API đăng nhập chung hiện chưa được triển khai'),
          findsOneWidget,
        );

        await tester.ensureVisible(find.widgetWithText(TextButton, 'Chi tiết'));
        await tester.tap(find.widgetWithText(TextButton, 'Chi tiết'));
        await tester.pumpAndSettle();

        expect(find.text('Meta Lift Mobile'), findsOneWidget);
      },
    );
  });
}
