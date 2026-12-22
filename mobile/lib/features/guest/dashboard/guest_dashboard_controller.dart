import 'package:flutter/foundation.dart';
import 'package:metalift_mobile/features/guest/dashboard/guest_dashboard_model.dart';

/// Controller quản lý dữ liệu và trạng thái giao diện tổng quan Guest.
class GuestDashboardController extends ChangeNotifier {
  GuestDashboardController({this.data = GuestDashboardModel.preview});

  final GuestDashboardModel data;
  bool hasUnreadUpdate = true;

  /// Đánh dấu cập nhật mẫu đã được xem trong phiên preview.
  void markUpdateViewed() {
    hasUnreadUpdate = false;
    notifyListeners();
  }
}
