/// Snapshot immutable chứa dữ liệu đã chuẩn hóa để role screen render.
///
/// Loading, lỗi và dữ liệu được giữ thành các thuộc tính riêng; danh sách rỗng
/// không tự mang nghĩa là đang tải hoặc tải lỗi.
class RoleFeatureState {
  /// Tạo snapshot cho trạng thái đã tải, đang tải hoặc lỗi.
  const RoleFeatureState({
    this.data,
    this.records = const [],
    this.isLoading = false,
    this.error,
  });

  /// Data đã được controller unwrap khỏi response envelope.
  final Object? data;

  /// Các record JSON đã chuẩn hóa cho danh sách.
  final List<Map<String, Object?>> records;

  /// Trạng thái đang tải.
  final bool isLoading;

  /// Lỗi đã được controller chuẩn hóa.
  final String? error;

  /// Cho biết payload hoặc danh sách có dữ liệu để render.
  bool get hasData => data != null || records.isNotEmpty;
}
