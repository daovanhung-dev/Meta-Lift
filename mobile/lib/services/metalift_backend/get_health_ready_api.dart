import 'package:metalift_mobile/core/config.dart';
import 'package:metalift_mobile/services/metalift_backend/metalift_backend_endpoint.dart';

/// API GET /health/ready; trả response data RAW cho controller xử lý.
class GetHealthReadyApi extends MetaliftBackendEndpoint {
  /// Tạo client cho endpoint /health/ready.
  GetHealthReadyApi({required super.serviceApi, required Setting setting})
    : super(path: setting.metaLiftApi.healthReady, method: 'GET');
}
