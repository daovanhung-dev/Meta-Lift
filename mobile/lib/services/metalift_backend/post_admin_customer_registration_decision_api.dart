import 'package:metalift_mobile/core/config.dart';
import 'package:metalift_mobile/services/metalift_backend/metalift_backend_endpoint.dart';

/// Gửi quyết định duyệt (kèm phân công Sale) hoặc từ chối đăng ký khách hàng.
class PostAdminCustomerRegistrationDecisionApi extends MetaliftBackendEndpoint {
  PostAdminCustomerRegistrationDecisionApi({
    required super.serviceApi,
    required Setting setting,
  }) : super(
         path: setting.metaLiftApi.adminCustomerRegistrationDecision,
         method: 'POST',
       );
}
