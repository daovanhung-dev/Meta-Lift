import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:metalift_mobile/design_system/design_system.dart';
import 'package:metalift_mobile/modules/admin/assignment/controller.dart';
import 'package:metalift_mobile/modules/admin/assignment/model.dart';
import 'package:metalift_mobile/modules/admin/assignment/screen.dart';
import 'package:metalift_mobile/modules/admin/projects/model.dart';

void main() {
  testWidgets('allows assignment without an installation template', (
    tester,
  ) async {
    final controller = _FakeAssignmentController(_assignmentData);
    final router = GoRouter(
      initialLocation: '/home/assignment',
      routes: [
        GoRoute(
          path: '/home',
          builder: (context, state) => const Scaffold(body: Text('Home')),
          routes: [
            GoRoute(
              path: 'assignment',
              builder: (context, state) => AdminAssignmentScreen(
                controller: controller,
                requestId: 'qa-request',
              ),
            ),
          ],
        ),
      ],
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();

    expect(
      find.textContaining('Chưa có mẫu lắp đặt đang áp dụng'),
      findsOneWidget,
    );
    await tester.tap(find.text('QA Technician'));
    await tester.pump();
    await tester.tap(find.text('Xác nhận phân công'));
    await tester.pumpAndSettle();

    expect(controller.assignedTechnicianId, 'qa-technician');
    expect(controller.assignedTemplateId, isNull);
  });

  testWidgets('selects a localized shaft template during first assignment', (
    tester,
  ) async {
    final controller = _FakeAssignmentController(_assignmentDataWithTemplates);
    final router = GoRouter(
      initialLocation: '/home/assignment',
      routes: [
        GoRoute(
          path: '/home',
          builder: (context, state) => const Scaffold(body: Text('Home')),
          routes: [
            GoRoute(
              path: 'assignment',
              builder: (context, state) => AdminAssignmentScreen(
                controller: controller,
                requestId: 'qa-request',
              ),
            ),
          ],
        ),
      ],
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(MlPickerField<String>));
    await tester.pumpAndSettle();

    expect(find.text('Thang kính · vQA-D2'), findsOneWidget);
    expect(find.text('Thang hố gạch · vQA-D2'), findsOneWidget);
    await tester.tap(find.text('Thang kính · vQA-D2'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('QA Technician'));
    await tester.pump();
    await tester.tap(find.text('Xác nhận phân công'));
    await tester.pumpAndSettle();

    expect(controller.assignedTechnicianId, 'qa-technician');
    expect(controller.assignedTemplateId, 'qa-glass-template');
  });
}

const _assignmentData = AdminAssignmentPageData(
  request: AdminProjectRequestModel(
    requestId: 'qa-request',
    projectId: 'qa-project',
    ownerName: 'QA Homeowner',
    address: 'QA synthetic address',
    saleName: 'QA Sale',
    status: 'SUBMITTED',
    ownerDetails: {},
    activeTechnicianName: null,
    activeTechnicianId: null,
  ),
  technicians: [
    AdminTechnicianModel(
      technicianId: 'qa-technician',
      displayName: 'QA Technician',
      activeProjectCount: 0,
      upcomingVisitCount: 0,
      overdueVisitCount: 0,
      feedbackAverage: null,
    ),
  ],
  templates: [],
);

const _assignmentDataWithTemplates = AdminAssignmentPageData(
  request: AdminProjectRequestModel(
    requestId: 'qa-request',
    projectId: 'qa-project',
    ownerName: 'QA Homeowner',
    address: 'QA synthetic address',
    saleName: 'QA Sale',
    status: 'SUBMITTED',
    ownerDetails: {},
    activeTechnicianName: null,
    activeTechnicianId: null,
  ),
  technicians: [
    AdminTechnicianModel(
      technicianId: 'qa-technician',
      displayName: 'QA Technician',
      activeProjectCount: 0,
      upcomingVisitCount: 0,
      overdueVisitCount: 0,
      feedbackAverage: null,
    ),
  ],
  templates: [
    {
      'templateId': 'qa-glass-template',
      'shaftType': 'GLASS',
      'version': 'QA-D2',
    },
    {
      'templateId': 'qa-masonry-template',
      'shaftType': 'MASONRY',
      'version': 'QA-D2',
    },
  ],
);

class _FakeAssignmentController extends Fake
    implements AdminAssignmentController {
  _FakeAssignmentController(this.data);

  final AdminAssignmentPageData data;
  String? assignedTechnicianId;
  String? assignedTemplateId;

  @override
  Future<AdminAssignmentPageData> loadAssignment(String requestId) async =>
      data;

  @override
  Future<void> assignTechnician({
    required String requestId,
    required String technicianId,
    String? reason,
    String? templateId,
  }) async {
    assignedTechnicianId = technicianId;
    assignedTemplateId = templateId;
  }
}
