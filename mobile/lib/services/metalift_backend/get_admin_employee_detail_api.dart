import 'package:metalift_mobile/core/config.dart';
import 'package:metalift_mobile/services/metalift_backend/metalift_backend_endpoint.dart';

/// Gửi request GET /api/v1/admin/employees/{employeeId} và trả data RAW.
class GetAdminEmployeeDetailApi extends MetaliftBackendEndpoint {
  /// Tạo client cho hồ sơ nhân sự.
  GetAdminEmployeeDetailApi({
    required super.serviceApi,
    required Setting setting,
  }) : super(path: setting.metaLiftApi.adminEmployeeDetail, method: 'GET');
}
