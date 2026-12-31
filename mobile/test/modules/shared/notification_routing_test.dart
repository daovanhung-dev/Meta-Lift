import 'package:flutter_test/flutter_test.dart';
import 'package:metalift_mobile/modules/shared/notifications/notification_routing.dart';

void main() {
  group('resolveNotificationTargetRoute', () {
    test('điều hướng đầy đủ các loại thông báo Sale (LEAD-06, X-07)', () {
      expect(
        resolveNotificationTargetRoute(
          role: 'SALE',
          referenceType: 'LEAD',
          referenceId: 'lead-1',
        ),
        '/sale/customers/lead-1',
      );
      expect(
        resolveNotificationTargetRoute(
          role: 'SALE',
          referenceType: 'CONVERSATION',
          referenceId: 'conv-1',
        ),
        '/sale/conversation/conv-1',
      );
      expect(
        resolveNotificationTargetRoute(
          role: 'SALE',
          referenceType: 'CONTRACT_REQUEST',
          referenceId: 'req-1',
        ),
        '/sale/contracts/request/req-1',
      );
      expect(
        resolveNotificationTargetRoute(
          role: 'SALE',
          referenceType: 'PROJECT',
          referenceId: 'proj-1',
        ),
        '/sale/handover',
      );
    });

    test('điều hướng đầy đủ các loại thông báo Kỹ thuật', () {
      expect(
        resolveNotificationTargetRoute(
          role: 'TECHNICIAN',
          referenceType: 'VISIT_SCHEDULE',
          referenceId: 'sched-1',
        ),
        '/engineer/schedule-detail/sched-1',
      );
      expect(
        resolveNotificationTargetRoute(
          role: 'ENGINEER',
          referenceType: 'SERVICE_SCHEDULE',
          referenceId: 'svc-1',
        ),
        '/engineer/maintenance/svc-1',
      );
      expect(
        resolveNotificationTargetRoute(
          role: 'TECHNICIAN',
          referenceType: 'SITE_VISIT',
          referenceId: 'visit-1',
        ),
        '/engineer/oh/visit-1',
      );
    });

    test('điều hướng đầy đủ các loại thông báo Admin', () {
      expect(
        resolveNotificationTargetRoute(
          role: 'ADMIN',
          referenceType: 'SITE_VISIT',
          referenceId: 'visit-1',
        ),
        '/admin/location-reviews',
      );
      expect(
        resolveNotificationTargetRoute(
          role: 'ADMIN',
          referenceType: 'SCHEDULE_CHANGE_REQUEST',
          referenceId: 'req-1',
        ),
        '/admin/schedule-changes',
      );
      expect(
        resolveNotificationTargetRoute(
          role: 'ADMIN',
          referenceType: 'PROJECT',
          referenceId: 'proj-1',
        ),
        '/admin/projects/proj-1',
      );
      expect(
        resolveNotificationTargetRoute(
          role: 'ADMIN',
          referenceType: 'AI_INSTRUCTION_REQUEST',
          referenceId: 'ai-1',
        ),
        '/admin/ai?requestId=ai-1',
      );
      expect(
        resolveNotificationTargetRoute(
          role: 'ADMIN',
          referenceType: 'CUSTOMER_REGISTRATION',
          referenceId: 'reg-1',
        ),
        '/admin/leads',
      );
      expect(
        resolveNotificationTargetRoute(
          role: 'ADMIN',
          referenceType: 'AI_CHAT_SESSION',
          referenceId: 'sess-1',
        ),
        '/admin/ai?sessionId=sess-1',
      );
    });

    test('điều hướng thông báo Khách hàng', () {
      expect(
        resolveNotificationTargetRoute(
          role: 'CUSTOMER',
          referenceType: 'PROJECT',
          referenceId: 'proj-1',
        ),
        '/customer/progress/proj-1',
      );
      expect(
        resolveNotificationTargetRoute(
          role: 'CUSTOMER',
          referenceType: 'SERVICE_SCHEDULE',
          referenceId: 'svc-1',
        ),
        '/customer/maintenance',
      );
    });
  });
}
