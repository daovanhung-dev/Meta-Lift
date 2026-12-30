import 'package:metalift_mobile/core/config.dart';
import 'package:metalift_mobile/services/metalift_backend/metalift_backend_endpoint.dart';

/// Gửi request POST /api/v1/admin/employees và trả envelope RAW.
class PostAdminCreateEmployeeApi extends MetaliftBackendEndpoint {
  /// Tạo client gửi lệnh tạo tài khoản nhân viên.
  PostAdminCreateEmployeeApi({
    required super.serviceApi,
    required Setting setting,
  }) : super(path: setting.metaLiftApi.adminEmployees, method: 'POST');
}
