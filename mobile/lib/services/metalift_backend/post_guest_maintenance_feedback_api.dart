import 'package:metalift_mobile/core/config.dart';
import 'package:metalift_mobile/services/metalift_backend/metalift_backend_endpoint.dart';

/// Gửi đánh giá của khách hàng cho lượt bảo trì đã hoàn tất.
class PostGuestMaintenanceFeedbackApi extends MetaliftBackendEndpoint {
  /// Tạo client endpoint với Setting và ServiceApi dùng chung.
  PostGuestMaintenanceFeedbackApi({
    required super.serviceApi,
    required Setting setting,
  }) : super(
         path: setting.metaLiftApi.guestProjectMaintenanceFeedback,
         method: 'POST',
       );
}
