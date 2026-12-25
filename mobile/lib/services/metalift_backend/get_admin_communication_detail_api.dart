import 'package:metalift_mobile/core/config.dart';
import 'package:metalift_mobile/services/metalift_backend/metalift_backend_endpoint.dart';

/// Gửi request GET /api/v1/admin/communications/{communicationId} và trả data RAW.
class GetAdminCommunicationDetailApi extends MetaliftBackendEndpoint {
  /// Tạo client cho bằng chứng hội thoại chi tiết.
  GetAdminCommunicationDetailApi({
    required super.serviceApi,
    required Setting setting,
  }) : super(path: setting.metaLiftApi.adminCommunicationDetail, method: 'GET');
}
