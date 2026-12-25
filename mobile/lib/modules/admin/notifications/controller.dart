import 'package:metalift_mobile/modules/admin/admin_models.dart';
import 'package:metalift_mobile/modules/admin/shared/controller_support.dart';
import 'package:metalift_mobile/services/metalift_backend/get_admin_notifications_api.dart';
import 'package:metalift_mobile/services/metalift_backend/post_admin_notification_read_api.dart';

/// Đọc thông báo Admin và đánh dấu một mục đã xem.
class AdminNotificationsController extends AdminControllerSupport {
  /// Gắn endpoint hộp thư Admin.
  AdminNotificationsController({
    required this.notificationsApi,
    required this.notificationReadApi,
  });

  final GetAdminNotificationsApi notificationsApi;
  final PostAdminNotificationReadApi notificationReadApi;

  /// Tải danh sách thông báo Admin.
  Future<List<AdminNotificationModel>> loadNotifications() async {
    final rows = await readList(
      notificationsApi.call(
        queryParameters: const {'page': 1, 'pageSize': 100},
      ),
    );
    return rows.map(AdminNotificationModel.fromJson).toList();
  }

  /// Đánh dấu một thông báo đã đọc bằng command idempotent.
  Future<void> markNotificationRead(String notificationId) async {
    final key = idempotencyKey('notification-read:$notificationId', const {});
    await readData(
      notificationReadApi.call(
        pathParameters: {'notificationId': notificationId},
        headers: {'Idempotency-Key': key},
      ),
    );
    forgetIdempotencyKey('notification-read:$notificationId', const {});
  }
}
