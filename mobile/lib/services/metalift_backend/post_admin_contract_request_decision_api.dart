import 'package:metalift_mobile/core/config.dart';
import 'package:metalift_mobile/services/metalift_backend/metalift_backend_endpoint.dart';

/// Gửi quyết định duyệt, từ chối hoặc yêu cầu bổ sung hồ sơ hợp đồng.
class PostAdminContractRequestDecisionApi extends MetaliftBackendEndpoint {
  /// Tạo endpoint quyết định yêu cầu hợp đồng.
  PostAdminContractRequestDecisionApi({
    required super.serviceApi,
    required Setting setting,
  }) : super(
         path: setting.metaLiftApi.adminContractRequestDecision,
         method: 'POST',
       );
}
