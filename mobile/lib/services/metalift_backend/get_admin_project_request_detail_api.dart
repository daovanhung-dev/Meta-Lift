import 'package:metalift_mobile/core/config.dart';
import 'package:metalift_mobile/services/metalift_backend/metalift_backend_endpoint.dart';

/// Gửi request GET /api/v1/admin/project-requests/{requestId} và trả data RAW.
class GetAdminProjectRequestDetailApi extends MetaliftBackendEndpoint {
  /// Tạo client cho một yêu cầu bàn giao dự án.
  GetAdminProjectRequestDetailApi({
    required super.serviceApi,
    required Setting setting,
  }) : super(
         path: setting.metaLiftApi.adminProjectRequestDetail,
         method: 'GET',
       );
}
