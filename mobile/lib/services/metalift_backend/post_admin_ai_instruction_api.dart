import 'package:metalift_mobile/core/config.dart';
import 'package:metalift_mobile/services/metalift_backend/metalift_backend_endpoint.dart';

/// Gửi request POST /api/v1/admin/ai/instruction-requests/{requestId}/instructions.
class PostAdminAiInstructionApi extends MetaliftBackendEndpoint {
  /// Tạo client gửi chỉ thị cho AI tiếp nhận.
  PostAdminAiInstructionApi({
    required super.serviceApi,
    required Setting setting,
  }) : super(path: setting.metaLiftApi.adminAiInstructions, method: 'POST');
}
