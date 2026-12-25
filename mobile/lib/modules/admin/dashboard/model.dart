// ignore_for_file: sort_constructors_first

import '../shared/model.dart';

/// Phiên Admin và phạm vi quyền được xác nhận từ backend.
class AdminSessionModel {
  /// Tạo phiên Admin chuẩn hóa.
  const AdminSessionModel({
    required this.adminId,
    required this.displayName,
    required this.role,
    required this.adminScope,
  });

  /// Định danh tài khoản Admin.
  final String adminId;

  /// Tên hiển thị trong shell.
  final String displayName;

  /// Role từ backend.
  final String role;

  /// Phạm vi quyền Admin từ backend.
  final String adminScope;

  /// Đọc AdminSession trong response endpoint.
  factory AdminSessionModel.fromJson(AdminJson json) => AdminSessionModel(
    adminId: (json['adminId'] ?? '').toString(),
    displayName: (json['displayName'] ?? '').toString(),
    role: (json['role'] ?? '').toString(),
    adminScope: (json['adminScope'] ?? '').toString(),
  );
}

/// Các số liệu tổng quan thật do API Admin trả về.
class AdminOverviewModel {
  /// Tạo số liệu tổng quan chuẩn hóa.
  const AdminOverviewModel({
    required this.pendingContractRequests,
    required this.pendingProjectRequests,
    required this.pendingScheduleChanges,
    required this.pendingLocationReviews,
    required this.waitingAiInstructions,
    required this.unreadNotifications,
    required this.activeProjects,
    required this.overdueProjects,
    required this.asOf,
  });

  /// Số yêu cầu hợp đồng chờ xử lý.
  final int pendingContractRequests;

  /// Số yêu cầu bàn giao dự án chờ phân công.
  final int pendingProjectRequests;

  /// Số yêu cầu đổi hoặc hủy lịch đang chờ.
  final int pendingScheduleChanges;

  /// Số ngoại lệ GPS đang chờ.
  final int pendingLocationReviews;

  /// Số yêu cầu AI đang chờ chỉ thị.
  final int waitingAiInstructions;

  /// Số thông báo chưa đọc.
  final int unreadNotifications;

  /// Số dự án chưa hoàn thành.
  final int activeProjects;

  /// Số dự án có lịch khảo sát quá hạn.
  final int overdueProjects;

  /// Thời điểm backend tổng hợp dữ liệu.
  final String? asOf;

  /// Đọc data của API tổng quan Admin.
  factory AdminOverviewModel.fromJson(AdminJson json) {
    final projects = json['projects'] is Map
        ? adminJsonMap(json['projects'])
        : const <String, Object?>{};
    return AdminOverviewModel(
      pendingContractRequests: adminInt(json['pendingContractRequests']),
      pendingProjectRequests: adminInt(json['pendingProjectRequests']),
      pendingScheduleChanges: adminInt(json['pendingScheduleChangeRequests']),
      pendingLocationReviews: adminInt(json['pendingLocationReviews']),
      waitingAiInstructions: adminInt(json['waitingAIInstructionRequests']),
      unreadNotifications: adminInt(json['unreadNotifications']),
      activeProjects: adminInt(projects['activeCount']),
      overdueProjects: adminInt(projects['overdueCount']),
      asOf: adminOptionalString(json['asOf']),
    );
  }
}
