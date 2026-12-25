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
