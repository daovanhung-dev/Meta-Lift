import 'package:metalift_mobile/core/config.dart';
import 'package:metalift_mobile/services/metalift_backend/metalift_backend_endpoint.dart';

/// Gửi POST /api/v1/admin/leads/assignments và trả envelope RAW.
class PostAdminLeadAssignmentsApi extends MetaliftBackendEndpoint {
  /// Tạo client giao nhiều Lead chưa phân công cho một Sale.
  PostAdminLeadAssignmentsApi({
    required super.serviceApi,
    required Setting setting,
  }) : super(path: setting.metaLiftApi.adminLeadAssignments, method: 'POST');
}
