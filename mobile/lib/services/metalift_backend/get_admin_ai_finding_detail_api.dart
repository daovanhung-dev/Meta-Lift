import 'package:metalift_mobile/core/config.dart';
import 'package:metalift_mobile/services/metalift_backend/metalift_backend_endpoint.dart';

/// Gửi request GET /api/v1/admin/ai/findings/{findingId} và trả data RAW.
class GetAdminAiFindingDetailApi extends MetaliftBackendEndpoint {
  /// Tạo client cho một finding AI.
  GetAdminAiFindingDetailApi({
    required super.serviceApi,
    required Setting setting,
  }) : super(path: setting.metaLiftApi.adminAiFindingDetail, method: 'GET');
}
