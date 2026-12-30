import 'package:metalift_mobile/core/config.dart';
import 'package:metalift_mobile/services/metalift_backend/metalift_backend_endpoint.dart';

/// API POST /api/v1/auth/web/logout; thu hồi cookie phiên trình duyệt.
class PostAuthWebLogoutApi extends MetaliftBackendEndpoint {
  /// Tạo client cho endpoint đăng xuất Web.
  PostAuthWebLogoutApi({required super.serviceApi, required Setting setting})
    : super(path: setting.metaLiftApi.authWebLogout, method: 'POST');
}
