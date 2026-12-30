import 'package:metalift_mobile/core/config.dart';
import 'package:metalift_mobile/services/metalift_backend/workflow_operation_api.dart';

/// Đọc danh sách báo giá trong phạm vi role đã xác thực.
class GetCommercialQuotationsApi extends WorkflowOperationApi {
  /// Dựng endpoint danh sách báo giá.
  GetCommercialQuotationsApi({
    required super.serviceApi,
    required Setting setting,
  }) : super(path: setting.metaLiftApi.commercialQuotations, method: 'GET');
}
