import 'package:metalift_mobile/core/config.dart';
import 'package:metalift_mobile/services/metalift_backend/metalift_backend_endpoint.dart';

/// Gửi request GET /api/v1/admin/ai/instruction-requests/{requestId} và trả data RAW.
class GetAdminAiInstructionRequestDetailApi extends MetaliftBackendEndpoint {
  /// Tạo client cho một yêu cầu chỉ thị AI.
  GetAdminAiInstructionRequestDetailApi({
    required super.serviceApi,
    required Setting setting,
  }) : super(
         path: setting.metaLiftApi.adminAiInstructionRequestDetail,
         method: 'GET',
       );
}
