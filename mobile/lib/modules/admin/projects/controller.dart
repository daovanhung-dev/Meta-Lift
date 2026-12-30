import 'package:metalift_mobile/modules/admin/admin_models.dart';
import 'package:metalift_mobile/modules/admin/shared/controller_support.dart';
import 'package:metalift_mobile/services/metalift_backend/get_admin_project_detail_api.dart';
import 'package:metalift_mobile/services/metalift_backend/get_admin_project_maintenance_history_api.dart';
import 'package:metalift_mobile/services/metalift_backend/get_admin_project_requests_api.dart';
import 'package:metalift_mobile/services/metalift_backend/get_admin_project_timeline_api.dart';
import 'package:metalift_mobile/services/metalift_backend/get_admin_projects_api.dart';
import 'package:metalift_mobile/services/metalift_backend/get_maintenance_technicians_api.dart';
import 'package:metalift_mobile/services/metalift_backend/get_media_access_api.dart';
import 'package:metalift_mobile/services/metalift_backend/post_admin_site_maintenance_api.dart';

/// Đọc danh sách, bàn giao, timeline và lịch sử bảo trì dự án Admin.
class AdminProjectsController extends AdminControllerSupport {
  /// Gắn các endpoint dự án thuộc Admin.
  AdminProjectsController({
    required this.projectsApi,
    required this.projectDetailApi,
    required this.projectTimelineApi,
    required this.projectRequestsApi,
    required this.maintenanceTechniciansApi,
    required this.maintenanceApi,
    required this.maintenanceHistoryApi,
    required this.mediaAccessApi,
  });

  final GetAdminProjectsApi projectsApi;
  final GetAdminProjectDetailApi projectDetailApi;
  final GetAdminProjectTimelineApi projectTimelineApi;
  final GetAdminProjectRequestsApi projectRequestsApi;
  final GetMaintenanceTechniciansApi maintenanceTechniciansApi;
  final PostAdminSiteMaintenanceApi maintenanceApi;
  final GetAdminProjectMaintenanceHistoryApi maintenanceHistoryApi;
  final GetMediaAccessApi mediaAccessApi;

  /// Trả về kỹ thuật đang hoạt động để lập lịch bảo trì.
  Future<List<AdminTechnicianModel>> loadTechnicians() async =>
      (await readList(maintenanceTechniciansApi.call()))
          .map(AdminTechnicianModel.fromJson)
          .toList();

  /// Phân công kỹ thuật bảo trì và sinh lịch đầu tiên ở backend.
  Future<void> assignMaintenance({
    required String siteId,
    required String technicianId,
  }) async {
    final payload = {'technicianId': technicianId};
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

  /// Đọc chi tiết dự án, timeline và lịch sử bảo trì song song.
  Future<AdminProjectPageData> loadProject(String projectId) async {
    final responses = await readTogether([
      () => projectDetailApi.call(pathParameters: {'projectId': projectId}),
      () => projectTimelineApi.call(
        pathParameters: {'projectId': projectId},
        queryParameters: const {'page': 1, 'pageSize': 30},
      ),
      () => maintenanceHistoryApi.call(
        pathParameters: {'projectId': projectId},
        queryParameters: const {'page': 1, 'pageSize': 20},
      ),
    ]);
    return AdminProjectPageData(
      detail: AdminProjectDetailModel.fromJson(adminResponseData(responses[0])),
      timeline: adminResponseList(responses[1])
          .map(AdminProjectTimelineEventModel.fromJson)
          .toList(),
      maintenanceHistory: adminResponseList(responses[2]),
    );
  }

  /// Xin URL tải ảnh/chữ ký ngắn hạn để Admin xem bằng chứng BM-11.
  Future<String> loadMediaUrl(String mediaRef) async {
    final data = await readData(
      mediaAccessApi.call(pathParameters: {'mediaRef': mediaRef}),
    );
    final rawUrl = data['downloadUrl'];
    if (rawUrl is! String || rawUrl.isEmpty) {
      throw const AdminApiException('Máy chủ chưa cấp URL tệp minh chứng.');
    }
    return rawUrl;
  }
}
