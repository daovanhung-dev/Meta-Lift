import 'package:metalift_mobile/core/config.dart';
import 'package:metalift_mobile/services/metalift_backend/workflow_operation_api.dart';

/// Đọc phương án và tình trạng bản vẽ của Sale hiện tại.
class GetCommercialProposalsApi extends WorkflowOperationApi {
  /// Dựng endpoint danh sách phương án theo cấu hình chung.
  GetCommercialProposalsApi({
    required super.serviceApi,
    required Setting setting,
  }) : super(
         path: setting.metaLiftApi.commercialSaleProposalList,
         method: 'GET',
       );
}
