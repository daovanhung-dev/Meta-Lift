import 'package:metalift_mobile/core/config.dart';
import 'package:metalift_mobile/services/metalift_backend/metalift_backend_endpoint.dart';

/// Gửi GET /api/v1/sale/signing-records/{recordId} và trả data RAW.
class GetSaleSigningRecordDetailApi extends MetaliftBackendEndpoint {
  /// Tạo client endpoint nhật ký ký hợp đồng.
  GetSaleSigningRecordDetailApi({
    required super.serviceApi,
    required Setting setting,
  }) : super(path: setting.metaLiftApi.saleSigningRecordDetail, method: 'GET');
}
