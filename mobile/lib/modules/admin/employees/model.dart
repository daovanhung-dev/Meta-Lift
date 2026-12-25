// ignore_for_file: sort_constructors_first

import '../shared/model.dart';

/// Nhân sự dùng trong danh sách Admin.
class AdminEmployeeModel {
  /// Tạo một dòng nhân sự chuẩn hóa.
  const AdminEmployeeModel({
    required this.employeeId,
    required this.displayName,
    required this.role,
    required this.isActive,
    required this.phoneMasked,
    this.averageScore,
    this.scoreCount = 0,
    this.activeProjectCount = 0,
    this.upcomingVisitCount = 0,
    this.overdueVisitCount = 0,
  });

  /// ID opaque của nhân sự.
  final String employeeId;

  /// Tên hiển thị.
  final String displayName;

  /// SALE hoặc TECHNICIAN.
  final String role;

  /// Tình trạng tài khoản.
  final bool isActive;

  /// Số điện thoại đã che.
  final String? phoneMasked;

  /// Điểm thật từ Sale hoặc Kỹ thuật API.
  final double? averageScore;

  /// Số mẫu dùng để tính điểm.
  final int scoreCount;

  /// Số dự án đang chạy.
  final int activeProjectCount;

  /// Số lịch kỹ thuật sắp tới.
  final int upcomingVisitCount;

  /// Số lịch kỹ thuật đã quá hạn.
  final int overdueVisitCount;
}

/// Chi tiết account nhân viên và các chỉ số hoạt động.
class AdminEmployeeDetailModel {
  /// Tạo hồ sơ nhân sự.
  const AdminEmployeeDetailModel({
    required this.employeeId,
    required this.displayName,
    required this.role,
    required this.isActive,
    required this.phone,
    required this.performance,
    required this.workload,
  });

  /// ID opaque.
  final String employeeId;

  /// Tên hiển thị.
  final String displayName;

  /// SALE hoặc TECHNICIAN.
  final String role;

  /// Tình trạng account.
  final bool isActive;

  /// Điện thoại theo quyền Admin.
  final String? phone;

  /// Chỉ số hiệu suất backend.
  final AdminJson performance;

  /// Khối lượng công việc backend.
  final AdminJson workload;

  /// Đọc chi tiết account và nested summaries.
  factory AdminEmployeeDetailModel.fromJson(AdminJson json) =>
      AdminEmployeeDetailModel(
        employeeId: (json['employeeId'] ?? '').toString(),
        displayName: (json['displayName'] ?? '').toString(),
        role: (json['role'] ?? '').toString(),
        isActive: json['isActive'] == true,
        phone: adminOptionalString(json['phone']),
        performance: json['performanceSummary'] is Map
            ? adminJsonMap(json['performanceSummary'])
            : const {},
        workload: json['workloadSummary'] is Map
            ? adminJsonMap(json['workloadSummary'])
            : const {},
      );
}

/// Một đánh giá chăm sóc Sale do AI đã hoàn tất.
class AdminCareEvaluationModel {
  /// Tạo đánh giá Sale chuẩn hóa.
  const AdminCareEvaluationModel({
    required this.evaluationId,
    required this.leadId,
    required this.score,
    required this.maxScore,
    required this.passed,
    required this.evaluatedAt,
  });

  /// ID đánh giá.
  final String evaluationId;

  /// Lead liên quan.
  final String leadId;

  /// Điểm nhận được.
  final double score;

  /// Điểm tối đa.
  final double maxScore;

  /// Đạt ngưỡng nghiệp vụ.
  final bool passed;

  /// Thời điểm đánh giá.
  final String? evaluatedAt;

  /// Đọc CareEvaluation.
  factory AdminCareEvaluationModel.fromJson(AdminJson json) =>
      AdminCareEvaluationModel(
        evaluationId: (json['evaluationId'] ?? '').toString(),
        leadId: (json['leadId'] ?? '').toString(),
        score: adminOptionalDouble(json['score']) ?? 0,
        maxScore: adminOptionalDouble(json['maxScore']) ?? 100,
        passed: json['passed'] == true,
        evaluatedAt: adminOptionalString(json['evaluatedAt']),
      );
}

/// Cuộc gọi Sale có thể mở chi tiết và nghe bản ghi đã cấp quyền.
class AdminCommunicationModel {
  /// Tạo dòng giao tiếp.
  const AdminCommunicationModel({
    required this.communicationId,
    required this.leadId,
    required this.channel,
    required this.occurredAt,
    required this.durationSeconds,
    required this.recordingAvailable,
    this.transcript,
    this.audioRef,
  });

  /// ID giao tiếp.
  final String communicationId;

  /// ID Lead liên quan.
  final String leadId;

  /// PHONE, IN_APP_CALL hoặc loại khác từ backend.
  final String channel;

  /// Thời điểm gọi.
  final String? occurredAt;

  /// Độ dài cuộc gọi.
  final int? durationSeconds;

  /// Backend xác nhận có ghi âm.
  final bool recordingAvailable;

  /// Bản ghi transcript nếu đã có.
  final String? transcript;

  /// Reference riêng tư, chỉ lấy từ endpoint chi tiết.
  final String? audioRef;

  /// Đọc hàng communications list.
  factory AdminCommunicationModel.fromListJson(AdminJson json) =>
      AdminCommunicationModel(
        communicationId: (json['communicationId'] ?? '').toString(),
        leadId: (json['leadId'] ?? '').toString(),
        channel: (json['channel'] ?? '').toString(),
        occurredAt: adminOptionalString(json['occurredAt']),
        durationSeconds: json['durationSeconds'] is num
            ? adminInt(json['durationSeconds'])
            : null,
        recordingAvailable: json['recordingAvailable'] == true,
      );

  /// Đọc communication detail, lấy reference audio lồng trong recording.
  factory AdminCommunicationModel.fromDetailJson(AdminJson json) {
    final recording = json['recording'] is Map
        ? adminJsonMap(json['recording'])
        : const <String, Object?>{};
    return AdminCommunicationModel(
      communicationId: (json['communicationId'] ?? '').toString(),
      leadId: (json['leadId'] ?? '').toString(),
      channel: (json['channel'] ?? '').toString(),
      occurredAt: adminOptionalString(json['occurredAt']),
      durationSeconds: json['durationSeconds'] is num
          ? adminInt(json['durationSeconds'])
          : null,
      recordingAvailable: recording['available'] == true,
      transcript: adminOptionalString(json['transcript']),
      audioRef: adminOptionalString(recording['mediaRef']),
    );
  }
}

/// Dữ liệu đã tải cho màn chi tiết nhân sự.
class AdminEmployeePageData {
  /// Tạo dữ liệu màn chi tiết theo role nhân viên.
  const AdminEmployeePageData({
    required this.employee,
    this.careEvaluations = const [],
    this.communications = const [],
    this.visitFeedback = const [],
  });

  /// Hồ sơ nhân viên.
  final AdminEmployeeDetailModel employee;

  /// Đánh giá chăm sóc Sale.
  final List<AdminCareEvaluationModel> careEvaluations;

  /// Cuộc gọi Sale.
  final List<AdminCommunicationModel> communications;

  /// Đánh giá buổi làm việc Kỹ thuật.
  final List<AdminVisitFeedbackModel> visitFeedback;
}

/// Đánh giá khách hàng với kỹ thuật.
class AdminVisitFeedbackModel {
  /// Tạo đánh giá buổi làm việc.
  const AdminVisitFeedbackModel({
    required this.rating,
    required this.comment,
    required this.submittedAt,
  });

  /// Số sao từ 1 đến 5.
  final int rating;

  /// Nhận xét khách hàng.
  final String? comment;

  /// Thời điểm gửi.
  final String? submittedAt;

  /// Đọc VisitFeedback.
  factory AdminVisitFeedbackModel.fromJson(AdminJson json) =>
      AdminVisitFeedbackModel(
        rating: adminInt(json['rating']),
        comment: adminOptionalString(json['comment']),
        submittedAt: adminOptionalString(json['submittedAt']),
      );
}

/// Dữ liệu của màn Nhân sự theo filter hiện tại.
class AdminEmployeesPageData {
  /// Tạo dữ liệu danh sách nhân sự.
  const AdminEmployeesPageData({
    required this.employees,
    required this.saleAverage,
    required this.technicianAverage,
  });

  /// Danh sách nhân sự đã ghép dữ liệu thật từ API.
  final AdminPage<AdminEmployeeModel> employees;

  /// Điểm Sale trung bình có trọng số theo số đánh giá.
  final double? saleAverage;

  /// Số sao Kỹ thuật trung bình có trọng số.
  final double? technicianAverage;
}
