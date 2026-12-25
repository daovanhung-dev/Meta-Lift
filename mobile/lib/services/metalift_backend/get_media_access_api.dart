import 'package:metalift_mobile/core/config.dart';
import 'package:metalift_mobile/services/metalift_backend/metalift_backend_endpoint.dart';

/// Gửi request GET /api/v1/media/{mediaRef}/access và trả data RAW.
class GetMediaAccessApi extends MetaliftBackendEndpoint {
  /// Tạo client xin URL media có thời hạn.
  GetMediaAccessApi({required super.serviceApi, required Setting setting})
    : super(path: setting.metaLiftApi.mediaAccess, method: 'GET');
}
