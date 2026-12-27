import 'package:metalift_mobile/core/config.dart';
import 'package:metalift_mobile/services/metalift_backend/metalift_backend_endpoint.dart';

/// Đọc danh sách Kỹ thuật viên có chức trách Bảo trì còn hiệu lực.
class GetMaintenanceTechniciansApi extends MetaliftBackendEndpoint {
  /// Tạo client đọc danh sách theo cấu hình Meta Lift.
  GetMaintenanceTechniciansApi({
    required super.serviceApi,
    required Setting setting,
  }) : super(path: setting.metaLiftApi.maintenanceTechnicians, method: 'GET');
}
