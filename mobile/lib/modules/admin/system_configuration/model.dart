/// Trạng thái cấu hình phản ánh contract backend hiện có.
class AdminSystemConfigurationModel {
  /// Tạo state cấu hình.
  const AdminSystemConfigurationModel({
    required this.isAvailable,
    required this.message,
    required this.sections,
  });

  /// Có endpoint đọc hoặc cập nhật cấu hình hay chưa.
  final bool isAvailable;

  /// Giải thích trạng thái cấu hình.
  final String message;

  /// Các nhóm cấu hình đang hiển thị.
  final List<AdminConfigurationSectionModel> sections;
}

/// Nhóm cấu hình chưa có endpoint quản lý.
class AdminConfigurationSectionModel {
  /// Tạo một hàng cấu hình.
  const AdminConfigurationSectionModel({
    required this.title,
    required this.subtitle,
  });

  /// Tên nhóm.
  final String title;

  /// Nội dung mô tả.
  final String subtitle;
}
