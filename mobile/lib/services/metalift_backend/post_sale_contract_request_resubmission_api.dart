import 'package:metalift_mobile/core/config.dart';
import 'package:metalift_mobile/services/metalift_backend/metalift_backend_endpoint.dart';

/// Gửi thông tin bổ sung cho yêu cầu hợp đồng cần cập nhật.
class PostSaleContractRequestResubmissionApi extends MetaliftBackendEndpoint {
  /// Tạo client endpoint với Setting và ServiceApi dùng chung.
  PostSaleContractRequestResubmissionApi({
    required super.serviceApi,
    required Setting setting,
  }) : super(
         path: setting.metaLiftApi.saleContractRequestResubmission,
         method: 'POST',
       );
}
