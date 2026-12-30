import 'package:metalift_mobile/core/config.dart';
import 'package:metalift_mobile/services/metalift_backend/workflow_operation_api.dart';

/// Tạo snapshot báo giá từ phương án và bảng giá đang hiệu lực.
class PostCommercialQuotationApi extends WorkflowOperationApi {
  /// Dựng endpoint tạo báo giá theo phương án.
  PostCommercialQuotationApi({
    required super.serviceApi,
    required Setting setting,
  }) : super(
         path: setting.metaLiftApi.commercialSaleProposalQuotations,
         method: 'POST',
       );
}
