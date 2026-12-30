import 'package:metalift_mobile/core/config.dart';
import 'package:metalift_mobile/services/metalift_backend/workflow_operation_api.dart';

/// Kích hoạt một phiên bản bảng giá đã được kiểm tra.
class PostCommercialAdminPriceBookPublishApi extends WorkflowOperationApi {
  /// Dựng endpoint kích hoạt bảng giá.
  PostCommercialAdminPriceBookPublishApi({
    required super.serviceApi,
    required Setting setting,
  }) : super(
         path: setting.metaLiftApi.commercialAdminPriceBookPublish,
         method: 'POST',
       );
}
