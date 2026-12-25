import 'package:metalift_mobile/core/config.dart';
import 'package:metalift_mobile/services/metalift_backend/metalift_backend_endpoint.dart';

/// Gửi request GET qua endpoint Meta Lift đã đăng ký.
class GetEngineerOverviewApi extends MetaliftBackendEndpoint {
  /// Tạo client endpoint với Setting và ServiceApi dùng chung.
  GetEngineerOverviewApi({required super.serviceApi, required Setting setting})
    : super(path: setting.metaLiftApi.engineerOverview, method: 'GET');
}
