import 'package:metalift_mobile/core/config.dart';
import 'package:metalift_mobile/services/metalift_backend/metalift_backend_endpoint.dart';

/// Xóa một phiên chat AI thuộc sở hữu của Admin hiện tại.
class DeleteAdminAiChatSessionApi extends MetaliftBackendEndpoint {
  /// Khởi tạo endpoint xóa phiên chat AI.
  DeleteAdminAiChatSessionApi({
    required super.serviceApi,
    required Setting setting,
  }) : super(path: setting.metaLiftApi.adminAiChatSession, method: 'DELETE');
}
