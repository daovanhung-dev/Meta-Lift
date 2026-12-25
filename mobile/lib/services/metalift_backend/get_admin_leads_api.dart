import 'package:metalift_mobile/core/config.dart';
import 'package:metalift_mobile/services/metalift_backend/metalift_backend_endpoint.dart';

/// Gửi GET /api/v1/admin/leads và trả data RAW.
class GetAdminLeadsApi extends MetaliftBackendEndpoint {
  /// Tạo client cho danh sách data khách hàng Admin.
  GetAdminLeadsApi({required super.serviceApi, required Setting setting})
    : super(path: setting.metaLiftApi.adminLeads, method: 'GET');
}
