import 'package:flutter_test/flutter_test.dart';
import 'package:metalift_mobile/modules/admin/ai/controller.dart';
import 'package:metalift_mobile/services/metalift_backend/get_admin_ai_chat_messages_api.dart';
import 'package:metalift_mobile/services/metalift_backend/get_admin_ai_chat_sessions_api.dart';
import 'package:metalift_mobile/services/metalift_backend/get_admin_ai_findings_api.dart';
import 'package:metalift_mobile/services/metalift_backend/get_admin_ai_instruction_requests_api.dart';
import 'package:metalift_mobile/services/metalift_backend/post_admin_ai_chat_message_api.dart';
import 'package:metalift_mobile/services/metalift_backend/post_admin_ai_chat_notify_api.dart';
import 'package:metalift_mobile/services/metalift_backend/post_admin_ai_instruction_api.dart';
import 'package:mocktail/mocktail.dart';

class _MockFindingsApi extends Mock implements GetAdminAiFindingsApi {}

class _MockRequestsApi extends Mock
    implements GetAdminAiInstructionRequestsApi {}

class _MockInstructionApi extends Mock implements PostAdminAiInstructionApi {}

class _MockChatSessionsApi extends Mock implements GetAdminAiChatSessionsApi {}

class _MockChatMessagesApi extends Mock implements GetAdminAiChatMessagesApi {}

class _MockChatSendApi extends Mock implements PostAdminAiChatMessageApi {}

class _MockChatNotifyApi extends Mock implements PostAdminAiChatNotifyApi {}

void main() {
  late AdminAiController controller;
  late _MockChatSessionsApi sessionsApi;
  late _MockChatSendApi sendApi;
  late _MockChatNotifyApi notifyApi;

  setUp(() {
    sessionsApi = _MockChatSessionsApi();
    sendApi = _MockChatSendApi();
    notifyApi = _MockChatNotifyApi();
    controller = AdminAiController(
      aiFindingsApi: _MockFindingsApi(),
      aiInstructionRequestsApi: _MockRequestsApi(),
      aiInstructionApi: _MockInstructionApi(),
      aiChatSessionsApi: sessionsApi,
      aiChatMessagesApi: _MockChatMessagesApi(),
      aiChatSendApi: sendApi,
      aiChatNotifyApi: notifyApi,
    );
  });

  test('gửi câu hỏi chat AI và đọc nguồn dữ liệu + cảnh báo đúng', () async {
    when(() => sendApi.call(data: any(named: 'data'))).thenAnswer(
      (_) async => {
        'success': true,
        'data': {
          'sessionId': 'sess-1',
          'usedFallback': false,
          'notifiedAdminsCount': 1,
          'userMessage': {
            'messageId': 'm-1',
            'sessionId': 'sess-1',
            'sender': 'ADMIN',
            'content': 'Tổng quan hôm nay',
            'dataSources': <String>[],
            'alerts': <Map<String, Object?>>[],
            'notifiedAdmins': false,
          },
          'assistantMessage': {
            'messageId': 'm-2',
            'sessionId': 'sess-1',
            'sender': 'ASSISTANT',
            'content': 'Có 1 khách đăng ký chờ duyệt.',
            'dataSources': ['Tổng quan hệ thống'],
            'alerts': [
              {
                'code': 'pending_registrations',
                'label': 'Khách tự đăng ký chờ duyệt',
                'count': 1,
                'severity': 'warning',
              },
            ],
            'notifiedAdmins': true,
          },
        },
      },
    );

    final result = await controller.sendChatMessage(
      message: 'Tổng quan hôm nay',
    );
    expect(result.sessionId, 'sess-1');
    expect(result.assistantMessage.dataSources, ['Tổng quan hệ thống']);
    expect(result.assistantMessage.alerts.single.count, 1);
    expect(result.notifiedAdminsCount, 1);
  });

  test('gửi thông báo Admin từ một tin nhắn AI cụ thể', () async {
    when(() => notifyApi.call(pathParameters: {'messageId': 'm-2'})).thenAnswer(
      (_) async => {
        'success': true,
        'data': {'messageId': 'm-2', 'notifiedAdmins': true, 'recipients': 2},
      },
    );

    final recipients = await controller.notifyChatMessage('m-2');
    expect(recipients, 2);
  });
}
