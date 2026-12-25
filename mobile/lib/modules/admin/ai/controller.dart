import 'package:metalift_mobile/modules/admin/admin_models.dart';
import 'package:metalift_mobile/modules/admin/shared/controller_support.dart';
import 'package:metalift_mobile/services/metalift_backend/get_admin_ai_findings_api.dart';
import 'package:metalift_mobile/services/metalift_backend/get_admin_ai_instruction_requests_api.dart';
import 'package:metalift_mobile/services/metalift_backend/post_admin_ai_instruction_api.dart';

/// Đọc findings AI và xác thực nội dung chỉ thị của Admin.
class AdminAiController extends AdminControllerSupport {
  /// Gắn endpoint findings, requests và instructions.
  AdminAiController({
    required this.aiFindingsApi,
    required this.aiInstructionRequestsApi,
    required this.aiInstructionApi,
  });

  final GetAdminAiFindingsApi aiFindingsApi;
  final GetAdminAiInstructionRequestsApi aiInstructionRequestsApi;
  final PostAdminAiInstructionApi aiInstructionApi;

  /// Tải lại findings và các yêu cầu chỉ thị đã tồn tại trên backend.
  Future<AdminAiPageData> loadAiPage() async {
    final responses = await readTogether([
      () => aiFindingsApi.call(
        queryParameters: const {'page': 1, 'pageSize': 50},
      ),
      () => aiInstructionRequestsApi.call(
        queryParameters: const {'status': 'WAITING', 'page': 1, 'pageSize': 50},
      ),
      () => aiInstructionRequestsApi.call(
        queryParameters: const {
          'status': 'ANSWERED',
          'page': 1,
          'pageSize': 50,
        },
      ),
    ]);
    return AdminAiPageData(
      findings: adminResponseList(responses[0])
          .map(AdminAiFindingModel.fromJson)
          .toList(),
      requests: adminResponseList(responses[1])
          .map(AdminAiInstructionRequestModel.fromJson)
          .toList(),
      instructionHistory: adminResponseList(responses[2])
          .map(AdminAiInstructionRequestModel.fromJson)
          .toList(),
    );
  }

  /// Gửi nội dung Admin cho một yêu cầu AI đang chờ.
  Future<void> issueAiInstruction({
    required String requestId,
    required String content,
  }) async {
    final normalizedContent = content.trim();
    if (normalizedContent.isEmpty) {
      throw const AdminApiException('Nội dung chỉ thị không được để trống.');
    }
    final payload = {'content': normalizedContent};
    final operation = 'ai-instruction:$requestId';
    final key = idempotencyKey(operation, payload);
    await readData(
      aiInstructionApi.call(
        pathParameters: {'requestId': requestId},
        data: payload,
        headers: {'Idempotency-Key': key},
      ),
    );
    forgetIdempotencyKey(operation, payload);
  }
}
