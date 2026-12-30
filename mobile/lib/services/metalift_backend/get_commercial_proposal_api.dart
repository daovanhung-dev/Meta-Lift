import 'package:metalift_mobile/core/config.dart';
import 'package:metalift_mobile/services/metalift_backend/workflow_operation_api.dart';

/// Đọc một phương án thuộc phạm vi Sale hiện tại.
class GetCommercialProposalApi extends WorkflowOperationApi {
  /// Dựng endpoint chi tiết phương án.
  GetCommercialProposalApi({
    required super.serviceApi,
    required Setting setting,
  }) : super(path: setting.metaLiftApi.commercialSaleProposal, method: 'GET');
}
