import 'package:metalift_mobile/core/config.dart';
import 'package:metalift_mobile/services/metalift_backend/workflow_operation_api.dart';

/// Ghi quyết định duyệt hoặc yêu cầu sửa báo giá.
class PostCommercialQuotationDecisionApi extends WorkflowOperationApi {
  /// Dựng endpoint quyết định báo giá của Admin.
  PostCommercialQuotationDecisionApi({
    required super.serviceApi,
    required Setting setting,
  }) : super(
         path: setting.metaLiftApi.commercialAdminQuotationDecision,
         method: 'POST',
       );
}
