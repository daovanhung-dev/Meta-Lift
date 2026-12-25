import 'package:metalift_mobile/core/config.dart';
import 'package:metalift_mobile/services/metalift_backend/metalift_backend_endpoint.dart';

/// Gửi request GET /api/v1/admin/technicians và trả data RAW.
class GetAdminTechniciansApi extends MetaliftBackendEndpoint {
  /// Tạo client cho danh sách kỹ thuật có thể phân công.
  GetAdminTechniciansApi({required super.serviceApi, required Setting setting})
    : super(path: setting.metaLiftApi.adminTechnicians, method: 'GET');
}
