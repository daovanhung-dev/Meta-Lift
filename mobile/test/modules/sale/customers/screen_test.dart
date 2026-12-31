import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:metalift_mobile/modules/sale/customers/controller.dart';
import 'package:metalift_mobile/modules/sale/customers/model.dart';
import 'package:metalift_mobile/modules/sale/customers/screen.dart';
import 'package:metalift_mobile/modules/sale/lead_intake/controller.dart';
import 'package:metalift_mobile/modules/sale/lead_intake/screen.dart';
import 'package:metalift_mobile/modules/shared/workspace_feature_screen.dart';

void main() {
  testWidgets('reloads the Sale lead list after a new lead is saved', (
    tester,
  ) async {
    final controller = _FakeSaleCustomersController();

    await tester.pumpWidget(
      MaterialApp(
        home: SaleCustomerListScreen(
          controller: controller,
          onCreateLead: () async {
            controller.leadCreated = true;
            return true;
          },
          onOpenLead: (_) {},
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(controller.loadCount, 1);
    await tester.tap(find.byTooltip('Tiếp nhận khách hàng mới'));
    await tester.pumpAndSettle();

    expect(controller.loadCount, 2);
    expect(find.text('QA Test Customer'), findsOneWidget);
  });

  testWidgets('calls completion only after the create request succeeds', (
    tester,
  ) async {
    final controller = _FakeSaleLeadIntakeController();
    var completed = false;

    await tester.pumpWidget(
      MaterialApp(
        home: RoleFeatureScreen(
          controller: controller,
          title: 'Tạo Lead',
          screenId: 'S07',
          stickyAction: true,
          onActionCompleted: () => completed = true,
          action: const WorkspaceFormAction(
            label: 'Lưu khách hàng',
            endpointKey: 'sale.lead.create',
            fields: [
              WorkspaceFormField(
                keyName: 'fullName',
                label: 'Họ và tên',
                required: true,
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Lưu khách hàng'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField), 'QA Test Customer');
    await tester.tap(find.text('Gửi yêu cầu'));
    await tester.pumpAndSettle();

    expect(controller.submittedEndpoint, 'sale.lead.create');
    expect(controller.submittedData, {'fullName': 'QA Test Customer'});
    expect(completed, isTrue);
  });

  testWidgets('requires age before sending a new Sale lead', (tester) async {
    final controller = _FakeSaleLeadIntakeController();

    await tester.pumpWidget(
      MaterialApp(
        home: SaleCreateLeadScreen(controller: controller, onCreated: () {}),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Lưu khách hàng'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Gửi yêu cầu'));
    await tester.pumpAndSettle();

    expect(find.text('Vui lòng nhập tuổi.'), findsOneWidget);
    expect(controller.submittedEndpoint, isNull);
  });
}

class _FakeSaleCustomersController extends Fake
    implements SaleCustomersController {
  bool leadCreated = false;
  int loadCount = 0;

  @override
  Future<SaleCustomersModel> loadFeature(
    String endpointKey, {
    Map<String, String> pathParameters = const {},
    Map<String, Object?>? queryParameters,
  }) async {
    loadCount++;
    final rows = leadCreated
        ? [
            <String, Object?>{
              'leadId': 'qa-lead-1',
              'fullName': 'QA Test Customer',
              'status': 'NEW',
            },
          ]
        : const <Map<String, Object?>>[];
    return SaleCustomersModel(data: rows, records: rows);
  }
}

class _FakeSaleLeadIntakeController extends Fake
    implements SaleLeadIntakeController {
  String? submittedEndpoint;
  Object? submittedData;

  @override
  Future<Object?> submit(
    String endpointKey, {
    Map<String, String> pathParameters = const {},
    Map<String, Object?>? queryParameters,
    Object? data,
    bool idempotent = true,
  }) async {
    submittedEndpoint = endpointKey;
    submittedData = data;
    return {'leadId': 'qa-lead-1'};
  }
}
