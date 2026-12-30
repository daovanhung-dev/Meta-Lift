import 'package:metalift_mobile/core/config.dart';
import 'package:metalift_mobile/services/metalift_backend/workflow_operation_api.dart';

/// Đọc các đề nghị thanh toán của một hợp đồng.
class GetCommercialContractPaymentRequestsApi extends WorkflowOperationApi {
  /// Dựng endpoint danh sách đề nghị thanh toán.
  GetCommercialContractPaymentRequestsApi({
    required super.serviceApi,
    required Setting setting,
  }) : super(
         path: setting.metaLiftApi.commercialContractPaymentRequests,
         method: 'GET',
       );
}
