import 'package:metalift_mobile/core/config.dart';
import 'package:metalift_mobile/services/metalift_backend/workflow_operation_api.dart';

/// Đọc trạng thái các tệp của một báo giá.
class GetCommercialQuotationDocumentsApi extends WorkflowOperationApi {
  /// Dựng endpoint tài liệu báo giá.
  GetCommercialQuotationDocumentsApi({
    required super.serviceApi,
    required Setting setting,
  }) : super(
         path: setting.metaLiftApi.commercialQuotationDocuments,
         method: 'GET',
       );
}
