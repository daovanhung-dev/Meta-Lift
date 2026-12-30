import 'package:metalift_mobile/modules/admin/admin_models.dart';
import 'package:metalift_mobile/modules/admin/shared/controller_support.dart';
import 'package:metalift_mobile/services/metalift_backend/get_admin_communication_detail_api.dart';
import 'package:metalift_mobile/services/metalift_backend/get_admin_employee_detail_api.dart';
import 'package:metalift_mobile/services/metalift_backend/get_admin_employees_api.dart';
import 'package:metalift_mobile/services/metalift_backend/get_admin_lead_communications_api.dart';
import 'package:metalift_mobile/services/metalift_backend/get_admin_sale_care_evaluations_api.dart';
import 'package:metalift_mobile/services/metalift_backend/get_admin_sales_api.dart';
import 'package:metalift_mobile/services/metalift_backend/get_admin_technicians_api.dart';
import 'package:metalift_mobile/services/metalift_backend/get_admin_visit_feedback_api.dart';
import 'package:metalift_mobile/services/metalift_backend/get_media_access_api.dart';
import 'package:metalift_mobile/services/metalift_backend/patch_admin_employee_api.dart';
import 'package:metalift_mobile/services/metalift_backend/post_admin_create_employee_api.dart';

/// Ghép danh sách nhân sự, hiệu suất, giao tiếp và đánh giá theo role.
class AdminEmployeesController extends AdminControllerSupport {
  /// Gắn endpoint nhân sự và dữ liệu hiệu suất liên quan.
  AdminEmployeesController({
    required this.employeesApi,
    required this.employeeDetailApi,
    required this.salesApi,
    required this.techniciansApi,
    required this.saleCareEvaluationsApi,
    required this.visitFeedbackApi,
    required this.leadCommunicationsApi,
    required this.communicationDetailApi,
    required this.mediaAccessApi,
    required this.createEmployeeApi,
    required this.updateEmployeeApi,
  });

  final GetAdminEmployeesApi employeesApi;
  final GetAdminEmployeeDetailApi employeeDetailApi;
  final GetAdminSalesApi salesApi;
  final GetAdminTechniciansApi techniciansApi;
  final GetAdminSaleCareEvaluationsApi saleCareEvaluationsApi;
  final GetAdminVisitFeedbackApi visitFeedbackApi;
  final GetAdminLeadCommunicationsApi leadCommunicationsApi;
  final GetAdminCommunicationDetailApi communicationDetailApi;
  final GetMediaAccessApi mediaAccessApi;
  final PostAdminCreateEmployeeApi createEmployeeApi;
  final PatchAdminEmployeeApi updateEmployeeApi;

  /// Tạo tài khoản Sale hoặc Kỹ thuật và giữ cùng idempotency key khi thử lại.
  Future<AdminJson> createEmployee({
    required String displayName,
    required String role,
    required String password,
    String? username,
    String? phone,
  }) async {
    final normalizedUsername = username?.trim();
    final normalizedPhone = phone?.trim();
    final payload = <String, Object?>{
      'displayName': displayName.trim(),
      'role': role,
      'password': password,
      if (normalizedUsername != null && normalizedUsername.isNotEmpty)
        'username': normalizedUsername,
      if (normalizedPhone != null && normalizedPhone.isNotEmpty)
        'phone': normalizedPhone,
    };
    const operation = 'employee-create';
    final key = idempotencyKey(operation, payload);
    final created = await readData(
      createEmployeeApi.call(data: payload, headers: {'Idempotency-Key': key}),
    );
    forgetIdempotencyKey(operation, payload);
    return created;
  }

  /// Đổi trạng thái account, lưu lý do và thu hồi phiên theo API Admin.
  Future<AdminJson> updateEmployeeStatus({
    required String employeeId,
    required bool isActive,
    required String reason,
  }) async {
    final payload = <String, Object?>{
      'isActive': isActive,
      'reason': reason.trim(),
    };
    final operation = 'employee-status:$employeeId';
    final key = idempotencyKey(operation, payload);
    final updated = await readData(
      updateEmployeeApi.call(
        pathParameters: {'employeeId': employeeId},
        data: payload,
        headers: {'Idempotency-Key': key},
      ),
    );
    forgetIdempotencyKey(operation, payload);
    return updated;
  }

  /// Cập nhật tên hiển thị, tên đăng nhập hoặc số điện thoại nhân sự.
  Future<AdminJson> updateEmployeeProfile({
    required String employeeId,
    String? displayName,
    String? username,
    String? phone,
  }) async {
    final payload = <String, Object?>{
      if (displayName != null && displayName.trim().isNotEmpty)
        'displayName': displayName.trim(),
      if (username != null && username.trim().isNotEmpty)
        'username': username.trim(),
      if (phone != null) 'phone': phone.trim().isEmpty ? null : phone.trim(),
    };
    final operation = 'employee-profile:$employeeId';
    final key = idempotencyKey(operation, payload);
    final updated = await readData(
      updateEmployeeApi.call(
        pathParameters: {'employeeId': employeeId},
        data: payload,
        headers: {'Idempotency-Key': key},
      ),
    );
    forgetIdempotencyKey(operation, payload);
    return updated;
  }

  /// Ghép danh sách nhân sự với các chỉ số Sale/Kỹ thuật có nguồn thật.
  Future<AdminEmployeesPageData> loadEmployees({
    String role = 'ALL',
    String? query,
  }) async {
    final employeeQuery = <String, Object?>{
      'page': 1,
      'pageSize': 100,
      if (role != 'ALL') 'role': role,
      if (query != null && query.trim().isNotEmpty) 'q': query.trim(),
    };
    final summaryQuery = <String, Object?>{
      'page': 1,
      'pageSize': 100,
      if (query != null && query.trim().isNotEmpty) 'q': query.trim(),
    };
    final responses = await readTogether([
      () => employeesApi.call(queryParameters: employeeQuery),
      () => salesApi.call(queryParameters: summaryQuery),
      () => techniciansApi.call(queryParameters: summaryQuery),
    ]);
    final saleRows = adminResponseList(responses[1]);
    final technicianRows = adminResponseList(responses[2]);
    final saleById = {
      for (final row in saleRows) (row['saleId'] ?? '').toString(): row,
    };
    final technicianById = {
      for (final row in technicianRows)
        (row['technicianId'] ?? '').toString(): row,
    };
    final page = adminResponsePage(responses[0], (row) {
      final id = (row['employeeId'] ?? '').toString();
      final roleName = (row['role'] ?? '').toString();
      final summary = roleName == 'SALE' ? saleById[id] : technicianById[id];
      final score = roleName == 'SALE'
          ? adminOptionalDouble(summary?['averageCareScore'])
          : adminOptionalDouble(summary?['feedbackAverage']);
      final count = roleName == 'SALE'
          ? adminInt(summary?['careEvaluationCount'])
          : adminInt(summary?['feedbackCount']);
      return AdminEmployeeModel(
        employeeId: id,
        displayName: (row['displayName'] ?? '').toString(),
        role: roleName,
        isActive: row['isActive'] == true,
        phoneMasked: adminOptionalString(row['phoneMasked']),
        averageScore: score,
        scoreCount: count,
        activeProjectCount: adminInt(summary?['activeProjectCount']),
        upcomingVisitCount: adminInt(summary?['upcomingVisitCount']),
        overdueVisitCount: adminInt(summary?['overdueVisitCount']),
      );
    });
    return AdminEmployeesPageData(
      employees: page,
      saleAverage: weightedAverage(
        saleRows,
        scoreField: 'averageCareScore',
        countField: 'careEvaluationCount',
      ),
      technicianAverage: weightedAverage(
        technicianRows,
        scoreField: 'feedbackAverage',
        countField: 'feedbackCount',
      ),
    );
  }

  /// Đọc hồ sơ nhân sự và dữ liệu đánh giá theo role.
  Future<AdminEmployeePageData> loadEmployee(String employeeId) async {
    final rawEmployee = await readData(
      employeeDetailApi.call(pathParameters: {'employeeId': employeeId}),
    );
    final employee = AdminEmployeeDetailModel.fromJson(rawEmployee);
    if (employee.role == 'SALE') {
      final rawEvaluations = await readList(
        saleCareEvaluationsApi.call(
          pathParameters: {'saleId': employeeId},
          queryParameters: const {'page': 1, 'pageSize': 20},
        ),
      );
      final evaluations = rawEvaluations
          .map(AdminCareEvaluationModel.fromJson)
          .toList();
      final leadIds = evaluations
          .map((evaluation) => evaluation.leadId)
          .where((leadId) => leadId.isNotEmpty)
          .toSet()
          .take(8)
          .toList();
      final communicationPages = await readTogether([
        for (final leadId in leadIds)
          () => leadCommunicationsApi.call(
            pathParameters: {'leadId': leadId},
            queryParameters: const {
              'channel': 'IN_APP_CALL',
              'page': 1,
              'pageSize': 5,
            },
          ),
      ]);
      final communications = <AdminCommunicationModel>[];
      final seenIds = <String>{};
      for (final page in communicationPages) {
        for (final row in adminResponseList(page)) {
          final communication = AdminCommunicationModel.fromListJson(row);
          if (communication.communicationId.isNotEmpty &&
              seenIds.add(communication.communicationId)) {
            communications.add(communication);
          }
        }
      }
      communications.sort(
        (left, right) =>
            (right.occurredAt ?? '').compareTo(left.occurredAt ?? ''),
      );
      return AdminEmployeePageData(
        employee: employee,
        careEvaluations: evaluations,
        communications: communications.take(10).toList(),
      );
    }
    if (employee.role == 'TECHNICIAN') {
      final rows = await readList(
        visitFeedbackApi.call(
          queryParameters: {
            'technicianId': employeeId,
            'page': 1,
            'pageSize': 20,
          },
        ),
      );
      return AdminEmployeePageData(
        employee: employee,
        visitFeedback: rows.map(AdminVisitFeedbackModel.fromJson).toList(),
      );
    }
    throw const AdminApiException('Vai trò nhân viên không được hỗ trợ.');
  }

  /// Đọc chi tiết giao tiếp khi Admin chọn nghe ghi âm.
  Future<AdminCommunicationModel> loadCommunication(
    String communicationId,
  ) async {
    final data = await readData(
      communicationDetailApi.call(
        pathParameters: {'communicationId': communicationId},
      ),
    );
    return AdminCommunicationModel.fromDetailJson(data);
  }

  /// Xin URL media có thời hạn ngắn ngay trước khi phát.
  Future<Uri> loadMediaUrl(String mediaRef) async {
    final data = await readData(
      mediaAccessApi.call(pathParameters: {'mediaRef': mediaRef}),
    );
    final rawUrl = data['downloadUrl'];
    if (rawUrl is! String || rawUrl.isEmpty) {
      throw const AdminApiException('Máy chủ chưa cấp URL ghi âm.');
    }
    final uri = Uri.tryParse(rawUrl);
    if (uri == null || uri.scheme != 'https' || uri.host.isEmpty) {
      throw const AdminApiException('URL ghi âm từ máy chủ không hợp lệ.');
    }
    return uri;
  }
}
