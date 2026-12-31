import 'package:metalift_mobile/modules/admin/admin_models.dart';
import 'package:metalift_mobile/modules/admin/shared/controller_support.dart';
import 'package:metalift_mobile/services/metalift_backend/get_admin_ai_chat_messages_api.dart';
import 'package:metalift_mobile/services/metalift_backend/get_admin_ai_chat_sessions_api.dart';
import 'package:metalift_mobile/services/metalift_backend/get_admin_ai_findings_api.dart';
import 'package:metalift_mobile/services/metalift_backend/get_admin_ai_instruction_requests_api.dart';
import 'package:metalift_mobile/services/metalift_backend/post_admin_ai_chat_message_api.dart';
import 'package:metalift_mobile/services/metalift_backend/post_admin_ai_chat_notify_api.dart';
import 'package:metalift_mobile/services/metalift_backend/post_admin_ai_instruction_api.dart';

/// Đọc findings AI, gửi chỉ thị và điều phối hội thoại chat AI chỉ đọc database.
class AdminAiController extends AdminControllerSupport {
  /// Gắn endpoint findings, requests, instructions và chat AI.
  AdminAiController({
    required this.aiFindingsApi,
    required this.aiInstructionRequestsApi,
    required this.aiInstructionApi,
    required this.aiChatSessionsApi,
    required this.aiChatMessagesApi,
    required this.aiChatSendApi,
    required this.aiChatNotifyApi,
  });

  final GetAdminAiFindingsApi aiFindingsApi;
  final GetAdminAiInstructionRequestsApi aiInstructionRequestsApi;
  final PostAdminAiInstructionApi aiInstructionApi;
  final GetAdminAiChatSessionsApi aiChatSessionsApi;
  final GetAdminAiChatMessagesApi aiChatMessagesApi;
  final PostAdminAiChatMessageApi aiChatSendApi;
  final PostAdminAiChatNotifyApi aiChatNotifyApi;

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

  /// Tải danh sách các phiên chat AI gần nhất của Admin hiện tại.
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

  /// Gửi câu hỏi tiếng Việt tới AI chỉ đọc database và nhận phản hồi.
  Future<AdminAiChatSendResult> sendChatMessage({
    required String message,
    String? sessionId,
    bool notifyAdmins = false,
  }) async {
    final normalized = message.trim();
    if (normalized.isEmpty) {
      throw const AdminApiException('Vui lòng nhập câu hỏi cho Trợ lý AI.');
    }
    final payload = <String, Object?>{
      'message': normalized,
      'notifyAdmins': notifyAdmins,
      if (sessionId != null && sessionId.isNotEmpty) 'sessionId': sessionId,
    };
    final data = adminJsonMap(
      await readData(aiChatSendApi.call(data: payload)),
    );
    return AdminAiChatSendResult(
      sessionId: (data['sessionId'] ?? '').toString(),
      userMessage: AdminAiChatMessageModel.fromJson(
        adminJsonMap(data['userMessage']),
      ),
      assistantMessage: AdminAiChatMessageModel.fromJson(
        adminJsonMap(data['assistantMessage']),
      ),
      usedFallback: data['usedFallback'] == true,
      notifiedAdminsCount: (data['notifiedAdminsCount'] as num?)?.toInt() ?? 0,
    );
  }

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
