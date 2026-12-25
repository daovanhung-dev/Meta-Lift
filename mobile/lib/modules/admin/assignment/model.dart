// ignore_for_file: sort_constructors_first

import '../projects/model.dart';
import '../shared/model.dart';

/// Kỹ thuật có thể được giao dự án.
class AdminTechnicianModel {
  /// Tạo lựa chọn kỹ thuật.
  const AdminTechnicianModel({
    required this.technicianId,
    required this.displayName,
    required this.activeProjectCount,
    required this.upcomingVisitCount,
    required this.overdueVisitCount,
    required this.feedbackAverage,
  });

  /// ID opaque kỹ thuật.
  final String technicianId;

  /// Tên hiển thị.
  final String displayName;

  /// Số dự án đang phụ trách.
  final int activeProjectCount;

  /// Số lịch sắp tới.
  final int upcomingVisitCount;

  /// Số lịch quá hạn.
  final int overdueVisitCount;

  /// Điểm phản hồi trung bình.
  final double? feedbackAverage;

  /// Đọc TechnicianOption.
  factory AdminTechnicianModel.fromJson(AdminJson json) => AdminTechnicianModel(
    technicianId: (json['technicianId'] ?? '').toString(),
    displayName: (json['displayName'] ?? '').toString(),
    activeProjectCount: adminInt(json['activeProjectCount']),
    upcomingVisitCount: adminInt(json['upcomingVisitCount']),
    overdueVisitCount: adminInt(json['overdueVisitCount']),
    feedbackAverage: adminOptionalDouble(json['feedbackAverage']),
  );
}

/// Dữ liệu cần cho màn Phân công kỹ thuật.
class AdminAssignmentPageData {
  /// Tạo dữ liệu phân công.
  const AdminAssignmentPageData({
    required this.request,
    required this.technicians,
    required this.templates,
  });

  /// Hồ sơ bàn giao.
  final AdminProjectRequestModel request;

  /// Kỹ thuật đang hoạt động có thể chọn.
  final List<AdminTechnicianModel> technicians;
  final List<AdminJson> templates;
}
