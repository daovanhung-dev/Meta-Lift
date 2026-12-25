import 'package:metalift_mobile/core/config.dart';
import 'package:metalift_mobile/services/metalift_backend/metalift_backend_endpoint.dart';

/// Gửi request GET /api/v1/admin/projects/{projectId} và trả data RAW.
class GetAdminProjectDetailApi extends MetaliftBackendEndpoint {
  /// Tạo client cho chi tiết dự án Admin.
  GetAdminProjectDetailApi({
    required super.serviceApi,
    required Setting setting,
  }) : super(path: setting.metaLiftApi.adminProjectDetail, method: 'GET');
}
