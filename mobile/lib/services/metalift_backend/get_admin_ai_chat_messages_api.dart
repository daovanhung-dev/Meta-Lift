import 'package:metalift_mobile/core/config.dart';
import 'package:metalift_mobile/services/metalift_backend/metalift_backend_endpoint.dart';

/// Đọc lịch sử tin nhắn của một phiên chat AI của Admin.
class GetAdminAiChatMessagesApi extends MetaliftBackendEndpoint {
  GetAdminAiChatMessagesApi({
    required super.serviceApi,
    required Setting setting,
  }) : super(path: setting.metaLiftApi.adminAiChatMessages, method: 'GET');
}
