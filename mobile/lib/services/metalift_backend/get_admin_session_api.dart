import 'package:metalift_mobile/core/config.dart';
import 'package:metalift_mobile/services/metalift_backend/metalift_backend_endpoint.dart';

/// Gửi request GET /api/v1/admin/session và trả data RAW.
class GetAdminSessionApi extends MetaliftBackendEndpoint {
  /// Tạo client cho phiên Admin hiện tại.
  GetAdminSessionApi({required super.serviceApi, required Setting setting})
    : super(path: setting.metaLiftApi.adminSession, method: 'GET');
}
