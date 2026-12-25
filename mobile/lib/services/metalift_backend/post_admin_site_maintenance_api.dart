import 'package:metalift_mobile/core/config.dart';
import 'package:metalift_mobile/services/metalift_backend/metalift_backend_endpoint.dart';

/// Gửi lệnh phân công bảo trì và tạo lịch đầu tiên cho công trình.
class PostAdminSiteMaintenanceApi extends MetaliftBackendEndpoint {
  /// Tạo client endpoint với cấu hình Meta Lift.
  PostAdminSiteMaintenanceApi({
    required super.serviceApi,
    required Setting setting,
  }) : super(path: setting.metaLiftApi.adminSiteMaintenance, method: 'POST');
}
