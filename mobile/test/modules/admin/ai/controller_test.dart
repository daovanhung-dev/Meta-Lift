import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:metalift_mobile/design_system/design_system.dart';
import 'package:metalift_mobile/modules/admin/ai/controller.dart';
import 'package:metalift_mobile/modules/admin/ai/model.dart';
import 'package:metalift_mobile/modules/admin/ai/widgets/ai_rich_text.dart';
import 'package:metalift_mobile/services/metalift_backend/delete_admin_ai_chat_session_api.dart';
import 'package:metalift_mobile/services/metalift_backend/get_admin_ai_chat_briefing_api.dart';
import 'package:metalift_mobile/services/metalift_backend/get_admin_ai_chat_messages_api.dart';
import 'package:metalift_mobile/services/metalift_backend/get_admin_ai_chat_sessions_api.dart';
import 'package:metalift_mobile/services/metalift_backend/get_admin_ai_findings_api.dart';
import 'package:metalift_mobile/services/metalift_backend/get_admin_ai_instruction_requests_api.dart';
import 'package:metalift_mobile/services/metalift_backend/patch_admin_ai_chat_session_api.dart';
import 'package:metalift_mobile/services/metalift_backend/post_admin_ai_chat_message_api.dart';
import 'package:metalift_mobile/services/metalift_backend/post_admin_ai_chat_notify_api.dart';
import 'package:metalift_mobile/services/metalift_backend/post_admin_ai_chat_stream_api.dart';
import 'package:metalift_mobile/services/metalift_backend/post_admin_ai_instruction_api.dart';
import 'package:mocktail/mocktail.dart';

class _MockFindingsApi extends Mock implements GetAdminAiFindingsApi {}

class _MockRequestsApi extends Mock
    implements GetAdminAiInstructionRequestsApi {}

class _MockInstructionApi extends Mock implements PostAdminAiInstructionApi {}

class _MockChatSessionsApi extends Mock implements GetAdminAiChatSessionsApi {}

class _MockChatMessagesApi extends Mock implements GetAdminAiChatMessagesApi {}

class _MockChatSendApi extends Mock implements PostAdminAiChatMessageApi {}

class _MockChatStreamApi extends Mock implements PostAdminAiChatStreamApi {}

class _MockChatNotifyApi extends Mock implements PostAdminAiChatNotifyApi {}

class _MockChatBriefingApi extends Mock implements GetAdminAiChatBriefingApi {}

class _MockChatUpdateSessionApi extends Mock
    implements PatchAdminAiChatSessionApi {}

class _MockChatDeleteSessionApi extends Mock
    implements DeleteAdminAiChatSessionApi {}

void main() {
  late AdminAiController controller;
  late _MockChatSessionsApi sessionsApi;
  late _MockChatSendApi sendApi;
  late _MockChatStreamApi streamApi;
  late _MockChatNotifyApi notifyApi;
  late _MockChatBriefingApi briefingApi;
  late _MockChatUpdateSessionApi updateSessionApi;
  late _MockChatDeleteSessionApi deleteSessionApi;

  setUp(() {
    sessionsApi = _MockChatSessionsApi();
    sendApi = _MockChatSendApi();
    streamApi = _MockChatStreamApi();
    notifyApi = _MockChatNotifyApi();
    briefingApi = _MockChatBriefingApi();
    updateSessionApi = _MockChatUpdateSessionApi();
    deleteSessionApi = _MockChatDeleteSessionApi();
    controller = AdminAiController(
      aiFindingsApi: _MockFindingsApi(),
      aiInstructionRequestsApi: _MockRequestsApi(),
      aiInstructionApi: _MockInstructionApi(),
      aiChatSessionsApi: sessionsApi,
      aiChatMessagesApi: _MockChatMessagesApi(),
      aiChatSendApi: sendApi,
      aiChatStreamApi: streamApi,
      aiChatNotifyApi: notifyApi,
      aiChatBriefingApi: briefingApi,
      aiChatUpdateSessionApi: updateSessionApi,
      aiChatDeleteSessionApi: deleteSessionApi,
    );
  });

  test('gửi câu hỏi chat AI đồng bộ và đọc payload cấu trúc đúng', () async {
    when(() => sendApi.call(data: any(named: 'data'))).thenAnswer(
      (_) async => {
        'success': true,
        'data': {
          'sessionId': 'sess-1',
          'sessionTitle': 'Tổng quan hôm nay',
          'usedFallback': false,
          'notifiedAdminsCount': 0,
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
            'content': 'Dạ thưa Sếp, có 1 khách đăng ký chờ duyệt.',
            'dataSources': ['Tổng quan hệ thống'],
            'alerts': [
              {
                'code': 'pending_registrations',
                'label': 'Khách tự đăng ký chờ duyệt',
                'count': 1,
                'severity': 'warning',
                'route': '/admin/leads',
              },
            ],
            'metrics': [
              {
                'key': 'active_projects',
                'label': 'Dự án đang chạy',
                'value': '2',
                'kind': 'info',
                'route': '/admin/projects',
              },
            ],
            'actionLinks': [
              {
                'label': 'Quản lý Lead',
                'subtitle': 'Mở ngay',
                'route': '/admin/leads',
                'icon': 'leads',
              },
            ],
            'followUps': ['Xem hiệu suất Sale'],
            'notifiedAdmins': false,
          },
        },
      },
    );

    final result = await controller.sendChatMessage(
      message: 'Tổng quan hôm nay',
    );
    expect(result.sessionId, 'sess-1');
    expect(result.assistantMessage.dataSources, ['Tổng quan hệ thống']);
    expect(result.assistantMessage.alerts.single.route, '/admin/leads');
    expect(result.assistantMessage.metrics.single.value, '2');
    expect(result.assistantMessage.followUps, ['Xem hiệu suất Sale']);
    expect(result.notifiedAdminsCount, 0);
  });

  test('parse luồng SSE streamChatMessage theo đúng thứ tự sự kiện', () async {
    final sse = [
      'data: ${jsonEncode({'event': 'status', 'stage': 'reading_db', 'label': 'Đang đọc...'})}',
      'data: ${jsonEncode({
        'event': 'meta',
        'intent': 'daily_briefing',
        'scope': 'all',
        'dataSources': ['Tổng quan'],
        'alerts': <Object>[],
        'metrics': <Object>[],
        'actionLinks': <Object>[],
        'followUps': ['Hỏi tiếp'],
      })}',
      'data: ${jsonEncode({'event': 'delta', 'text': 'Dạ thưa Sếp, '})}',
      'data: ${jsonEncode({'event': 'delta', 'text': 'ổn định ạ.'})}',
      'data: ${jsonEncode({
        'event': 'done',
        'sessionId': 'sess-9',
        'sessionTitle': 'Báo cáo',
        'usedFallback': false,
        'notifiedAdminsCount': 0,
        'userMessage': {'messageId': 'u-1', 'sessionId': 'sess-9', 'sender': 'ADMIN', 'content': 'Báo cáo', 'dataSources': <Object>[], 'alerts': <Object>[], 'notifiedAdmins': false},
        'assistantMessage': {
          'messageId': 'a-1',
          'sessionId': 'sess-9',
          'sender': 'ASSISTANT',
          'content': 'Dạ thưa Sếp, ổn định ạ.',
          'dataSources': ['Tổng quan'],
          'alerts': <Object>[],
          'notifiedAdmins': false,
        },
      })}',
      '',
    ].join('\n');

    final streamBytes = Stream<Uint8List>.value(
      Uint8List.fromList(utf8.encode(sse)),
    );
    when(
      () => streamApi.call(
        data: any(named: 'data'),
        headers: any(named: 'headers'),
        cancelToken: any(named: 'cancelToken'),
      ),
    ).thenAnswer((_) async => ResponseBody(streamBytes, 200));

    final events = await controller
        .streamChatMessage(message: 'Báo cáo')
        .toList();
    expect(events.length, 5);
    expect(events[0], isA<AdminAiStreamStatusEvent>());
    expect(events[1], isA<AdminAiStreamMetaEvent>());
    expect((events[2] as AdminAiStreamDeltaEvent).text, 'Dạ thưa Sếp, ');
    expect((events[3] as AdminAiStreamDeltaEvent).text, 'ổn định ạ.');
    expect((events[4] as AdminAiStreamDoneEvent).result.sessionId, 'sess-9');
  });

  test(
    'briefing, cập nhật phiên, xóa phiên và notify hoạt động đúng',
    () async {
      when(() => briefingApi.call()).thenAnswer(
        (_) async => {
          'success': true,
          'data': {
            'greeting': 'Chào buổi chiều Sếp',
            'subtitle': 'Ổn định',
            'aiStatus': {
              'online': true,
              'loaded': true,
              'model': 'qwen2.5:1.5b',
            },
            'metrics': <Object>[],
            'alerts': <Object>[],
            'suggestedPrompts': <Object>[],
          },
        },
      );
      when(
        () => updateSessionApi.call(
          pathParameters: {'sessionId': 'sess-1'},
          data: {'title': 'Phiên VIP', 'isPinned': true},
        ),
      ).thenAnswer(
        (_) async => {
          'success': true,
          'data': {
            'sessionId': 'sess-1',
            'title': 'Phiên VIP',
            'isPinned': true,
          },
        },
      );
      when(() => deleteSessionApi.call(pathParameters: {'sessionId': 'sess-1'}))
          .thenAnswer(
            (_) async => {
              'success': true,
              'data': {'sessionId': 'sess-1', 'deleted': true},
            },
          );
      when(
        () => notifyApi.call(pathParameters: {'messageId': 'm-2'}),
      ).thenAnswer(
        (_) async => {
          'success': true,
          'data': {'messageId': 'm-2', 'notifiedAdmins': true, 'recipients': 2},
        },
      );

      final briefing = await controller.loadBriefing();
      expect(briefing.greeting, 'Chào buổi chiều Sếp');
      expect(briefing.aiStatus.online, isTrue);

      final updated = await controller.updateChatSession(
        sessionId: 'sess-1',
        title: 'Phiên VIP',
        isPinned: true,
      );
      expect(updated.title, 'Phiên VIP');
      expect(updated.isPinned, isTrue);

      await controller.deleteChatSession('sess-1');
      verify(
        () => deleteSessionApi.call(pathParameters: {'sessionId': 'sess-1'}),
      ).called(1);

      final recipients = await controller.notifyChatMessage('m-2');
      expect(recipients, 2);
    },
  );

  testWidgets('AiRichText hiển thị Markdown đậm và danh sách sạch', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: MlThemeFactory.light(),
        home: const Scaffold(
          body: AiRichText(
            content:
                '### Tổng quan\n- Dự án đang chạy: **3**\n1. Ưu tiên duyệt GPS',
          ),
        ),
      ),
    );

    expect(
      find.textContaining('Tổng quan', findRichText: true),
      findsOneWidget,
    );
    expect(
      find.textContaining('Dự án đang chạy: 3', findRichText: true),
      findsOneWidget,
    );
    expect(find.text('1.'), findsOneWidget);
  });
}
