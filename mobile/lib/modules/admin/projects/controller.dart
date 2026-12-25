import 'package:metalift_mobile/modules/admin/admin_models.dart';
import 'package:metalift_mobile/modules/admin/shared/controller_support.dart';
import 'package:metalift_mobile/services/metalift_backend/get_admin_project_detail_api.dart';
import 'package:metalift_mobile/services/metalift_backend/get_admin_project_requests_api.dart';
import 'package:metalift_mobile/services/metalift_backend/get_admin_project_timeline_api.dart';
import 'package:metalift_mobile/services/metalift_backend/get_admin_projects_api.dart';
import 'package:metalift_mobile/services/metalift_backend/get_admin_technicians_api.dart';
import 'package:metalift_mobile/services/metalift_backend/post_admin_site_maintenance_api.dart';

/// Đọc danh sách, bàn giao và timeline dự án Admin.
class AdminProjectsController extends AdminControllerSupport {
  /// Gắn các endpoint dự án thuộc Admin.
  AdminProjectsController({
    required this.projectsApi,
    required this.projectDetailApi,
    required this.projectTimelineApi,
    required this.projectRequestsApi,
    required this.techniciansApi,
    required this.maintenanceApi,
  });

  final GetAdminProjectsApi projectsApi;
  final GetAdminProjectDetailApi projectDetailApi;
  final GetAdminProjectTimelineApi projectTimelineApi;
  final GetAdminProjectRequestsApi projectRequestsApi;
  final GetAdminTechniciansApi techniciansApi;
  final PostAdminSiteMaintenanceApi maintenanceApi;

  /// Trả về kỹ thuật đang hoạt động để lập lịch bảo trì.
  Future<List<AdminTechnicianModel>> loadTechnicians() async => (await readList(
    techniciansApi.call(queryParameters: const {'page': 1, 'pageSize': 100}),
  )).map(AdminTechnicianModel.fromJson).toList();

  /// Phân công kỹ thuật bảo trì và sinh lịch đầu tiên ở backend.
  Future<void> assignMaintenance({
    required String siteId,
    required String technicianId,
    required int intervalDays,
  }) async {
    final payload = {
      'technicianId': technicianId,
      'intervalDays': intervalDays,
    };
    await readData(
      maintenanceApi.call(
        pathParameters: {'siteId': siteId},
        data: payload,
        headers: {
          'Idempotency-Key': idempotencyKey('maintenance:$siteId', payload),
        },
      ),
    );
    forgetIdempotencyKey('maintenance:$siteId', payload);
  }

  /// Đọc dự án và yêu cầu bàn giao song song.
  Future<AdminProjectsPageData> loadProjects({
    String? stage,
    String? query,
  }) async {
    final projectQuery = <String, Object?>{'page': 1, 'pageSize': 50};
    if (stage != null && stage != 'ALL') {
      projectQuery['stage'] = stage;
    }
    if (query != null && query.trim().isNotEmpty) {
      projectQuery['q'] = query.trim();
    }
    final requestQuery = <String, Object?>{
      'status': 'SUBMITTED',
      'page': 1,
      'pageSize': 50,
    };
    if (query != null && query.trim().isNotEmpty) {
      requestQuery['q'] = query.trim();
    }
    final responses = await readTogether([
      () => projectsApi.call(queryParameters: projectQuery),
      () => projectRequestsApi.call(queryParameters: requestQuery),
    ]);
    return AdminProjectsPageData(
      projects: adminResponseList(responses[0])
          .map(AdminProjectModel.fromJson)
          .toList(),
      requests: adminResponseList(responses[1])
          .map(AdminProjectRequestModel.fromJson)
          .toList(),
    );
  }

  /// Đọc chi tiết dự án và timeline song song.
  Future<AdminProjectPageData> loadProject(String projectId) async {
    final responses = await readTogether([
      () => projectDetailApi.call(pathParameters: {'projectId': projectId}),
      () => projectTimelineApi.call(
        pathParameters: {'projectId': projectId},
        queryParameters: const {'page': 1, 'pageSize': 30},
      ),
    ]);
    return AdminProjectPageData(
      detail: AdminProjectDetailModel.fromJson(adminResponseData(responses[0])),
      timeline: adminResponseList(responses[1])
          .map(AdminProjectTimelineEventModel.fromJson)
          .toList(),
    );
  }
}
