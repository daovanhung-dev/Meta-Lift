import 'package:metalift_mobile/core/config.dart';
import 'package:metalift_mobile/services/metalift_backend/metalift_backend_endpoint.dart';

/// Gửi request GET /api/v1/admin/projects/{projectId}/timeline và trả data RAW.
class GetAdminProjectTimelineApi extends MetaliftBackendEndpoint {
  /// Tạo client cho dòng thời gian của dự án Admin.
  GetAdminProjectTimelineApi({
    required super.serviceApi,
    required Setting setting,
  }) : super(path: setting.metaLiftApi.adminProjectTimeline, method: 'GET');
}
