import 'package:dio/dio.dart';
import 'package:metalift_mobile/core/config.dart';
import 'package:metalift_mobile/services/metalift_backend/metalift_backend_endpoint.dart';

/// Mở luồng SSE nhận phản hồi từng mảnh từ Trợ lý AI chỉ đọc database.
class PostAdminAiChatStreamApi extends MetaliftBackendEndpoint {
  /// Khởi tạo endpoint streaming với timeout dài và ResponseType.stream.
  PostAdminAiChatStreamApi({
    required super.serviceApi,
    required Setting setting,
  }) : super(
         path: setting.metaLiftApi.adminAiChatStream,
         method: 'POST',
         receiveTimeout: const Duration(seconds: 90),
         responseType: ResponseType.stream,
       );
}
