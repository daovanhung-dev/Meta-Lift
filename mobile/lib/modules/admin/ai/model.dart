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
    this.isPinned = false,
    this.lastMessage,
    this.updatedAt,
  });

  final String sessionId;
  final String title;
  final bool isPinned;
  final int messageCount;
  final String? lastMessage;
  final String? updatedAt;

  /// Trả bản sao phiên chat với tiêu đề hoặc trạng thái ghim mới.
  AdminAiChatSessionModel copyWith({String? title, bool? isPinned}) =>
      AdminAiChatSessionModel(
        sessionId: sessionId,
        title: title ?? this.title,
        isPinned: isPinned ?? this.isPinned,
        messageCount: messageCount,
        lastMessage: lastMessage,
        updatedAt: updatedAt,
      );

  /// Đọc JSON phiên chat từ API backend.
  factory AdminAiChatSessionModel.fromJson(AdminJson json) =>
      AdminAiChatSessionModel(
        sessionId: (json['sessionId'] ?? '').toString(),
        title: (json['title'] ?? 'Phiên trò chuyện').toString(),
        isPinned: json['isPinned'] == true,
        messageCount: (json['messageCount'] as num?)?.toInt() ?? 0,
        lastMessage: adminOptionalString(json['lastMessage']),
        updatedAt: adminOptionalString(json['updatedAt']),
      );
}

/// Thẻ KPI số liệu do backend trích xuất trực tiếp từ PostgreSQL chỉ đọc.
class AdminAiMetricModel {
  /// Khởi tạo chỉ số KPI hiển thị trong briefing hoặc tin nhắn AI.
  const AdminAiMetricModel({
    required this.key,
    required this.label,
    required this.value,
    required this.kind,
    this.route,
    this.prompt,
  });

  final String key;
  final String label;
  final String value;
  final String kind;
  final String? route;
  final String? prompt;

  /// Đọc JSON thẻ KPI từ API backend.
  factory AdminAiMetricModel.fromJson(AdminJson json) => AdminAiMetricModel(
    key: (json['key'] ?? '').toString(),
    label: (json['label'] ?? '').toString(),
    value: (json['value'] ?? '0').toString(),
    kind: (json['kind'] ?? 'neutral').toString(),
    route: adminOptionalString(json['route']),
    prompt: adminOptionalString(json['prompt']),
  );
}

/// Nút mở nhanh màn hình hoặc hồ sơ liên quan trực tiếp từ câu trả lời AI.
class AdminAiActionLinkModel {
  /// Khởi tạo liên kết hành động sâu trong ứng dụng.
  const AdminAiActionLinkModel({
    required this.label,
    required this.subtitle,
    required this.route,
    required this.icon,
  });

  final String label;
  final String subtitle;
  final String route;
  final String icon;

  /// Đọc JSON liên kết hành động từ API backend.
  factory AdminAiActionLinkModel.fromJson(AdminJson json) =>
      AdminAiActionLinkModel(
        label: (json['label'] ?? '').toString(),
        subtitle: (json['subtitle'] ?? '').toString(),
        route: (json['route'] ?? '').toString(),
        icon: (json['icon'] ?? 'ai').toString(),
      );
}

/// Cảnh báo vận hành do AI đọc được từ dữ liệu chỉ đọc.
class AdminAiChatAlertModel {
  /// Khởi tạo cảnh báo hiển thị trong tin nhắn AI hoặc bản tin briefing.
  const AdminAiChatAlertModel({
    required this.code,
    required this.label,
    required this.count,
    required this.severity,
    this.route,
    this.icon,
  });

  final String code;
  final String label;
  final int count;
  final String severity;
  final String? route;
  final String? icon;

  /// Đọc JSON cảnh báo từ API backend.
  factory AdminAiChatAlertModel.fromJson(AdminJson json) =>
      AdminAiChatAlertModel(
        code: (json['code'] ?? '').toString(),
        label: (json['label'] ?? '').toString(),
        count: (json['count'] as num?)?.toInt() ?? 0,
        severity: (json['severity'] ?? 'info').toString(),
        route: adminOptionalString(json['route']),
        icon: adminOptionalString(json['icon']),
      );
}

/// Gợi ý câu hỏi động theo đúng tồn đọng thực tế của hệ thống.
class AdminAiSuggestedPromptModel {
  /// Khởi tạo một thẻ gợi ý khởi đầu cuộc trò chuyện.
  const AdminAiSuggestedPromptModel({
    required this.title,
    required this.subtitle,
    required this.prompt,
    required this.scope,
    required this.icon,
  });

  final String title;
  final String subtitle;
  final String prompt;
  final String scope;
  final String icon;

  /// Đọc JSON gợi ý động từ briefing AD65.
  factory AdminAiSuggestedPromptModel.fromJson(AdminJson json) =>
      AdminAiSuggestedPromptModel(
        title: (json['title'] ?? '').toString(),
        subtitle: (json['subtitle'] ?? '').toString(),
        prompt: (json['prompt'] ?? '').toString(),
        scope: (json['scope'] ?? 'all').toString(),
        icon: (json['icon'] ?? 'summary').toString(),
      );
}

/// Trạng thái kết nối mô hình Ollama thực tế trên server.
class AdminAiStatusModel {
  /// Khởi tạo thông tin sẵn sàng của dịch vụ AI.
  const AdminAiStatusModel({
    required this.online,
    required this.loaded,
    required this.model,
  });

  final bool online;
  final bool loaded;
  final String model;

  /// Đọc JSON trạng thái AI từ briefing AD65.
  factory AdminAiStatusModel.fromJson(AdminJson json) => AdminAiStatusModel(
    online: json['online'] == true,
    loaded: json['loaded'] == true,
    model: (json['model'] ?? '').toString(),
  );
}

/// Bản tin điều hành tức thì trả về từ AD65.
class AdminAiBriefingModel {
  /// Khởi tạo briefing mở đầu cho màn Trợ lý AI.
  const AdminAiBriefingModel({
    required this.greeting,
    required this.subtitle,
    required this.generatedAt,
    required this.aiStatus,
    required this.metrics,
    required this.alerts,
    required this.suggestedPrompts,
  });

  final String greeting;
  final String subtitle;
  final String? generatedAt;
  final AdminAiStatusModel aiStatus;
  final List<AdminAiMetricModel> metrics;
  final List<AdminAiChatAlertModel> alerts;
  final List<AdminAiSuggestedPromptModel> suggestedPrompts;

  /// Đọc JSON briefing từ AD65.
  factory AdminAiBriefingModel.fromJson(AdminJson json) {
    final statusMap = json['aiStatus'] is Map
        ? adminJsonMap(json['aiStatus'])
        : const <String, Object?>{};
    final metrics = json['metrics'] is List
        ? (json['metrics']! as List)
              .whereType<Map<Object?, Object?>>()
              .map((item) => AdminAiMetricModel.fromJson(adminJsonMap(item)))
              .toList(growable: false)
        : const <AdminAiMetricModel>[];
    final alerts = json['alerts'] is List
        ? (json['alerts']! as List)
              .whereType<Map<Object?, Object?>>()
              .map((item) => AdminAiChatAlertModel.fromJson(adminJsonMap(item)))
              .toList(growable: false)
        : const <AdminAiChatAlertModel>[];
    final prompts = json['suggestedPrompts'] is List
        ? (json['suggestedPrompts']! as List)
              .whereType<Map<Object?, Object?>>()
              .map(
                (item) =>
                    AdminAiSuggestedPromptModel.fromJson(adminJsonMap(item)),
              )
              .toList(growable: false)
        : const <AdminAiSuggestedPromptModel>[];
    return AdminAiBriefingModel(
      greeting: (json['greeting'] ?? 'Chào Sếp').toString(),
      subtitle: (json['subtitle'] ?? '').toString(),
      generatedAt: adminOptionalString(json['generatedAt']),
      aiStatus: AdminAiStatusModel.fromJson(statusMap),
      metrics: metrics,
      alerts: alerts,
      suggestedPrompts: prompts,
    );
  }
}

/// Một tin nhắn trong khung chat giữa Admin và Trợ lý AI.
class AdminAiChatMessageModel {
  /// Khởi tạo tin nhắn đã lưu hoặc đang nhận streaming.
  const AdminAiChatMessageModel({
    required this.messageId,
    required this.sessionId,
    required this.sender,
    required this.content,
    required this.dataSources,
    required this.alerts,
    required this.notifiedAdmins,
    this.metrics = const [],
    this.actionLinks = const [],
    this.followUps = const [],
    this.metaInfo = const {},
    this.createdAt,
  });

  final String messageId;
  final String sessionId;
  final String sender;
  final String content;
  final List<String> dataSources;
  final List<AdminAiChatAlertModel> alerts;
  final List<AdminAiMetricModel> metrics;
  final List<AdminAiActionLinkModel> actionLinks;
  final List<String> followUps;
  final Map<String, Object?> metaInfo;
  final bool notifiedAdmins;
  final String? createdAt;

  bool get isAssistant => sender.toUpperCase() == 'ASSISTANT';

  String? get scopeTag => adminOptionalString(metaInfo['scope']);

  bool get usedFallback => metaInfo['usedFallback'] == true;

  int? get latencyMs => (metaInfo['latencyMs'] as num?)?.toInt();

  /// Trả bản sao tin nhắn với các trường được cập nhật (dùng cho streaming và notify).
  AdminAiChatMessageModel copyWith({
    String? content,
    List<String>? dataSources,
    List<AdminAiChatAlertModel>? alerts,
    List<AdminAiMetricModel>? metrics,
    List<AdminAiActionLinkModel>? actionLinks,
    List<String>? followUps,
    Map<String, Object?>? metaInfo,
    bool? notifiedAdmins,
  }) => AdminAiChatMessageModel(
    messageId: messageId,
    sessionId: sessionId,
    sender: sender,
    content: content ?? this.content,
    dataSources: dataSources ?? this.dataSources,
    alerts: alerts ?? this.alerts,
    metrics: metrics ?? this.metrics,
    actionLinks: actionLinks ?? this.actionLinks,
    followUps: followUps ?? this.followUps,
    metaInfo: metaInfo ?? this.metaInfo,
    notifiedAdmins: notifiedAdmins ?? this.notifiedAdmins,
    createdAt: createdAt,
  );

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
    final rawMetrics = json['metrics'];
    final metrics = rawMetrics is List
        ? rawMetrics
              .whereType<Map<Object?, Object?>>()
              .map((item) => AdminAiMetricModel.fromJson(adminJsonMap(item)))
              .toList(growable: false)
        : const <AdminAiMetricModel>[];
    final rawLinks = json['actionLinks'];
    final links = rawLinks is List
        ? rawLinks
              .whereType<Map<Object?, Object?>>()
              .map(
                (item) => AdminAiActionLinkModel.fromJson(adminJsonMap(item)),
              )
              .toList(growable: false)
        : const <AdminAiActionLinkModel>[];
    final rawFollowUps = json['followUps'];
    final followUps = rawFollowUps is List
        ? rawFollowUps.map((e) => e.toString()).toList(growable: false)
        : const <String>[];
    final metaInfo = json['metaInfo'] is Map
        ? adminJsonMap(json['metaInfo'])
        : const <String, Object?>{};
    return AdminAiChatMessageModel(
      messageId: (json['messageId'] ?? '').toString(),
      sessionId: (json['sessionId'] ?? '').toString(),
      sender: (json['sender'] ?? 'ASSISTANT').toString(),
      content: (json['content'] ?? '').toString(),
      dataSources: sources,
      alerts: alerts,
      metrics: metrics,
      actionLinks: links,
      followUps: followUps,
      metaInfo: metaInfo,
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
    required this.sessionTitle,
    required this.userMessage,
    required this.assistantMessage,
    required this.usedFallback,
    required this.notifiedAdminsCount,
  });

  final String sessionId;
  final String sessionTitle;
  final AdminAiChatMessageModel userMessage;
  final AdminAiChatMessageModel assistantMessage;
  final bool usedFallback;
  final int notifiedAdminsCount;

  /// Đọc JSON kết quả hoàn tất từ AD60 hoặc sự kiện `done` của AD62.
  factory AdminAiChatSendResult.fromJson(AdminJson data) =>
      AdminAiChatSendResult(
        sessionId: (data['sessionId'] ?? '').toString(),
        sessionTitle: (data['sessionTitle'] ?? '').toString(),
        userMessage: AdminAiChatMessageModel.fromJson(
          adminJsonMap(data['userMessage']),
        ),
        assistantMessage: AdminAiChatMessageModel.fromJson(
          adminJsonMap(data['assistantMessage']),
        ),
        usedFallback: data['usedFallback'] == true,
        notifiedAdminsCount:
            (data['notifiedAdminsCount'] as num?)?.toInt() ?? 0,
      );
}

/// Sự kiện streaming SSE đã chuẩn hóa để màn hình Trợ lý AI cập nhật mượt theo thời gian thực.
sealed class AdminAiStreamEvent {
  /// Khởi tạo lớp cha cho các sự kiện SSE.
  const AdminAiStreamEvent();
}

/// Cập nhật trạng thái xử lý (`reading_db`, `thinking`).
class AdminAiStreamStatusEvent extends AdminAiStreamEvent {
  const AdminAiStreamStatusEvent({required this.stage, required this.label});
  final String stage;
  final String label;
}

/// Trả sớm KPI, nguồn đọc, cảnh báo và liên kết hành động trước khi xong câu trả lời.
class AdminAiStreamMetaEvent extends AdminAiStreamEvent {
  const AdminAiStreamMetaEvent({
    required this.intent,
    required this.scope,
    required this.dataSources,
    required this.alerts,
    required this.metrics,
    required this.actionLinks,
    required this.followUps,
  });

  final String intent;
  final String scope;
  final List<String> dataSources;
  final List<AdminAiChatAlertModel> alerts;
  final List<AdminAiMetricModel> metrics;
  final List<AdminAiActionLinkModel> actionLinks;
  final List<String> followUps;
}

/// Một mảnh văn bản mới do Ollama phát ra.
class AdminAiStreamDeltaEvent extends AdminAiStreamEvent {
  const AdminAiStreamDeltaEvent(this.text);
  final String text;
}

/// Thay thế toàn bộ nội dung đang hiển thị bằng bản chuẩn hóa hoặc fallback theo miền.
class AdminAiStreamReplaceEvent extends AdminAiStreamEvent {
  const AdminAiStreamReplaceEvent({
    required this.content,
    required this.usedFallback,
  });
  final String content;
  final bool usedFallback;
}

/// Kết thúc luồng SSE kèm cặp tin nhắn đã lưu vào PostgreSQL.
class AdminAiStreamDoneEvent extends AdminAiStreamEvent {
  const AdminAiStreamDoneEvent(this.result);
  final AdminAiChatSendResult result;
}
