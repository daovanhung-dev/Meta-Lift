import 'package:metalift_mobile/core/config.dart';
import 'package:metalift_mobile/services/metalift_backend/metalift_backend_endpoint.dart';

/// Gửi request GET chi tiết lịch khảo sát Kỹ thuật.
class GetEngineerVisitScheduleDetailApi extends MetaliftBackendEndpoint {
  /// Tạo client endpoint với Setting và ServiceApi dùng chung.
  GetEngineerVisitScheduleDetailApi({
    required super.serviceApi,
    required Setting setting,
  }) : super(
         path: setting.metaLiftApi.engineerVisitScheduleDetail,
         method: 'GET',
       );
}
