import 'package:metalift_mobile/core/config.dart';
import 'package:metalift_mobile/services/metalift_backend/metalift_backend_endpoint.dart';

/// Gửi yêu cầu đổi hoặc hủy lịch khảo sát tới hàng chờ Admin.
class PostEngineerVisitScheduleChangeRequestApi
    extends MetaliftBackendEndpoint {
  /// Tạo client endpoint với Setting và ServiceApi dùng chung.
  PostEngineerVisitScheduleChangeRequestApi({
    required super.serviceApi,
    required Setting setting,
  }) : super(
         path: setting.metaLiftApi.engineerVisitScheduleChangeRequest,
         method: 'POST',
       );
}
