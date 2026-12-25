import 'package:metalift_mobile/core/config.dart';
import 'package:metalift_mobile/services/metalift_backend/metalift_backend_endpoint.dart';

/// Gửi POST /api/v1/admin/leads/bulk và trả envelope RAW.
class PostAdminBulkLeadsApi extends MetaliftBackendEndpoint {
  /// Tạo client cho nhập nhiều Lead chưa phân công.
  PostAdminBulkLeadsApi({required super.serviceApi, required Setting setting})
    : super(path: setting.metaLiftApi.adminBulkLeads, method: 'POST');
}
