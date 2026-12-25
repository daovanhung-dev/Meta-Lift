/// State dữ liệu chuẩn hóa mà các feature role screen có thể render.
class RoleFeatureState {
  /// Tạo state dữ liệu, loading hoặc lỗi.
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

  /// Cho biết state hiện có dữ liệu để render.
  bool get hasData => data != null || records.isNotEmpty;
}
