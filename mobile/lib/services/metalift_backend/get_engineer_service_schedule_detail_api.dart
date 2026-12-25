import 'package:metalift_mobile/core/config.dart';
import 'package:metalift_mobile/services/metalift_backend/metalift_backend_endpoint.dart';

/// Gửi request GET qua endpoint Meta Lift đã đăng ký.
class GetEngineerServiceScheduleDetailApi extends MetaliftBackendEndpoint {
  /// Tạo client endpoint với Setting và ServiceApi dùng chung.
  GetEngineerServiceScheduleDetailApi({
    required super.serviceApi,
    required Setting setting,
  }) : super(
         path: setting.metaLiftApi.engineerServiceScheduleDetail,
         method: 'GET',
       );
}
