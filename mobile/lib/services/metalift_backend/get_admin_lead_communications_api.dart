import 'package:metalift_mobile/core/config.dart';
import 'package:metalift_mobile/services/metalift_backend/metalift_backend_endpoint.dart';

/// Gửi request GET /api/v1/admin/leads/{leadId}/communications và trả data RAW.
class GetAdminLeadCommunicationsApi extends MetaliftBackendEndpoint {
  /// Tạo client cho lịch sử giao tiếp của Lead.
  GetAdminLeadCommunicationsApi({
    required super.serviceApi,
    required Setting setting,
  }) : super(path: setting.metaLiftApi.adminLeadCommunications, method: 'GET');
}
