import 'package:metalift_mobile/core/config.dart';
import 'package:metalift_mobile/services/metalift_backend/metalift_backend_endpoint.dart';

/// Cập nhật địa chỉ và tọa độ công trình trong dự án được phân công.
class PatchEngineerSiteLocationApi extends MetaliftBackendEndpoint {
  /// Tạo endpoint cập nhật vị trí công trình.
  PatchEngineerSiteLocationApi({
    required super.serviceApi,
    required Setting setting,
  }) : super(path: setting.metaLiftApi.engineerSiteLocation, method: 'PATCH');
}
