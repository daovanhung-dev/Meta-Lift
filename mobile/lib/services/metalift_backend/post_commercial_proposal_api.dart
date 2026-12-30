import 'package:metalift_mobile/core/config.dart';
import 'package:metalift_mobile/services/metalift_backend/workflow_operation_api.dart';

/// Tạo phương án thang máy cho một Lead.
class PostCommercialProposalApi extends WorkflowOperationApi {
  /// Dựng endpoint tạo phương án theo Lead.
  PostCommercialProposalApi({
    required super.serviceApi,
    required Setting setting,
  }) : super(path: setting.metaLiftApi.commercialSaleProposals, method: 'POST');
}
