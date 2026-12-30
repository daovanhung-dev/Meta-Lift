import 'package:metalift_mobile/core/config.dart';
import 'package:metalift_mobile/services/metalift_backend/metalift_backend_endpoint.dart';

class PatchSaleFollowUpApi extends MetaliftBackendEndpoint {
  PatchSaleFollowUpApi({
    required super.serviceApi,
    required Setting setting,
  }) : super(path: setting.metaLiftApi.saleFollowUpDetail, method: 'PATCH');
}
