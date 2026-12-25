import 'package:metalift_mobile/core/config.dart';
import 'package:metalift_mobile/services/metalift_backend/metalift_backend_endpoint.dart';

/// Gửi request GET /api/v1/admin/ai/findings và trả data RAW.
class GetAdminAiFindingsApi extends MetaliftBackendEndpoint {
  /// Tạo client cho findings do AI đã ghi nhận.
  GetAdminAiFindingsApi({required super.serviceApi, required Setting setting})
    : super(path: setting.metaLiftApi.adminAiFindings, method: 'GET');
}
