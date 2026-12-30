// ignore_for_file: sort_constructors_first

import '../shared/model.dart';

/// Dự án trong danh sách và dữ liệu tối thiểu để điều hướng.
class AdminProjectModel {
  /// Tạo một dự án chuẩn hóa.
  const AdminProjectModel({
    required this.projectId,
    required this.stage,
    required this.saleName,
    required this.technicianName,
    required this.siteCount,
    required this.isOverdue,
    required this.nextVisitAt,
    required this.requestId,
    required this.ownerName,
  });

  /// ID opaque của dự án.
  final String projectId;

  /// Giai đoạn nghiệp vụ do server trả.
  final String stage;

  /// Tên Sale phụ trách.
  final String? saleName;

  /// Kỹ thuật đang được phân công.
  final String? technicianName;

  /// Số Site thuộc dự án.
  final int siteCount;

  /// Có lịch khảo sát đang quá hạn.
  final bool isOverdue;

  /// Thời điểm lịch gần nhất.
  final String? nextVisitAt;

  /// ID yêu cầu bàn giao gần nhất.
  final String? requestId;

  /// Tên chủ nhà nếu backend cung cấp.
  final String? ownerName;

  /// Đọc ProjectSummary hoặc AdminProjectDetail từ backend.
  factory AdminProjectModel.fromJson(AdminJson json) {
    final sale = json['sale'] is Map
        ? adminJsonMap(json['sale'])
        : const <String, Object?>{};
    final assignment = json['activeAssignment'] is Map
        ? adminJsonMap(json['activeAssignment'])
        : const <String, Object?>{};
    final technician = assignment['technician'] is Map
        ? adminJsonMap(assignment['technician'])
        : const <String, Object?>{};
    final visit = json['nextVisitSchedule'] is Map
        ? adminJsonMap(json['nextVisitSchedule'])
        : const <String, Object?>{};
    final owner = json['ownerDetails'] is Map
        ? adminJsonMap(json['ownerDetails'])
        : const <String, Object?>{};
    final requests = json['projectRequests'] is List
        ? adminJsonList(json['projectRequests'])
        : const <AdminJson>[];
    return AdminProjectModel(
      projectId: (json['projectId'] ?? '').toString(),
      stage: (json['stage'] ?? 'UNKNOWN').toString(),
      saleName: adminOptionalString(sale['displayName']),
      technicianName: adminOptionalString(technician['displayName']),
      siteCount: json['siteCount'] == null && json['sites'] is List
          ? adminJsonList(json['sites']).length
          : adminInt(json['siteCount']),
      isOverdue: json['isOverdue'] == true,
      nextVisitAt: adminOptionalString(visit['scheduledAt']),
      requestId: requests.isEmpty
          ? adminOptionalString(assignment['requestId'])
          : adminOptionalString(requests.first['requestId']),
      ownerName: adminOptionalString(owner['fullName']),
    );
  }
}

/// Chi tiết dự án gồm chủ nhà, site, phân công và lịch sử.
class AdminProjectDetailModel {
  /// Tạo dữ liệu chi tiết dự án.
  const AdminProjectDetailModel({
    required this.project,
    required this.owner,
    required this.sites,
    required this.assignmentHistory,
  });

  /// Tóm tắt dự án.
  final AdminProjectModel project;

  /// Hồ sơ chủ nhà nguyên dạng đã chuẩn hóa.
  final AdminJson owner;

  /// Danh sách công trình Site.
  final List<AdminJson> sites;

  /// Lịch sử phân công được backend trả.
  final List<AdminJson> assignmentHistory;

  /// Đọc chi tiết dự án.
  factory AdminProjectDetailModel.fromJson(AdminJson json) =>
      AdminProjectDetailModel(
        project: AdminProjectModel.fromJson(json),
        owner: json['ownerDetails'] is Map
            ? adminJsonMap(json['ownerDetails'])
            : const {},
        sites: json['sites'] is List ? adminJsonList(json['sites']) : const [],
        assignmentHistory: json['assignmentHistory'] is List
            ? adminJsonList(json['assignmentHistory'])
            : const [],
      );
}

/// Yêu cầu Sale bàn giao dự án cho Admin.
class AdminProjectRequestModel {
  /// Tạo yêu cầu bàn giao chuẩn hóa.
  const AdminProjectRequestModel({
    required this.requestId,
    required this.projectId,
    required this.ownerName,
    required this.address,
    required this.saleName,
    required this.status,
    required this.ownerDetails,
    required this.activeTechnicianName,
    required this.activeTechnicianId,
  });

  /// ID opaque của request.
  final String requestId;

  /// ID dự án được bàn giao.
  final String projectId;

  /// Tên chủ nhà.
  final String ownerName;

  /// Địa chỉ công trình.
  final String address;

  /// Sale gửi hồ sơ.
  final String? saleName;

  /// Trạng thái ProjectRequest.
  final String status;

  /// Thông tin chủ nhà chi tiết.
  final AdminJson ownerDetails;

  /// Kỹ thuật đã được phân công, nếu có.
  final String? activeTechnicianName;

  /// ID của Kỹ thuật đang phụ trách.
  final String? activeTechnicianId;

  /// Đọc danh sách hoặc chi tiết ProjectRequest.
  factory AdminProjectRequestModel.fromJson(AdminJson json) {
    final sale = json['sale'] is Map
        ? adminJsonMap(json['sale'])
        : const <String, Object?>{};
    final owner = json['ownerDetails'] is Map
        ? adminJsonMap(json['ownerDetails'])
        : const <String, Object?>{};
    final assignment = json['assignment'] is Map
        ? adminJsonMap(json['assignment'])
        : const <String, Object?>{};
    final technician = assignment['technician'] is Map
        ? adminJsonMap(assignment['technician'])
        : const <String, Object?>{};
    return AdminProjectRequestModel(
      requestId: (json['requestId'] ?? '').toString(),
      projectId: (json['projectId'] ?? '').toString(),
      ownerName: (owner['fullName'] ?? json['ownerName'] ?? '').toString(),
      address: (owner['address'] ?? json['address'] ?? '').toString(),
      saleName: adminOptionalString(sale['displayName']),
      status: (json['status'] ?? 'UNKNOWN').toString(),
      ownerDetails: owner,
      activeTechnicianName: adminOptionalString(technician['displayName']),
      activeTechnicianId: adminOptionalString(technician['technicianId']),
    );
  }
}

/// Sự kiện timeline trong một dự án.
class AdminProjectTimelineEventModel {
  /// Tạo một sự kiện timeline.
  const AdminProjectTimelineEventModel({
    required this.eventId,
    required this.eventType,
    required this.occurredAt,
    required this.actorName,
    required this.summary,
  });

  /// ID sự kiện.
  final String eventId;

  /// Loại sự kiện.
  final String eventType;

  /// Thời điểm xảy ra.
  final String? occurredAt;

  /// Người thực hiện.
  final String? actorName;

  /// Nội dung tóm tắt.
  final String summary;

  /// Đọc sự kiện timeline.
  factory AdminProjectTimelineEventModel.fromJson(AdminJson json) =>
      AdminProjectTimelineEventModel(
        eventId: (json['eventId'] ?? '').toString(),
        eventType: (json['eventType'] ?? '').toString(),
        occurredAt: adminOptionalString(json['occurredAt']),
        actorName: adminOptionalString(json['actorName']),
        summary: (json['summary'] ?? '').toString(),
      );
}

/// Dữ liệu trang danh sách dự án và hàng chờ bàn giao.
class AdminProjectsPageData {
  /// Tạo dữ liệu cho tab Dự án.
  const AdminProjectsPageData({required this.projects, required this.requests});

  /// Dự án đã được tạo.
  final List<AdminProjectModel> projects;

  /// Yêu cầu bàn giao đang chờ phân công.
  final List<AdminProjectRequestModel> requests;
}

/// Dữ liệu chi tiết dự án, timeline và lịch sử bảo trì.
class AdminProjectPageData {
  /// Tạo dữ liệu cho màn Chi tiết dự án.
  const AdminProjectPageData({
    required this.detail,
    required this.timeline,
    this.maintenanceHistory = const [],
  });

  /// Hồ sơ dự án.
  final AdminProjectDetailModel detail;

  /// Dòng sự kiện đã ghi nhận.
  final List<AdminProjectTimelineEventModel> timeline;

  /// Lịch sử bảo trì BM-11 kèm ảnh, chữ ký và đánh giá khách hàng.
  final List<AdminJson> maintenanceHistory;
}
