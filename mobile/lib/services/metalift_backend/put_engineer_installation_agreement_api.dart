import 'package:metalift_mobile/core/config.dart';
import 'package:metalift_mobile/services/metalift_backend/metalift_backend_endpoint.dart';

/// Ghi thời gian lắp đặt đã thống nhất theo Project.
class PutEngineerInstallationAgreementApi extends MetaliftBackendEndpoint {
  /// Tạo client endpoint với Setting và ServiceApi dùng chung.
  PutEngineerInstallationAgreementApi({
    required super.serviceApi,
    required Setting setting,
  }) : super(
         path: setting.metaLiftApi.engineerInstallationAgreement,
         method: 'PUT',
       );
}
