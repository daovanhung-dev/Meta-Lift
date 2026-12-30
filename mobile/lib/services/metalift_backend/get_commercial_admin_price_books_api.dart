import 'package:metalift_mobile/core/config.dart';
import 'package:metalift_mobile/services/metalift_backend/workflow_operation_api.dart';

/// Đọc các phiên bản bảng giá mà Admin quản lý.
class GetCommercialAdminPriceBooksApi extends WorkflowOperationApi {
  /// Dựng endpoint danh sách bảng giá Admin.
  GetCommercialAdminPriceBooksApi({
    required super.serviceApi,
    required Setting setting,
  }) : super(
         path: setting.metaLiftApi.commercialAdminPriceBooks,
         method: 'GET',
       );
}
