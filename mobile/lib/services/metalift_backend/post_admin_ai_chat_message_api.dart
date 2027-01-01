import 'package:metalift_mobile/core/config.dart';
import 'package:metalift_mobile/services/metalift_backend/metalift_backend_endpoint.dart';

/// Gửi câu hỏi tiếng Việt tới Trợ lý AI chỉ đọc database.
class PostAdminAiChatMessageApi extends MetaliftBackendEndpoint {
  PostAdminAiChatMessageApi({
    required super.serviceApi,
    required Setting setting,
  }) : super(
         path: setting.metaLiftApi.adminAiChatSend,
         method: 'POST',
         receiveTimeout: const Duration(seconds: 45),
       );
}
