import 'package:metalift_mobile/core/config.dart';
import 'package:metalift_mobile/services/metalift_backend/metalift_backend_endpoint.dart';

/// Đọc chi tiết một lượt bảo trì và đánh giá của khách hàng.
class GetGuestMaintenanceDetailApi extends MetaliftBackendEndpoint {
  /// Tạo client endpoint với cấu hình Meta Lift.
  GetGuestMaintenanceDetailApi({
    required super.serviceApi,
    required Setting setting,
  }) : super(
         path: setting.metaLiftApi.guestProjectMaintenanceDetail,
         method: 'GET',
       );
}
