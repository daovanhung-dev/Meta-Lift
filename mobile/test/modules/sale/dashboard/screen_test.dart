import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:metalift_mobile/modules/sale/dashboard/controller.dart';
import 'package:metalift_mobile/modules/sale/dashboard/model.dart';
import 'package:metalift_mobile/modules/sale/dashboard/screen.dart';
import 'package:metalift_mobile/modules/shared/workspace_navigation_selection_scope.dart';

void main() {
  testWidgets('refreshes Sale overview when returning to its tab', (
    tester,
  ) async {
    final controller = _FakeSaleDashboardController();
    final selectedBranch = ValueNotifier<int>(0);

    await tester.pumpWidget(
      MaterialApp(
        home: ValueListenableBuilder<int>(
          valueListenable: selectedBranch,
          builder: (context, branch, _) => WorkspaceNavigationSelectionScope(
            selectedBranch: branch,
            child: SaleDashboardScreen(
              controller: controller,
              onOpenHandover: () {},
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(controller.loadCount, 1);
    expect(find.text('Lịch ký sắp tới'), findsOneWidget);
    expect(find.text('0'), findsOneWidget);

    selectedBranch.value = 2;
    await tester.pumpAndSettle();
    selectedBranch.value = 0;
    await tester.pumpAndSettle();

    expect(controller.loadCount, 2);
    expect(find.text('1'), findsOneWidget);
    selectedBranch.dispose();
  });
}

class _FakeSaleDashboardController extends Fake
    implements SaleDashboardController {
  int loadCount = 0;

  @override
  Future<SaleDashboardModel> loadFeature(
    String endpointKey, {
    Map<String, String> pathParameters = const {},
    Map<String, Object?>? queryParameters,
  }) async {
    loadCount++;
    return SaleDashboardModel(data: {'upcomingSigningRecords': loadCount - 1});
  }
}
