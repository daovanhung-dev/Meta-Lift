import 'package:metalift_mobile/core/config.dart';
import 'package:metalift_mobile/services/metalift_backend/metalift_backend_endpoint.dart';

/// Gửi request GET chi tiết yêu cầu bàn giao dự án.
class GetSaleProjectRequestDetailApi extends MetaliftBackendEndpoint {
  /// Tạo client endpoint với Setting và ServiceApi dùng chung.
  GetSaleProjectRequestDetailApi({
    required super.serviceApi,
    required Setting setting,
  }) : super(path: setting.metaLiftApi.saleProjectRequestDetail, method: 'GET');
}
