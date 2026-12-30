import 'package:metalift_mobile/core/config.dart';
import 'package:metalift_mobile/services/metalift_backend/workflow_operation_api.dart';

/// Đọc chi tiết báo giá và dòng giá đã đóng băng.
class GetCommercialQuotationApi extends WorkflowOperationApi {
  /// Dựng endpoint chi tiết báo giá.
  GetCommercialQuotationApi({
    required super.serviceApi,
    required Setting setting,
  }) : super(path: setting.metaLiftApi.commercialQuotation, method: 'GET');
}
