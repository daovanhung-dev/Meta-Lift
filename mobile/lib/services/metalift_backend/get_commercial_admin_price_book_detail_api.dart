import 'package:metalift_mobile/core/config.dart';
import 'package:metalift_mobile/services/metalift_backend/workflow_operation_api.dart';

/// Đọc chi tiết và các dòng giá của một phiên bản bảng giá.
class GetCommercialAdminPriceBookDetailApi extends WorkflowOperationApi {
  /// Dựng endpoint chi tiết bảng giá Admin.
  GetCommercialAdminPriceBookDetailApi({
    required super.serviceApi,
    required Setting setting,
  }) : super(
         path: setting.metaLiftApi.commercialAdminPriceBookDetail,
         method: 'GET',
       );
}
