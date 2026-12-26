import 'package:metalift_mobile/core/config.dart';
import 'package:metalift_mobile/services/metalift_backend/metalift_backend_endpoint.dart';

/// Tải danh sách yêu cầu tạo hợp đồng trong hàng chờ Admin.
class GetAdminContractRequestsApi extends MetaliftBackendEndpoint {
  /// Tạo endpoint đọc danh sách yêu cầu hợp đồng.
  GetAdminContractRequestsApi({
    required super.serviceApi,
    required Setting setting,
  }) : super(path: setting.metaLiftApi.adminContractRequests, method: 'GET');
}
