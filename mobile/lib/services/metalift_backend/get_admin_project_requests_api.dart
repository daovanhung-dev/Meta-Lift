import 'package:metalift_mobile/core/config.dart';
import 'package:metalift_mobile/services/metalift_backend/metalift_backend_endpoint.dart';

/// Gửi request GET /api/v1/admin/project-requests và trả data RAW.
class GetAdminProjectRequestsApi extends MetaliftBackendEndpoint {
  /// Tạo client cho hàng chờ bàn giao dự án.
  GetAdminProjectRequestsApi({
    required super.serviceApi,
    required Setting setting,
  }) : super(path: setting.metaLiftApi.adminProjectRequests, method: 'GET');
}
