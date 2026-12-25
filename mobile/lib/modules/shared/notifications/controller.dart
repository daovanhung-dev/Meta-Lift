import 'package:metalift_mobile/modules/shared/notifications/model.dart';
import 'package:metalift_mobile/modules/shared/role_feature_controller.dart';

/// Controller hộp thư với endpoint lấy theo role đã xác thực.
class SharedNotificationsController extends RoleFeatureController {
  /// Tạo controller từ workflow API dùng chung.
  SharedNotificationsController({required super.api});

  @override
  Set<String> get readEndpointKeys => const {
    'sale.notifications',
    'engineer.notifications',
    'guest.notifications',
  };

  @override
  Set<String> get writeEndpointKeys => const {
    'sale.notification.read',
    'engineer.notification.read',
    'guest.notification.read',
  };

  /// Đọc hộp thư theo role đã được xác thực.
  Future<SharedNotificationsModel> loadNotifications(String role) async {
    final prefix = switch (role.toUpperCase()) {
      'TECHNICIAN' || 'ENGINEER' => 'engineer',
      'CUSTOMER' => 'guest',
      _ => 'sale',
    };
    try {
      final data = await read(
        '$prefix.notifications',
        queryParameters: const {'page': 1, 'pageSize': 100},
      );
      return SharedNotificationsModel(notifications: rows(data));
    } catch (error) {
      return SharedNotificationsModel(error: error.toString());
    }
  }

  /// Gửi lệnh đánh dấu một thông báo đã đọc.
  Future<void> markRead(String role, String notificationId) {
    final prefix = switch (role.toUpperCase()) {
      'TECHNICIAN' || 'ENGINEER' => 'engineer',
      'CUSTOMER' => 'guest',
      _ => 'sale',
    };
    return submit(
      '$prefix.notification.read',
      pathParameters: {'notificationId': notificationId},
    );
  }
}
