import 'package:metalift_mobile/modules/shared/workspace_feature_state.dart';

/// Dữ liệu Lead đã xử lý cho màn quản lý của Admin.
class AdminLeadManagementModel extends RoleFeatureState {
  /// Tạo state danh sách Lead.
  const AdminLeadManagementModel({
    super.data,
    super.records = const [],
    super.isLoading = false,
    super.error,
  });
}
