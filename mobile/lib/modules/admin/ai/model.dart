// ignore_for_file: sort_constructors_first

import '../shared/model.dart';

/// Phát hiện AI đã được backend lưu.
class AdminAiFindingModel {
  /// Tạo finding chuẩn hóa.
  const AdminAiFindingModel({
    required this.findingId,
    required this.summary,
    required this.detectedAt,
    required this.subjectType,
    required this.subjectId,
    required this.requiresInstruction,
  });

  /// ID finding.
  final String findingId;

  /// Tóm tắt phát hiện.
  final String summary;

  /// Thời điểm backend ghi nhận.
  final String? detectedAt;

  /// Loại subject.
  final String subjectType;

  /// ID subject nếu có.
  final String? subjectId;

  /// Có yêu cầu Admin chỉ thị.
  final bool requiresInstruction;

  /// Đọc AIReviewFinding.
  factory AdminAiFindingModel.fromJson(AdminJson json) => AdminAiFindingModel(
    findingId: (json['findingId'] ?? '').toString(),
    summary: (json['summary'] ?? '').toString(),
    detectedAt: adminOptionalString(json['detectedAt']),
    subjectType: (json['subjectType'] ?? '').toString(),
    subjectId: adminOptionalString(json['subjectId']),
    requiresInstruction: json['requiresInstruction'] == true,
  );
}

/// Yêu cầu AI đang chờ hoặc đã nhận chỉ thị.
class AdminAiInstructionRequestModel {
  /// Tạo yêu cầu chỉ thị.
  const AdminAiInstructionRequestModel({
    required this.requestId,
    required this.finding,
    required this.question,
    required this.requestedAt,
    required this.status,
    this.instructionContent,
    this.instructionIssuedAt,
  });

  /// ID request.
  final String requestId;

  /// Finding liên quan.
  final AdminAiFindingModel finding;

  /// Câu hỏi AI gửi Admin.
  final String question;

  /// Thời điểm yêu cầu.
  final String? requestedAt;

  /// WAITING hoặc ANSWERED.
  final String status;

  /// Chỉ thị Admin đã gửi nếu trạng thái là ANSWERED.
  final String? instructionContent;

  /// Thời điểm Admin gửi chỉ thị.
  final String? instructionIssuedAt;

  /// Đọc AIInstructionRequest.
  factory AdminAiInstructionRequestModel.fromJson(AdminJson json) {
    final finding = json['finding'] is Map
        ? adminJsonMap(json['finding'])
        : <String, Object?>{};
    final instruction = json['instruction'] is Map
        ? adminJsonMap(json['instruction'])
        : const <String, Object?>{};
    return AdminAiInstructionRequestModel(
      requestId: (json['requestId'] ?? '').toString(),
      finding: AdminAiFindingModel.fromJson(finding),
      question: (json['question'] ?? '').toString(),
      requestedAt: adminOptionalString(json['requestedAt']),
      status: (json['status'] ?? 'UNKNOWN').toString(),
      instructionContent: adminOptionalString(instruction['content']),
      instructionIssuedAt: adminOptionalString(instruction['issuedAt']),
    );
  }
}

/// Dữ liệu màn Trợ lý AI.
class AdminAiPageData {
  /// Tạo danh sách findings và yêu cầu chỉ thị.
  const AdminAiPageData({
    required this.findings,
    required this.requests,
    required this.instructionHistory,
  });

  /// Findings AI đã ghi nhận.
  final List<AdminAiFindingModel> findings;

  /// Yêu cầu AI đang chờ hoặc đã trả lời.
  final List<AdminAiInstructionRequestModel> requests;

  /// Chỉ thị đã được Admin gửi cho AI.
  final List<AdminAiInstructionRequestModel> instructionHistory;
}

/// Phiên trò chuyện giữa Admin và Trợ lý AI.
class AdminAiChatSessionModel {
  /// Khởi tạo thông tin tóm tắt phiên chat.
  const AdminAiChatSessionModel({
    required this.sessionId,
    required this.title,
    required this.messageCount,
    this.lastMessage,
    this.updatedAt,
  });

  final String sessionId;
  final String title;
  final int messageCount;
  final String? lastMessage;
  final String? updatedAt;

  /// Đọc JSON phiên chat từ API backend.
  factory AdminAiChatSessionModel.fromJson(AdminJson json) =>
      AdminAiChatSessionModel(
        sessionId: (json['sessionId'] ?? '').toString(),
        title: (json['title'] ?? 'Phiên trò chuyện').toString(),
        messageCount: (json['messageCount'] as num?)?.toInt() ?? 0,
        lastMessage: adminOptionalString(json['lastMessage']),
        updatedAt: adminOptionalString(json['updatedAt']),
      );
}

/// Cảnh báo vận hành do AI đọc được từ dữ liệu chỉ đọc.
class AdminAiChatAlertModel {
  /// Khởi tạo cảnh báo hiển thị trong tin nhắn AI.
  const AdminAiChatAlertModel({
    required this.code,
    required this.label,
    required this.count,
    required this.severity,
  });

  final String code;
  final String label;
  final int count;
  final String severity;

  /// Đọc JSON cảnh báo từ API backend.
  factory AdminAiChatAlertModel.fromJson(AdminJson json) =>
      AdminAiChatAlertModel(
        code: (json['code'] ?? '').toString(),
        label: (json['label'] ?? '').toString(),
        count: (json['count'] as num?)?.toInt() ?? 0,
        severity: (json['severity'] ?? 'info').toString(),
      );
}

/// Một tin nhắn trong khung chat giữa Admin và Trợ lý AI.
class AdminAiChatMessageModel {
  /// Khởi tạo tin nhắn đã lưu hoặc mới phản hồi.
  const AdminAiChatMessageModel({
    required this.messageId,
    required this.sessionId,
    required this.sender,
    required this.content,
    required this.dataSources,
    required this.alerts,
    required this.notifiedAdmins,
    this.createdAt,
  });

  final String messageId;
  final String sessionId;
  final String sender;
  final String content;
  final List<String> dataSources;
  final List<AdminAiChatAlertModel> alerts;
  final bool notifiedAdmins;
  final String? createdAt;

  bool get isAssistant => sender.toUpperCase() == 'ASSISTANT';

  /// Đọc JSON tin nhắn chat từ API backend.
  factory AdminAiChatMessageModel.fromJson(AdminJson json) {
    final rawSources = json['dataSources'];
    final sources = rawSources is List
        ? rawSources.map((e) => e.toString()).toList(growable: false)
        : const <String>[];
    final rawAlerts = json['alerts'];
    final alerts = rawAlerts is List
        ? rawAlerts
              .whereType<Map<Object?, Object?>>()
              .map((item) => AdminAiChatAlertModel.fromJson(adminJsonMap(item)))
              .toList(growable: false)
        : const <AdminAiChatAlertModel>[];
    return AdminAiChatMessageModel(
      messageId: (json['messageId'] ?? '').toString(),
      sessionId: (json['sessionId'] ?? '').toString(),
      sender: (json['sender'] ?? 'ASSISTANT').toString(),
      content: (json['content'] ?? '').toString(),
      dataSources: sources,
      alerts: alerts,
      notifiedAdmins: json['notifiedAdmins'] == true,
      createdAt: adminOptionalString(json['createdAt']),
    );
  }
}

/// Kết quả gửi một câu hỏi mới tới Trợ lý AI.
class AdminAiChatSendResult {
  /// Khởi tạo kết quả gồm phiên chat, cặp tin nhắn và số Admin đã nhận thông báo.
  const AdminAiChatSendResult({
    required this.sessionId,
    required this.userMessage,
    required this.assistantMessage,
    required this.usedFallback,
    required this.notifiedAdminsCount,
  });

  final String sessionId;
  final AdminAiChatMessageModel userMessage;
  final AdminAiChatMessageModel assistantMessage;
  final bool usedFallback;
  final int notifiedAdminsCount;
}
