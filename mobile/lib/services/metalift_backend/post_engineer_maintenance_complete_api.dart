import 'package:metalift_mobile/core/config.dart';
import 'package:metalift_mobile/services/metalift_backend/metalift_backend_endpoint.dart';

/// Gửi checklist và kết quả bảo trì đã thực hiện.
class PostEngineerMaintenanceCompleteApi extends MetaliftBackendEndpoint {
  /// Tạo client endpoint với cấu hình Meta Lift.
  PostEngineerMaintenanceCompleteApi({
    required super.serviceApi,
    required Setting setting,
  }) : super(path: setting.metaLiftApi.engineerServiceComplete, method: 'POST');
}
