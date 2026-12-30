import 'package:metalift_mobile/core/config.dart';
import 'package:metalift_mobile/services/metalift_backend/metalift_backend_endpoint.dart';

/// Gửi PATCH /api/v1/admin/employees/{employeeId} và trả envelope RAW.
class PatchAdminEmployeeApi extends MetaliftBackendEndpoint {
  /// Tạo client cập nhật trạng thái hoặc hồ sơ nhân viên.
  PatchAdminEmployeeApi({required super.serviceApi, required Setting setting})
    : super(path: setting.metaLiftApi.adminEmployeeDetail, method: 'PATCH');
}
