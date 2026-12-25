import 'package:metalift_mobile/core/config.dart';
import 'package:metalift_mobile/services/metalift_backend/metalift_backend_endpoint.dart';

/// Gửi GPS hoặc ảnh và lý do đến endpoint check-in bảo trì.
class PostEngineerMaintenanceCheckinApi extends MetaliftBackendEndpoint {
  /// Tạo client endpoint với cấu hình Meta Lift.
  PostEngineerMaintenanceCheckinApi({
    required super.serviceApi,
    required Setting setting,
  }) : super(path: setting.metaLiftApi.engineerServiceCheckin, method: 'POST');
}
