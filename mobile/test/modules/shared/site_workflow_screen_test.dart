import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:metalift_mobile/design_system/design_system.dart';
import 'package:metalift_mobile/modules/shared/site_workflow_controller.dart';
import 'package:metalift_mobile/modules/shared/site_workflow_screen.dart';

void main() {
  testWidgets('BM-10 enables save after required fields are entered', (
    tester,
  ) async {
    final controller = _FakeSiteWorkflowController();

    await tester.pumpWidget(
      MaterialApp(
        home: SiteWorkflowScreen(
          controller: controller,
          siteId: 'qa-site',
          viewerRole: 'TECHNICIAN',
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Ghi phát sinh BM-10'));
    await tester.pumpAndSettle();

    final saveButton = tester.widget<MlButton>(
      find.widgetWithText(MlButton, 'Lưu BM-10'),
    );
    expect(saveButton.onPressed, isNull);

    await tester.enterText(
      find.widgetWithText(TextField, 'Mô tả phát sinh'),
      'QA synthetic BM-10 form validation.',
    );
    await tester.enterText(
      find.widgetWithText(TextField, 'Người/đơn vị xử lý'),
      'QA test owner',
    );
    await tester.pump();

    final enabledSaveButton = tester.widget<MlButton>(
      find.widgetWithText(MlButton, 'Lưu BM-10'),
    );
    expect(enabledSaveButton.onPressed, isNotNull);

    await tester.tap(find.text('Lưu BM-10'));
    await tester.pumpAndSettle();

    expect(controller.submittedKey, 'workflow.issue.create');
    expect(controller.submittedData, {
      'summary': 'QA synthetic BM-10 form validation.',
      'stepNumber': 1,
      'sequenceNumber': 1,
      'resolutionOwner': 'QA test owner',
      'dueDate': isA<String>(),
      'estimatedCost': null,
      'gapMillimeters': null,
      'evidenceRefs': <String>[],
    });
  });

  testWidgets('BM-11 draft validates duplicate items before submit', (
    tester,
  ) async {
    final controller = _FakeSiteWorkflowController(
      currentStep: 16,
      responsibility: 'MAINTENANCE',
    );

    await tester.pumpWidget(
      MaterialApp(
        home: SiteWorkflowScreen(
          controller: controller,
          siteId: 'qa-site',
          viewerRole: 'TECHNICIAN',
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Tạo phiên bản BM-11'));
    await tester.pumpAndSettle();
    final itemsField = find.byType(TextField).last;
    await tester.enterText(itemsField, 'Kiểm tra cửa tầng\nKiểm tra cửa tầng');
    await tester.tap(find.text('Gửi TP Kỹ thuật duyệt'));
    await tester.pumpAndSettle();

    expect(find.text('Các hạng mục không được trùng nhau.'), findsOneWidget);
    expect(controller.submittedKey, isNull);

    await tester.enterText(itemsField, 'Kiểm tra cửa tầng\nKiểm tra báo động');
    await tester.tap(find.text('Gửi TP Kỹ thuật duyệt'));
    await tester.pumpAndSettle();

    expect(controller.submittedKey, 'workflow.maintenance.template.create');
    expect(controller.submittedData, {
      'elevatorType': 'GLASS',
      'items': ['Kiểm tra cửa tầng', 'Kiểm tra báo động'],
    });
  });

  testWidgets('BM-11 draft keeps the masonry elevator type', (tester) async {
    final controller = _FakeSiteWorkflowController(
      currentStep: 16,
      elevatorType: 'MASONRY',
      responsibility: 'MAINTENANCE',
    );

    await tester.pumpWidget(
      MaterialApp(
        home: SiteWorkflowScreen(
          controller: controller,
          siteId: 'qa-site',
          viewerRole: 'TECHNICIAN',
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Tạo phiên bản BM-11'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byType(TextField).last,
      'Kiểm tra cửa tầng\nKiểm tra báo động',
    );
    await tester.tap(find.text('Gửi TP Kỹ thuật duyệt'));
    await tester.pumpAndSettle();

    expect(controller.submittedData, {
      'elevatorType': 'MASONRY',
      'items': ['Kiểm tra cửa tầng', 'Kiểm tra báo động'],
    });
  });

  testWidgets('BM-11 template create action requires maintenance role', (
    tester,
  ) async {
    final controller = _FakeSiteWorkflowController(
      currentStep: 16,
      responsibility: 'TECHNICAL_MANAGER',
    );

    await tester.pumpWidget(
      MaterialApp(
        home: SiteWorkflowScreen(
          controller: controller,
          siteId: 'qa-site',
          viewerRole: 'TECHNICIAN',
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Mẫu bảo trì BM-11'), findsOneWidget);
    expect(find.text('Tạo phiên bản BM-11'), findsNothing);
  });
}

class _FakeSiteWorkflowController extends Fake
    implements SiteWorkflowController {
  _FakeSiteWorkflowController({
    this.currentStep = 1,
    this.elevatorType = 'GLASS',
    this.responsibility = 'TECHNICAL_MANAGER',
  });

  final int currentStep;
  final String elevatorType;
  final String responsibility;

  String? submittedKey;
  Object? submittedData;

  @override
  Future<Object?> read(
    String endpointKey, {
    Map<String, String> pathParameters = const {},
    Map<String, Object?>? queryParameters,
  }) async {
    if (endpointKey == 'workflow.site') {
      return {
        'workflow': {
          'currentStep': currentStep,
          'elevatorType': elevatorType,
          'floorCount': 4,
        },
        'steps': const <Object?>[],
        'forms': const <Object?>[],
        'issues': const <Object?>[],
        'events': const <Object?>[],
        'notices': const <Object?>[],
        'tasks': const <Object?>[],
      };
    }
    if (endpointKey == 'workflow.my.responsibilities') {
      return {
        'responsibilities': [
          {'responsibility': responsibility},
        ],
      };
    }
    if (endpointKey == 'workflow.maintenance.templates.list') {
      return const <Object?>[];
    }
    throw StateError('Unexpected read endpoint: $endpointKey');
  }

  @override
  Future<Object?> submit(
    String endpointKey, {
    Map<String, String> pathParameters = const {},
    Map<String, Object?>? queryParameters,
    Object? data,
    bool idempotent = true,
  }) async {
    submittedKey = endpointKey;
    submittedData = data;
    return {'id': 'qa-issue'};
  }
}
