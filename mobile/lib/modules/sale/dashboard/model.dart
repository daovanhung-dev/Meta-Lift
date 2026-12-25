import 'package:metalift_mobile/modules/shared/workspace_feature_state.dart';

/// Dữ liệu đã xử lý và trạng thái hiển thị của feature sale/dashboard.
class SaleDashboardModel extends RoleFeatureState {
  /// Tạo state sau khi controller tải hoặc gửi dữ liệu.
  const SaleDashboardModel({
    super.data,
    super.records = const [],
    super.isLoading = false,
    super.error,
  });
}
