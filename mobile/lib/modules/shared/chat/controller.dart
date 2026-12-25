import 'package:dio/dio.dart';
import 'package:metalift_mobile/services/metalift_backend/role_workflow_api.dart';

class SharedChatController {
  SharedChatController({required this.api});
  final RoleWorkflowApi api;
  Future<Object?> request(
    String key, {
    String? lead,
    String? code,
    String? peer,
    Map<String, Object?>? body,
    bool revoke = false,
    int? before,
  }) async {
    try {
      final raw = await api.call(
        key,
        pathParameters: {'leadId': ?lead},
        headers: {'X-Chat-Invite': ?code},
        queryParameters: {
          'peer': ?peer,
          if (revoke) 'revoke': true,
          'before': ?before,
        },
        data: body,
      );
      return (raw as Map)['data'];
    } on DioException catch (e) {
      if (e.response?.statusCode == 401) throw 'Phiên hoặc mã mời đã hết hạn.';
      if (e.response?.statusCode == 403) {
        throw 'Bạn không còn quyền trao đổi trong hồ sơ này.';
      }
      throw 'Không thể kết nối. Vui lòng thử lại.';
    }
  }
}
