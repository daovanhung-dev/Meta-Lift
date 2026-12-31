import 'package:metalift_mobile/core/config.dart';
import 'package:metalift_mobile/services/metalift_backend/metalift_backend_endpoint.dart';

/// Lấy danh sách yêu cầu tự đăng ký của khách hàng cho Admin.
class GetAdminCustomerRegistrationsApi extends MetaliftBackendEndpoint {
  GetAdminCustomerRegistrationsApi({
    required super.serviceApi,
    required Setting setting,
  }) : super(
         path: setting.metaLiftApi.adminCustomerRegistrations,
         method: 'GET',
       );
}
