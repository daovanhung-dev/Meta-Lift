import 'package:metalift_mobile/core/config.dart';
import 'package:metalift_mobile/services/metalift_backend/metalift_backend_endpoint.dart';

/// Gửi request GET /api/v1/admin/sales và trả data RAW.
class GetAdminSalesApi extends MetaliftBackendEndpoint {
  /// Tạo client cho chỉ số Sale.
  GetAdminSalesApi({required super.serviceApi, required Setting setting})
    : super(path: setting.metaLiftApi.adminSales, method: 'GET');
}
