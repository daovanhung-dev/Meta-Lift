import 'package:metalift_mobile/modules/admin/admin_models.dart';
import 'package:metalift_mobile/modules/admin/shared/controller_support.dart';
import 'package:metalift_mobile/services/metalift_backend/get_admin_project_request_detail_api.dart';
import 'package:metalift_mobile/services/metalift_backend/get_admin_technicians_api.dart';
import 'package:metalift_mobile/services/metalift_backend/get_admin_templates_api.dart';
import 'package:metalift_mobile/services/metalift_backend/post_admin_assignment_api.dart';

/// Đọc hồ sơ bàn giao và ghi nhận một kỹ thuật phụ trách.
class AdminAssignmentController extends AdminControllerSupport {
  /// Gắn endpoint đọc và phân công kỹ thuật.
  AdminAssignmentController({
    required this.projectRequestDetailApi,
    required this.techniciansApi,
    required this.assignmentApi,
    required this.templatesApi,
  });

  final GetAdminProjectRequestDetailApi projectRequestDetailApi;
  final GetAdminTechniciansApi techniciansApi;
  final PostAdminAssignmentApi assignmentApi;
  final GetAdminTemplatesApi templatesApi;

  /// Đọc hồ sơ bàn giao và danh sách Kỹ thuật có thể phân công.
  Future<AdminAssignmentPageData> loadAssignment(String requestId) async {
    final responses = await readTogether([
      () => projectRequestDetailApi.call(
        pathParameters: {'requestId': requestId},
      ),
      () => templatesApi.call(),
      () => techniciansApi.call(
        queryParameters: const {'page': 1, 'pageSize': 100},
      ),
    ]);
    return AdminAssignmentPageData(
      request: AdminProjectRequestModel.fromJson(
        adminResponseData(responses[0]),
      ),
      templates: adminResponseList(responses[1]),
      technicians: adminResponseList(responses[2])
          .map(AdminTechnicianModel.fromJson)
          .toList(),
    );
  }

  /// Gửi lệnh phân công; ngày khảo sát không nằm trong contract của API.
  Future<void> assignTechnician({
    required String requestId,
    required String technicianId,
    String? reason,
    String? templateId,
  }) async {
    final payload = <String, Object?>{
      'technicianId': technicianId,
      'reason': reason,
      'templateId': ?templateId,
    };
    final key = idempotencyKey('assignment:$requestId', payload);
    await readData(
      assignmentApi.call(
        pathParameters: {'requestId': requestId},
        data: payload,
        headers: {'Idempotency-Key': key},
      ),
    );
    forgetIdempotencyKey('assignment:$requestId', payload);
  }
}
