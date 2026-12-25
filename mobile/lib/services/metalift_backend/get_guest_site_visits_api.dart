import 'package:metalift_mobile/core/config.dart';
import 'package:metalift_mobile/services/metalift_backend/metalift_backend_endpoint.dart';

/// Gửi request GET qua endpoint Meta Lift đã đăng ký.
class GetGuestSiteVisitsApi extends MetaliftBackendEndpoint {
  /// Tạo client endpoint với Setting và ServiceApi dùng chung.
  GetGuestSiteVisitsApi({required super.serviceApi, required Setting setting})
    : super(path: setting.metaLiftApi.guestSiteVisits, method: 'GET');
}
