import 'package:metalift_mobile/core/config.dart';
import 'package:metalift_mobile/services/metalift_backend/workflow_operation_api.dart';

/// Ghi nhận khách đã chấp thuận báo giá còn hiệu lực.
class PostCommercialQuotationAcceptanceApi extends WorkflowOperationApi {
  /// Dựng endpoint xác nhận chấp thuận.
  PostCommercialQuotationAcceptanceApi({
    required super.serviceApi,
    required Setting setting,
  }) : super(
         path: setting.metaLiftApi.commercialSaleQuotationAccept,
         method: 'POST',
       );
}
