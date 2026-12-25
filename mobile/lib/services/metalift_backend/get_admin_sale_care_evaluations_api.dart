import 'package:metalift_mobile/core/config.dart';
import 'package:metalift_mobile/services/metalift_backend/metalift_backend_endpoint.dart';

/// Gửi request GET /api/v1/admin/sales/{saleId}/care-evaluations và trả data RAW.
class GetAdminSaleCareEvaluationsApi extends MetaliftBackendEndpoint {
  /// Tạo client cho điểm chăm sóc của Sale.
  GetAdminSaleCareEvaluationsApi({
    required super.serviceApi,
    required Setting setting,
  }) : super(path: setting.metaLiftApi.adminSaleCareEvaluations, method: 'GET');
}
