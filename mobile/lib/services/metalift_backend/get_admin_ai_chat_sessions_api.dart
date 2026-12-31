import 'package:metalift_mobile/core/config.dart';
import 'package:metalift_mobile/services/metalift_backend/metalift_backend_endpoint.dart';

/// Đọc danh sách các phiên chat AI của Admin toàn cục.
class GetAdminAiChatSessionsApi extends MetaliftBackendEndpoint {
  GetAdminAiChatSessionsApi({
    required super.serviceApi,
    required Setting setting,
  }) : super(path: setting.metaLiftApi.adminAiChatSessions, method: 'GET');
}
