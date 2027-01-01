import 'package:metalift_mobile/core/config.dart';
import 'package:metalift_mobile/services/metalift_backend/metalift_backend_endpoint.dart';

/// Lấy bản tin điều hành tức thì (KPI sống, cảnh báo, gợi ý động) cho Trợ lý AI.
class GetAdminAiChatBriefingApi extends MetaliftBackendEndpoint {
  /// Khởi tạo endpoint đọc briefing nhanh của Trợ lý AI.
  GetAdminAiChatBriefingApi({
    required super.serviceApi,
    required Setting setting,
  }) : super(path: setting.metaLiftApi.adminAiChatBriefing, method: 'GET');
}
