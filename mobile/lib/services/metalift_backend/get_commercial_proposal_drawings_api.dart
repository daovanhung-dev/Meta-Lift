import 'package:metalift_mobile/core/config.dart';
import 'package:metalift_mobile/services/metalift_backend/workflow_operation_api.dart';

/// Đọc các phiên bản bản vẽ của phương án.
class GetCommercialProposalDrawingsApi extends WorkflowOperationApi {
  /// Dựng endpoint danh sách bản vẽ.
  GetCommercialProposalDrawingsApi({
    required super.serviceApi,
    required Setting setting,
  }) : super(
         path: setting.metaLiftApi.commercialSaleProposalDrawings,
         method: 'GET',
       );
}
