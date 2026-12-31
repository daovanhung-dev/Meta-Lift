import 'package:metalift_mobile/core/config.dart';
import 'package:metalift_mobile/services/metalift_backend/metalift_backend_endpoint.dart';

/// Gửi một báo cáo AI thành thông báo cho toàn bộ Admin toàn cục xem.
class PostAdminAiChatNotifyApi extends MetaliftBackendEndpoint {
  PostAdminAiChatNotifyApi({
    required super.serviceApi,
    required Setting setting,
  }) : super(path: setting.metaLiftApi.adminAiChatNotify, method: 'POST');
}
