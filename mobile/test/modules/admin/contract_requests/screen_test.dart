import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:metalift_mobile/design_system/design_system.dart';
import 'package:metalift_mobile/modules/admin/contract_requests/controller.dart';
import 'package:metalift_mobile/modules/admin/contract_requests/screen.dart';

void main() {
  testWidgets('Admin must confirm before approving a contract request', (
    tester,
  ) async {
    final controller = _FakeAdminContractRequestsController();

    await tester.pumpWidget(
      MaterialApp(home: AdminContractRequestsScreen(controller: controller)),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(MlButton, 'Duyệt'));
    await tester.pumpAndSettle();
    expect(find.text('Duyệt yêu cầu hợp đồng?'), findsOneWidget);
    expect(controller.decision, isNull);

    await tester.tap(find.widgetWithText(MlButton, 'Duyệt').last);
    await tester.pumpAndSettle();

    expect(controller.requestId, 'qa-contract-request');
    expect(controller.decision, 'APPROVE');
    expect(controller.loadCount, 2);
  });
}

class _FakeAdminContractRequestsController extends Fake
    implements AdminContractRequestsController {
  int loadCount = 0;
  String? requestId;
  String? decision;
  List<Map<String, Object?>> _requests = [
    {
      'requestId': 'qa-contract-request',
      'customerName': 'QA-Contract-Request',
      'serviceName': 'QA-Elevator-Synthetic',
      'nationalIdMasked': '********9999',
      'submittedAt': '2026-12-30T02:08:00+07:00',
      'sale': {'displayName': 'QA Sale'},
    },
  ];

  @override
  Future<List<Map<String, Object?>>> loadPendingRequests() async {
    loadCount++;
    return _requests;
  }

  @override
  Future<void> decide({
    required String requestId,
    required String decision,
    String? reason,
  }) async {
    this.requestId = requestId;
    this.decision = decision;
    _requests = const [];
  }
}
