/// State hộp thư của role hiện tại.
class SharedNotificationsModel {
  /// Tạo state đã chuẩn hóa.
  const SharedNotificationsModel({
    this.notifications = const [],
    this.isLoading = false,
    this.error,
  });

  /// Các thông báo đã parse từ response.
  final List<Map<String, Object?>> notifications;

  /// Trạng thái tải hộp thư.
  final bool isLoading;

  /// Lỗi đã chuẩn hóa.
  final String? error;

  /// Số thông báo chưa đọc.
  int get unreadCount => notifications.where((row) {
    final readAt = row['readAt'];
    return readAt == null || readAt == '';
  }).length;
}
