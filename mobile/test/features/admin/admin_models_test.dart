import 'package:flutter_test/flutter_test.dart';
import 'package:metalift_mobile/modules/admin/admin_models.dart';

void main() {
  group('Admin response models', () {
    test('reads Admin scope and overview counts from backend fields', () {
      final session = AdminSessionModel.fromJson({
        'adminId': 'admin-1',
        'displayName': 'Admin Test',
        'role': 'Admin',
        'adminScope': 'GLOBAL',
      });
      final overview = AdminOverviewModel.fromJson({
        'pendingContractRequests': 2,
        'pendingProjectRequests': 3,
        'pendingScheduleChangeRequests': 4,
        'pendingLocationReviews': 5,
        'waitingAIInstructionRequests': 6,
        'unreadNotifications': 7,
        'projects': {'activeCount': 8, 'overdueCount': 9},
        'asOf': '2026-12-24T10:00:00Z',
      });

      expect(session.adminScope, 'GLOBAL');
      expect(session.role, 'Admin');
      expect(overview.pendingProjectRequests, 3);
      expect(overview.waitingAiInstructions, 6);
      expect(overview.activeProjects, 8);
      expect(overview.overdueProjects, 9);
    });

    test('reads active technician from the project request assignment', () {
      final request = AdminProjectRequestModel.fromJson({
        'requestId': 'request-1',
        'projectId': 'project-1',
        'ownerDetails': {'fullName': 'Chủ nhà', 'address': 'Quận 1'},
        'sale': {'displayName': 'Sale A'},
        'status': 'ASSIGNED',
        'assignment': {
          'technician': {'technicianId': 'tech-1', 'displayName': 'Kỹ thuật A'},
        },
      });

      expect(request.ownerName, 'Chủ nhà');
      expect(request.saleName, 'Sale A');
      expect(request.activeTechnicianId, 'tech-1');
      expect(request.activeTechnicianName, 'Kỹ thuật A');
    });

    test('counts project sites when detail omits siteCount', () {
      final project = AdminProjectModel.fromJson({
        'projectId': 'project-1',
        'stage': 'INITIAL_SURVEY',
        'sites': [
          {'siteId': 'site-1'},
          {'siteId': 'site-2'},
        ],
      });

      expect(project.siteCount, 2);
    });

    test('reads pagination metadata from the registered list envelope', () {
      final page = adminResponsePage({
        'success': true,
        'data': [
          {'id': 'one'},
          {'id': 'two'},
        ],
        'meta': {
          'pagination': {
            'page': 2,
            'pageSize': 10,
            'total': 12,
            'totalPages': 2,
          },
        },
      }, (row) => row['id']! as String);

      expect(page.items, ['one', 'two']);
      expect(page.page, 2);
      expect(page.pageSize, 10);
      expect(page.total, 12);
      expect(page.totalPages, 2);
    });

    test('reads media reference only from communication detail', () {
      final communication = AdminCommunicationModel.fromDetailJson({
        'communicationId': 'call-1',
        'leadId': 'lead-1',
        'channel': 'IN_APP_CALL',
        'occurredAt': '2026-12-24T10:00:00Z',
        'durationSeconds': 42,
        'transcript': 'Transcript',
        'recording': {'available': true, 'mediaRef': 'media-1'},
      });

      expect(communication.recordingAvailable, isTrue);
      expect(communication.audioRef, 'media-1');
      expect(communication.transcript, 'Transcript');
    });

    test('reads nested AI finding for an instruction request', () {
      final request = AdminAiInstructionRequestModel.fromJson({
        'requestId': 'ai-request-1',
        'question': 'Cần xử lý như thế nào?',
        'requestedAt': '2026-12-24T10:00:00Z',
        'status': 'WAITING',
        'finding': {
          'findingId': 'finding-1',
          'summary': 'Có thông tin cần xem xét.',
          'subjectType': 'LEAD',
          'subjectId': 'lead-1',
          'requiresInstruction': true,
        },
        'instruction': {
          'content': 'Kiểm tra lại lịch khảo sát trước khi phản hồi.',
          'issuedAt': '2026-12-24T10:05:00Z',
        },
      });

      expect(request.status, 'WAITING');
      expect(request.finding.findingId, 'finding-1');
      expect(request.finding.requiresInstruction, isTrue);
      expect(
        request.instructionContent,
        'Kiểm tra lại lịch khảo sát trước khi phản hồi.',
      );
      expect(request.instructionIssuedAt, '2026-12-24T10:05:00Z');
    });

    test('keeps backend error messages when the response envelope fails', () {
      expect(
        () => adminResponseData({
          'success': false,
          'message': 'Phạm vi Admin không hợp lệ.',
        }),
        throwsA(
          isA<AdminApiException>().having(
            (error) => error.message,
            'message',
            'Phạm vi Admin không hợp lệ.',
          ),
        ),
      );
    });
  });
}
