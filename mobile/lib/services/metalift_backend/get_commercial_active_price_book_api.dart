import 'package:metalift_mobile/core/config.dart';
import 'package:metalift_mobile/services/metalift_backend/workflow_operation_api.dart';

/// Đọc bảng giá đang hiệu lực cho Sale.
class GetCommercialActivePriceBookApi extends WorkflowOperationApi {
  /// Dựng endpoint bảng giá áp dụng theo cấu hình chung.
  GetCommercialActivePriceBookApi({
    required super.serviceApi,
    required Setting setting,
  }) : super(
         path: setting.metaLiftApi.commercialActivePriceBook,
         method: 'GET',
       );
}
