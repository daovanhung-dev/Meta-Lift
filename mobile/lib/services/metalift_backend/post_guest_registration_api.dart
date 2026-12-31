import 'package:metalift_mobile/core/config.dart';
import 'package:metalift_mobile/services/metalift_backend/metalift_backend_endpoint.dart';

/// Gửi yêu cầu khách hàng tự đăng ký tài khoản chờ Admin duyệt.
class PostGuestRegistrationApi extends MetaliftBackendEndpoint {
  PostGuestRegistrationApi({
    required super.serviceApi,
    required Setting setting,
  }) : super(path: setting.metaLiftApi.guestRegistrations, method: 'POST');
}
