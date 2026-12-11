import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:metalift_mobile/app/app.dart';
import 'package:metalift_mobile/core/config/app_config.dart';
import 'package:metalift_mobile/core/constants/api_constants.dart';
import 'package:metalift_mobile/core/constants/business_codes.dart';
import 'package:metalift_mobile/features/health/data/health_repository.dart';
import 'package:mocktail/mocktail.dart';

class _MockHealthRepository extends Mock implements HealthRepository {}

void main() {
  testWidgets('renders foundation config and checks liveness', (
    WidgetTester tester,
  ) async {
    final mockRepo = _MockHealthRepository();
    when(() => mockRepo.checkLiveness()).thenAnswer(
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
        child: const MetaLiftApp(),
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
