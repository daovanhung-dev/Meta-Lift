import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:metalift_mobile/modules/admin/admin_models.dart';
import 'package:metalift_mobile/modules/admin/shared/controller_support.dart';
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

/// Đọc findings AI, gửi chỉ thị và điều phối hội thoại chat AI streaming chỉ đọc database.
class AdminAiController extends AdminControllerSupport {
  /// Gắn các endpoint findings, chỉ thị, briefing, quản lý phiên và streaming chat AI.
  AdminAiController({
    required this.aiFindingsApi,
    required this.aiInstructionRequestsApi,
    required this.aiInstructionApi,
    required this.aiChatSessionsApi,
    required this.aiChatMessagesApi,
    required this.aiChatSendApi,
    required this.aiChatStreamApi,
    required this.aiChatNotifyApi,
    required this.aiChatBriefingApi,
    required this.aiChatUpdateSessionApi,
    required this.aiChatDeleteSessionApi,
  });

  final GetAdminAiFindingsApi aiFindingsApi;
  final GetAdminAiInstructionRequestsApi aiInstructionRequestsApi;
  final PostAdminAiInstructionApi aiInstructionApi;
  final GetAdminAiChatSessionsApi aiChatSessionsApi;
  final GetAdminAiChatMessagesApi aiChatMessagesApi;
  final PostAdminAiChatMessageApi aiChatSendApi;
  final PostAdminAiChatStreamApi aiChatStreamApi;
  final PostAdminAiChatNotifyApi aiChatNotifyApi;
  final GetAdminAiChatBriefingApi aiChatBriefingApi;
  final PatchAdminAiChatSessionApi aiChatUpdateSessionApi;
  final DeleteAdminAiChatSessionApi aiChatDeleteSessionApi;

  /// Tải lại findings và các yêu cầu chỉ thị đã tồn tại trên backend.
  Future<AdminAiPageData> loadAiPage() async {
    final responses = await readTogether([
      () => aiFindingsApi.call(
        queryParameters: const {'page': 1, 'pageSize': 50},
      ),
      () => aiInstructionRequestsApi.call(
        queryParameters: const {'status': 'WAITING', 'page': 1, 'pageSize': 50},
      ),
      () => aiInstructionRequestsApi.call(
        queryParameters: const {
          'status': 'ANSWERED',
          'page': 1,
          'pageSize': 50,
        },
      ),
    ]);
    return AdminAiPageData(
      findings: adminResponseList(responses[0])
          .map(AdminAiFindingModel.fromJson)
          .toList(),
      requests: adminResponseList(responses[1])
          .map(AdminAiInstructionRequestModel.fromJson)
          .toList(),
      instructionHistory: adminResponseList(responses[2])
          .map(AdminAiInstructionRequestModel.fromJson)
          .toList(),
    );
  }

  /// Tải bản tin điều hành tức thì (KPI sống, cảnh báo, gợi ý động và trạng thái AI).
  Future<AdminAiBriefingModel> loadBriefing() async {
    final data = adminJsonMap(await readData(aiChatBriefingApi.call()));
    return AdminAiBriefingModel.fromJson(data);
  }

  /// Tải danh sách các phiên chat AI gần nhất của Admin hiện tại (ưu tiên phiên đã ghim).
  Future<List<AdminAiChatSessionModel>> loadChatSessions() async {
    final raw = await aiChatSessionsApi.call();
    return adminResponseList(raw)
        .map(AdminAiChatSessionModel.fromJson)
        .toList(growable: false);
  }

  /// Tải toàn bộ tin nhắn trong một phiên chat AI.
  Future<List<AdminAiChatMessageModel>> loadChatMessages(
    String sessionId,
  ) async {
    final data = adminJsonMap(
      await readData(
        aiChatMessagesApi.call(pathParameters: {'sessionId': sessionId}),
      ),
    );
    final rawMessages = data['messages'];
    if (rawMessages is! List) return const [];
    return rawMessages
        .whereType<Map<Object?, Object?>>()
        .map((item) => AdminAiChatMessageModel.fromJson(adminJsonMap(item)))
        .toList(growable: false);
  }

  /// Đổi tên hoặc ghim/bỏ ghim một phiên trò chuyện AI.
  Future<AdminAiChatSessionModel> updateChatSession({
    required String sessionId,
    String? title,
    bool? isPinned,
  }) async {
    final payload = <String, Object?>{
      if (title != null && title.trim().isNotEmpty) 'title': title.trim(),
      'isPinned': ?isPinned,
    };
    final data = adminJsonMap(
      await readData(
        aiChatUpdateSessionApi.call(
          pathParameters: {'sessionId': sessionId},
          data: payload,
        ),
      ),
    );
    return AdminAiChatSessionModel.fromJson(data);
  }

  /// Xóa hẳn một phiên chat AI và toàn bộ tin nhắn bên trong.
  Future<void> deleteChatSession(String sessionId) async {
    await readData(
      aiChatDeleteSessionApi.call(pathParameters: {'sessionId': sessionId}),
    );
  }

  /// Gửi câu hỏi đồng bộ tới AI chỉ đọc database (dùng làm phương án dự phòng).
  Future<AdminAiChatSendResult> sendChatMessage({
    required String message,
    String? sessionId,
    String scope = 'all',
    String? contextNote,
    bool notifyAdmins = false,
    CancelToken? cancelToken,
  }) async {
    final normalized = message.trim();
    if (normalized.isEmpty) {
      throw const AdminApiException('Vui lòng nhập câu hỏi cho Trợ lý AI.');
    }
    final payload = _buildMessagePayload(
      message: normalized,
      sessionId: sessionId,
      scope: scope,
      contextNote: contextNote,
      notifyAdmins: notifyAdmins,
    );
    final data = adminJsonMap(
      await readData(
        aiChatSendApi.call(data: payload, cancelToken: cancelToken),
      ),
    );
    return AdminAiChatSendResult.fromJson(data);
  }

  /// Mở luồng SSE nhận từng mảnh phản hồi AI; tự động chuyển về AD60 nếu proxy từ chối stream.
  Stream<AdminAiStreamEvent> streamChatMessage({
    required String message,
    String? sessionId,
    String scope = 'all',
    String? contextNote,
    bool notifyAdmins = false,
    CancelToken? cancelToken,
  }) async* {
    final normalized = message.trim();
    if (normalized.isEmpty) {
      throw const AdminApiException('Vui lòng nhập câu hỏi cho Trợ lý AI.');
    }
    final payload = _buildMessagePayload(
      message: normalized,
      sessionId: sessionId,
      scope: scope,
      contextNote: contextNote,
      notifyAdmins: notifyAdmins,
    );
    Object? rawResponse;
    try {
      rawResponse = await aiChatStreamApi.call(
        data: payload,
        headers: const {'Accept': 'text/event-stream'},
        cancelToken: cancelToken,
      );
    } on DioException catch (error) {
      if (CancelToken.isCancel(error) || cancelToken?.isCancelled == true) {
        return;
      }
      final fallback = await sendChatMessage(
        message: normalized,
        sessionId: sessionId,
        scope: scope,
        contextNote: contextNote,
        notifyAdmins: notifyAdmins,
        cancelToken: cancelToken,
      );
      yield AdminAiStreamDoneEvent(fallback);
      return;
    }

    if (rawResponse is! ResponseBody) {
      final fallback = await sendChatMessage(
        message: normalized,
        sessionId: sessionId,
        scope: scope,
        contextNote: contextNote,
        notifyAdmins: notifyAdmins,
        cancelToken: cancelToken,
      );
      yield AdminAiStreamDoneEvent(fallback);
      return;
    }

    var receivedDone = false;
    try {
      final lines = rawResponse.stream
          .cast<List<int>>()
          .transform(const Utf8Decoder(allowMalformed: true))
          .transform(const LineSplitter());
      await for (final line in lines) {
        if (cancelToken?.isCancelled == true) return;
        if (!line.startsWith('data:')) continue;
        final rawJson = line.substring(5).trim();
        if (rawJson.isEmpty) continue;
        final parsed = jsonDecode(rawJson);
        if (parsed is! Map) continue;
        final event = _parseStreamEvent(adminJsonMap(parsed));
        if (event == null) continue;
        if (event is AdminAiStreamDoneEvent) {
          receivedDone = true;
        }
        yield event;
      }
    } on DioException catch (error) {
      if (CancelToken.isCancel(error) || cancelToken?.isCancelled == true) {
        return;
      }
      if (!receivedDone) {
        throw toAdminException(error);
      }
    }
    if (!receivedDone && cancelToken?.isCancelled != true) {
      throw const AdminApiException(
        'Kết nối tới Trợ lý AI bị ngắt giữa chừng. Vui lòng thử lại.',
      );
    }
  }

  /// Chuyển một JSON event SSE thành model kiểu mạnh.
  AdminAiStreamEvent? _parseStreamEvent(AdminJson json) {
    final name = (json['event'] ?? '').toString();
    return switch (name) {
      'status' => AdminAiStreamStatusEvent(
        stage: (json['stage'] ?? 'thinking').toString(),
        label: (json['label'] ?? 'Đang xử lý…').toString(),
      ),
      'meta' => AdminAiStreamMetaEvent(
        intent: (json['intent'] ?? 'domain_query').toString(),
        scope: (json['scope'] ?? 'all').toString(),
        dataSources: json['dataSources'] is List
            ? (json['dataSources']! as List)
                  .map((item) => item.toString())
                  .toList(growable: false)
            : const [],
        alerts: json['alerts'] is List
            ? (json['alerts']! as List)
                  .whereType<Map<Object?, Object?>>()
                  .map(
                    (item) =>
                        AdminAiChatAlertModel.fromJson(adminJsonMap(item)),
                  )
                  .toList(growable: false)
            : const [],
        metrics: json['metrics'] is List
            ? (json['metrics']! as List)
                  .whereType<Map<Object?, Object?>>()
                  .map(
                    (item) => AdminAiMetricModel.fromJson(adminJsonMap(item)),
                  )
                  .toList(growable: false)
            : const [],
        actionLinks: json['actionLinks'] is List
            ? (json['actionLinks']! as List)
                  .whereType<Map<Object?, Object?>>()
                  .map(
                    (item) =>
                        AdminAiActionLinkModel.fromJson(adminJsonMap(item)),
                  )
                  .toList(growable: false)
            : const [],
        followUps: json['followUps'] is List
            ? (json['followUps']! as List)
                  .map((item) => item.toString())
                  .toList(growable: false)
            : const [],
      ),
      'delta' => AdminAiStreamDeltaEvent((json['text'] ?? '').toString()),
      'replace' => AdminAiStreamReplaceEvent(
        content: (json['content'] ?? '').toString(),
        usedFallback: json['usedFallback'] == true,
      ),
      'done' => AdminAiStreamDoneEvent(AdminAiChatSendResult.fromJson(json)),
      _ => null,
    };
  }

  /// Đóng gói payload gửi tin nhắn chat AI dùng chung giữa sync và stream.
  Map<String, Object?> _buildMessagePayload({
    required String message,
    String? sessionId,
    required String scope,
    String? contextNote,
    required bool notifyAdmins,
  }) => {
    'message': message,
    'scope': scope,
    'notifyAdmins': notifyAdmins,
    if (sessionId != null && sessionId.isNotEmpty) 'sessionId': sessionId,
    if (contextNote != null && contextNote.trim().isNotEmpty)
      'contextNote': contextNote.trim(),
  };

  /// Gửi một báo cáo AI cụ thể vào hộp thư thông báo của toàn bộ Admin GLOBAL.
  Future<int> notifyChatMessage(String messageId) async {
    final data = adminJsonMap(
      await readData(
        aiChatNotifyApi.call(pathParameters: {'messageId': messageId}),
      ),
    );
    return (data['recipients'] as num?)?.toInt() ?? 0;
  }

  /// Gửi nội dung Admin cho một yêu cầu AI đang chờ.
  Future<void> issueAiInstruction({
    required String requestId,
    required String content,
  }) async {
    final normalizedContent = content.trim();
    if (normalizedContent.isEmpty) {
      throw const AdminApiException('Nội dung chỉ thị không được để trống.');
    }
    final payload = {'content': normalizedContent};
    final operation = 'ai-instruction:$requestId';
    final key = idempotencyKey(operation, payload);
    await readData(
      aiInstructionApi.call(
        pathParameters: {'requestId': requestId},
        data: payload,
        headers: {'Idempotency-Key': key},
      ),
    );
    forgetIdempotencyKey(operation, payload);
  }
}
