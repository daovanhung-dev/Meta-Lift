import 'package:metalift_mobile/core/config.dart';
import 'package:metalift_mobile/services/metalift_backend/workflow_operation_api.dart';

/// Đọc trạng thái và metadata tài liệu thương mại.
class GetCommercialDocumentApi extends WorkflowOperationApi {
  /// Dựng endpoint đọc tài liệu.
  GetCommercialDocumentApi({
    required super.serviceApi,
    required Setting setting,
  }) : super(path: setting.metaLiftApi.commercialDocument, method: 'GET');
}
