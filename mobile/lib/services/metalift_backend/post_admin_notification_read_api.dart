import 'package:metalift_mobile/core/config.dart';
import 'package:metalift_mobile/services/metalift_backend/metalift_backend_endpoint.dart';

/// Gửi request POST /api/v1/admin/notifications/{notificationId}/read.
class PostAdminNotificationReadApi extends MetaliftBackendEndpoint {
  /// Tạo client đánh dấu một thông báo đã đọc.
  PostAdminNotificationReadApi({
    required super.serviceApi,
    required Setting setting,
  }) : super(path: setting.metaLiftApi.adminNotificationRead, method: 'POST');
}
