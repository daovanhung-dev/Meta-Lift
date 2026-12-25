import 'package:metalift_mobile/core/config.dart';
import 'package:metalift_mobile/services/metalift_backend/metalift_backend_endpoint.dart';

/// Gửi request GET /api/v1/admin/notifications và trả data RAW.
class GetAdminNotificationsApi extends MetaliftBackendEndpoint {
  /// Tạo client cho thông báo Admin.
  GetAdminNotificationsApi({
    required super.serviceApi,
    required Setting setting,
  }) : super(path: setting.metaLiftApi.adminNotifications, method: 'GET');
}
