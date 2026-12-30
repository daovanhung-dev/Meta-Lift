import 'package:metalift_mobile/core/config.dart';
import 'package:metalift_mobile/services/metalift_backend/workflow_operation_api.dart';

/// Phát hành đề nghị thanh toán đã được Kế toán kiểm tra.
class PostCommercialPaymentRequestIssueApi extends WorkflowOperationApi {
  /// Dựng endpoint phát hành đề nghị.
  PostCommercialPaymentRequestIssueApi({
    required super.serviceApi,
    required Setting setting,
  }) : super(
         path: setting.metaLiftApi.commercialPaymentRequestIssue,
         method: 'POST',
       );
}
