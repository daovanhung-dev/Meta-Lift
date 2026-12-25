import 'package:metalift_mobile/core/config.dart';
import 'package:metalift_mobile/services/metalift_backend/metalift_backend_endpoint.dart';

/// Gửi request GET /api/v1/admin/projects và trả data RAW.
class GetAdminProjectsApi extends MetaliftBackendEndpoint {
  /// Tạo client cho danh sách dự án Admin.
  GetAdminProjectsApi({required super.serviceApi, required Setting setting})
    : super(path: setting.metaLiftApi.adminProjects, method: 'GET');
}
