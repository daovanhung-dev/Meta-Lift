import 'package:metalift_mobile/core/config.dart';
import 'package:metalift_mobile/services/metalift_backend/metalift_backend_endpoint.dart';

/// Đổi tên hoặc ghim/bỏ ghim một phiên chat AI của Admin.
class PatchAdminAiChatSessionApi extends MetaliftBackendEndpoint {
  /// Khởi tạo endpoint cập nhật phiên chat AI.
  PatchAdminAiChatSessionApi({
    required super.serviceApi,
    required Setting setting,
  }) : super(path: setting.metaLiftApi.adminAiChatSession, method: 'PATCH');
}
