import 'package:metalift_mobile/core/config.dart';
import 'package:metalift_mobile/services/metalift_backend/workflow_operation_api.dart';

/// Cập nhật thông tin công ty dùng cho tài liệu mới.
class PutCommercialAdminProfileApi extends WorkflowOperationApi {
  /// Dựng endpoint cập nhật hồ sơ pháp nhân.
  PutCommercialAdminProfileApi({
    required super.serviceApi,
    required Setting setting,
  }) : super(path: setting.metaLiftApi.commercialAdminProfile, method: 'PUT');
}
