import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:metalift_mobile/modules/admin/admin_models.dart';
import 'package:metalift_mobile/modules/admin/notifications/controller.dart';
import 'package:metalift_mobile/modules/admin/notifications/screen.dart';

void main() {
  testWidgets('opens the linked AI request after marking its notice read', (
    tester,
  ) async {
    final controller = _FakeNotificationsController([
      const AdminNotificationModel(
        notificationId: 'notice-034',
        kind: 'AI_INSTRUCTION_REQUEST',
        message: 'Cần xem lại nội dung chăm sóc khách hàng.',
        createdAt: '2026-12-30T02:38:00Z',
        isRead: false,
        relatedEntityType: 'AI_INSTRUCTION_REQUEST',
        relatedEntityId: 'request-034',
      ),
    ]);
    final router = GoRouter(
      initialLocation: '/admin/notifications',
      routes: [
        GoRoute(
          path: '/admin/notifications',
          builder: (context, state) => Scaffold(
            body: AdminNotificationsScreen(
              controller: controller,
              session: const AdminSessionModel(
                adminId: 'admin-qa',
                displayName: 'Admin QA',
                role: 'Admin',
                adminScope: 'GLOBAL',
              ),
            ),
          ),
        ),
        GoRoute(
          path: '/admin/ai',
          builder: (context, state) => Scaffold(
            body: Text('Yêu cầu AI ${state.uri.queryParameters['requestId']}'),
          ),
        ),
      ],
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cần xem lại nội dung chăm sóc khách hàng.'));
    await tester.pumpAndSettle();

    expect(controller.markedReadIds, ['notice-034']);
    expect(find.text('Yêu cầu AI request-034'), findsOneWidget);
  });
}

class _FakeNotificationsController implements AdminNotificationsController {
  _FakeNotificationsController(this.notifications);

  final List<AdminNotificationModel> notifications;
  final List<String> markedReadIds = [];

  @override
  Future<List<AdminNotificationModel>> loadNotifications() async =>
      notifications;

  @override
  Future<void> markNotificationRead(String notificationId) async {
    markedReadIds.add(notificationId);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
