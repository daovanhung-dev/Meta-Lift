import 'package:metalift_mobile/core/config.dart';
import 'package:metalift_mobile/services/metalift_backend/metalift_backend_endpoint.dart';

/// Gửi request GET /api/v1/admin/employees và trả data RAW.
class GetAdminEmployeesApi extends MetaliftBackendEndpoint {
  /// Tạo client cho danh sách nhân sự.
  GetAdminEmployeesApi({required super.serviceApi, required Setting setting})
    : super(path: setting.metaLiftApi.adminEmployees, method: 'GET');
}
