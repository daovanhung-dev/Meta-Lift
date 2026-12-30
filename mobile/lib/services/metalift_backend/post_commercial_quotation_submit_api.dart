import 'package:metalift_mobile/core/config.dart';
import 'package:metalift_mobile/services/metalift_backend/workflow_operation_api.dart';

/// Trình một phiên bản báo giá để Admin duyệt.
class PostCommercialQuotationSubmitApi extends WorkflowOperationApi {
  /// Dựng endpoint trình duyệt báo giá.
  PostCommercialQuotationSubmitApi({
    required super.serviceApi,
    required Setting setting,
  }) : super(
         path: setting.metaLiftApi.commercialSaleQuotationSubmit,
         method: 'POST',
       );
}
