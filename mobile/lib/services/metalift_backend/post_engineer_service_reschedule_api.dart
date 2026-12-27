import 'package:metalift_mobile/core/config.dart';
import 'package:metalift_mobile/services/metalift_backend/metalift_backend_endpoint.dart';

/// Ghi lại ngày bảo trì mới cùng lý do đổi lịch.
class PostEngineerServiceRescheduleApi extends MetaliftBackendEndpoint {
  /// Tạo client đổi lịch theo cấu hình Meta Lift hiện hành.
  PostEngineerServiceRescheduleApi({
    required super.serviceApi,
    required Setting setting,
  }) : super(
         path: setting.metaLiftApi.engineerServiceReschedule,
         method: 'POST',
       );
}
