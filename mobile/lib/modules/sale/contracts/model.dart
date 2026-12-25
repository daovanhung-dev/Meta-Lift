import 'package:metalift_mobile/modules/shared/workspace_feature_state.dart';

/// Dữ liệu đã xử lý và trạng thái hiển thị của feature sale/contracts.
class SaleContractsModel extends RoleFeatureState {
  /// Tạo state sau khi controller tải hoặc gửi dữ liệu.
  const SaleContractsModel({
    super.data,
    super.records = const [],
    super.isLoading = false,
    super.error,
  });
}
