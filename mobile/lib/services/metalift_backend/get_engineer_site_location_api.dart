import 'package:metalift_mobile/core/config.dart';
import 'package:metalift_mobile/services/metalift_backend/metalift_backend_endpoint.dart';

/// Tải địa chỉ và tọa độ công trình thuộc dự án Kỹ thuật được phân công.
class GetEngineerSiteLocationApi extends MetaliftBackendEndpoint {
  /// Tạo endpoint đọc vị trí công trình.
  GetEngineerSiteLocationApi({
    required super.serviceApi,
    required Setting setting,
  }) : super(path: setting.metaLiftApi.engineerSiteLocation, method: 'GET');
}
