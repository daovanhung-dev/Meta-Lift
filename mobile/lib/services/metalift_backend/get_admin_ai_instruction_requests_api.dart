import 'package:metalift_mobile/core/config.dart';
import 'package:metalift_mobile/services/metalift_backend/metalift_backend_endpoint.dart';

/// Gửi request GET /api/v1/admin/ai/instruction-requests và trả data RAW.
class GetAdminAiInstructionRequestsApi extends MetaliftBackendEndpoint {
  /// Tạo client cho các yêu cầu chỉ thị AI.
  GetAdminAiInstructionRequestsApi({
    required super.serviceApi,
    required Setting setting,
  }) : super(
         path: setting.metaLiftApi.adminAiInstructionRequests,
         method: 'GET',
       );
}
