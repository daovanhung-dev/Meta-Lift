import 'package:metalift_mobile/core/config.dart';
import 'package:metalift_mobile/services/metalift_backend/workflow_operation_api.dart';

/// Lưu lịch sử Sale đã chia sẻ tài liệu với khách.
class PostCommercialDocumentDeliveryApi extends WorkflowOperationApi {
  /// Dựng endpoint ghi nhận lần chia sẻ.
  PostCommercialDocumentDeliveryApi({
    required super.serviceApi,
    required Setting setting,
  }) : super(
         path: setting.metaLiftApi.commercialDocumentDelivery,
         method: 'POST',
       );
}
