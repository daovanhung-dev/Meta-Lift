import 'package:metalift_mobile/core/config.dart';
import 'package:metalift_mobile/services/metalift_backend/metalift_backend_endpoint.dart';

/// Đọc lịch và kết quả bảo trì thuộc dự án của khách hàng.
class GetGuestMaintenanceApi extends MetaliftBackendEndpoint {
  /// Tạo client endpoint với cấu hình Meta Lift.
  GetGuestMaintenanceApi({required super.serviceApi, required Setting setting})
    : super(path: setting.metaLiftApi.guestProjectMaintenance, method: 'GET');
}
