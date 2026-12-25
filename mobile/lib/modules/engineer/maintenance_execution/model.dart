import 'package:metalift_mobile/modules/shared/workspace_feature_state.dart';

/// Dữ liệu đã xử lý và trạng thái hiển thị của feature engineer/maintenance_execution.
class EngineerMaintenanceExecutionModel extends RoleFeatureState {
  /// Tạo state sau khi controller tải hoặc gửi dữ liệu.
  const EngineerMaintenanceExecutionModel({
    super.data,
    super.records = const [],
    super.isLoading = false,
    super.error,
  });
}
