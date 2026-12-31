import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:metalift_mobile/modules/customer/maintenance/controller.dart';
import 'package:metalift_mobile/modules/customer/maintenance/model.dart';
import 'package:metalift_mobile/modules/customer/maintenance/screen.dart';

class _FakeMaintenanceController extends Fake
    implements CustomerMaintenanceController {
  _FakeMaintenanceController(this.detailData);

  Map<String, Object?> detailData;
  Object? lastSubmittedData;
  String? lastSubmittedEndpoint;
  int submitCount = 0;

  @override
  Future<CustomerMaintenanceModel> loadFeature(
    String endpointKey, {
    Map<String, String> pathParameters = const {},
    Map<String, Object?>? queryParameters,
  }) async {
    if (endpointKey == 'guest.maintenance.detail') {
      return CustomerMaintenanceModel(data: detailData);
    }
    if (endpointKey == 'guest.maintenance') {
      return CustomerMaintenanceModel(
        data: [detailData],
        records: [detailData],
      );
    }
    throw UnimplementedError('Unexpected read endpoint: $endpointKey');
  }

  @override
  Future<CustomerMaintenanceModel> submitModel(
    String endpointKey, {
    Map<String, String> pathParameters = const {},
    Map<String, Object?>? queryParameters,
    Object? data,
  }) async {
    lastSubmittedEndpoint = endpointKey;
    lastSubmittedData = data;
    submitCount += 1;
    final payload = data as Map<String, Object?>;
    detailData = {
      ...detailData,
      'myFeedback': {
        'feedbackId': 'fb-1',
        'rating': payload['rating'],
        'comment': payload['comment'],
        'submittedAt': '2027-03-15T03:00:00Z',
      },
    };
    return CustomerMaintenanceModel(data: detailData['myFeedback']);
  }
}

void main() {
  testWidgets('blocks feedback form when maintenance schedule is SCHEDULED', (
    tester,
  ) async {
    final controller = _FakeMaintenanceController({
      'serviceScheduleId': 'sched-1',
      'projectId': 'proj-1',
      'serviceDate': '2027-05-15',
      'status': 'SCHEDULED',
      'technicianName': 'KTV Bảo Trì',
      'address': '123 Đường Test',
      'myFeedback': null,
    });
    await tester.pumpWidget(
      MaterialApp(
        home: CustomerMaintenanceDetailScreen(
          controller: controller,
          projectId: 'proj-1',
          serviceScheduleId: 'sched-1',
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.text('Chỉ có thể đánh giá sau khi lượt bảo trì hoàn tất.'),
      findsOneWidget,
    );
    expect(find.text('Gửi đánh giá'), findsNothing);
  });

  testWidgets('submits rating and comment then displays immutable feedback', (
    tester,
  ) async {
    final controller = _FakeMaintenanceController({
      'serviceScheduleId': 'sched-2',
      'projectId': 'proj-1',
      'serviceDate': '2027-03-15',
      'status': 'COMPLETED',
      'technicianName': 'KTV Bảo Trì',
      'address': '123 Đường Test',
      'completedAt': '2027-03-15T02:30:00Z',
      'notes': 'Đã hoàn tất BM-11.',
      'myFeedback': null,
    });
    await tester.pumpWidget(
      MaterialApp(
        home: CustomerMaintenanceDetailScreen(
          controller: controller,
          projectId: 'proj-1',
          serviceScheduleId: 'sched-2',
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.bySemanticsLabel('5 sao'));
    await tester.pump();
    await tester.enterText(
      find.byType(TextFormField),
      'Rất đúng giờ và cẩn thận.',
    );
    await tester.ensureVisible(find.text('Gửi đánh giá'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Gửi đánh giá'));
    await tester.pumpAndSettle();

    expect(controller.submitCount, 1);
    expect(controller.lastSubmittedEndpoint, 'guest.maintenance.feedback');
    expect(controller.lastSubmittedData, {
      'rating': 5,
      'comment': 'Rất đúng giờ và cẩn thận.',
    });
    expect(find.text('Đánh giá của bạn'), findsOneWidget);
    expect(find.text('5/5 sao'), findsOneWidget);
    expect(find.text('Rất đúng giờ và cẩn thận.'), findsOneWidget);
    expect(find.text('Gửi đánh giá'), findsNothing);
  });

  testWidgets('opens detail callback when tapping maintenance history card', (
    tester,
  ) async {
    final controller = _FakeMaintenanceController({
      'serviceScheduleId': 'sched-3',
      'projectId': 'proj-1',
      'serviceDate': '2027-03-15',
      'status': 'COMPLETED',
      'technicianName': 'KTV Bảo Trì',
      'address': '123 Đường Test',
      'myFeedback': null,
    });
    String? openedSchedule;
    await tester.pumpWidget(
      MaterialApp(
        home: CustomerMaintenanceScreen(
          controller: controller,
          projectId: 'proj-1',
          onOpenProject: (_) {},
          onOpenSchedule: (id) => openedSchedule = id,
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Xem và đánh giá'));
    await tester.pumpAndSettle();
    expect(openedSchedule, 'sched-3');
  });
}
