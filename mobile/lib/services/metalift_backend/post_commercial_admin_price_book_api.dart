import 'package:metalift_mobile/core/config.dart';
import 'package:metalift_mobile/services/metalift_backend/workflow_operation_api.dart';

/// Tạo một phiên bản bảng giá nháp.
class PostCommercialAdminPriceBookApi extends WorkflowOperationApi {
  /// Dựng endpoint tạo bảng giá theo cấu hình chung.
  PostCommercialAdminPriceBookApi({
    required super.serviceApi,
    required Setting setting,
  }) : super(
         path: setting.metaLiftApi.commercialAdminPriceBooks,
         method: 'POST',
       );
}
