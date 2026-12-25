import 'package:metalift_mobile/core/config.dart';
import 'package:metalift_mobile/services/metalift_backend/metalift_backend_endpoint.dart';

/// Gửi request GET /api/v1/admin/visit-feedback và trả data RAW.
class GetAdminVisitFeedbackApi extends MetaliftBackendEndpoint {
  /// Tạo client cho đánh giá buổi làm việc Kỹ thuật.
  GetAdminVisitFeedbackApi({
    required super.serviceApi,
    required Setting setting,
  }) : super(path: setting.metaLiftApi.adminVisitFeedback, method: 'GET');
}
