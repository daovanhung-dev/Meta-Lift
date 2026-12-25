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
