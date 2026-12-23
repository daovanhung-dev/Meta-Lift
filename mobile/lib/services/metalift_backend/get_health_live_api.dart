import 'package:metalift_mobile/core/config.dart';
import 'package:metalift_mobile/services/metalift_backend/metalift_backend_endpoint.dart';

/// API GET /health/live; trả response data RAW cho controller xử lý.
class GetHealthLiveApi extends MetaliftBackendEndpoint {
  /// Tạo client cho endpoint /health/live.
  GetHealthLiveApi({required super.serviceApi, required Setting setting})
    : super(path: setting.metaLiftApi.healthLive, method: 'GET');
}
