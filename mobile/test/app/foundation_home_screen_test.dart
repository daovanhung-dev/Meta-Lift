import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:metalift_mobile/app/theme/app_theme.dart';
import 'package:metalift_mobile/core/config/app_config.dart';
import 'package:metalift_mobile/core/constants/api_constants.dart';
import 'package:metalift_mobile/core/constants/business_codes.dart';
import 'package:metalift_mobile/features/health/data/health_model.dart';
import 'package:metalift_mobile/features/health/data/health_repository.dart';
import 'package:metalift_mobile/features/health/presentation/foundation_home_screen.dart';
import 'package:mocktail/mocktail.dart';

class _MockHealthRepository extends Mock implements HealthRepository {}

void main() {
  testWidgets('renders foundation config and checks liveness', (
    WidgetTester tester,
  ) async {
    final mockRepo = _MockHealthRepository();
    when(() => mockRepo.check()).thenAnswer(
      (_) async => const HealthCheckResult(
        endpoint: ApiConstants.healthLivePath,
        status: 'live',
        businessCode: BusinessCodes.success,
        message: 'Ứng dụng đang hoạt động.',
        traceId: 'tr_test_live',
      ),
    );

    final testConfig = AppConfig.fromEnvironment(
      environment: 'development',
      apiBaseUrl: 'http://localhost:8000',
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appConfigProvider.overrideWithValue(testConfig),
          healthRepositoryProvider.overrideWithValue(mockRepo),
        ],
        child: MaterialApp(
          theme: AppTheme.light(),
          home: const FoundationHomeScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Meta Lift Mobile'), findsOneWidget);
    expect(find.text('DEVELOPMENT'), findsOneWidget);
    expect(find.text('API Base URL: http://localhost:8000'), findsOneWidget);

    await tester.tap(
      find.widgetWithText(FilledButton, 'Kiểm tra /health/live'),
    );
    await tester.pumpAndSettle();

    expect(find.text('ML-COM-000 • live'), findsOneWidget);
    expect(find.text('Trace ID: tr_test_live'), findsOneWidget);
  });
}
