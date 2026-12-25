import 'package:metalift_mobile/core/config.dart';
import 'package:metalift_mobile/services/metalift_backend/metalift_backend_endpoint.dart';

/// Gửi request GET /api/v1/admin/overview và trả data RAW.
class GetAdminOverviewApi extends MetaliftBackendEndpoint {
  /// Tạo client cho tổng quan Admin.
  GetAdminOverviewApi({required super.serviceApi, required Setting setting})
    : super(path: setting.metaLiftApi.adminOverview, method: 'GET');
}
