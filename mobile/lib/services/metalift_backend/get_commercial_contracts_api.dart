import 'package:metalift_mobile/core/config.dart';
import 'package:metalift_mobile/services/metalift_backend/workflow_operation_api.dart';

/// Đọc các hợp đồng đã ký trong phạm vi Sale hoặc Admin.
class GetCommercialContractsApi extends WorkflowOperationApi {
  /// Dựng endpoint danh sách hợp đồng thương mại.
  GetCommercialContractsApi({
    required super.serviceApi,
    required Setting setting,
  }) : super(path: setting.metaLiftApi.commercialContracts, method: 'GET');
}
