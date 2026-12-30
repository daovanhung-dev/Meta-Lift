import 'package:metalift_mobile/core/config.dart';
import 'package:metalift_mobile/services/metalift_backend/metalift_backend_endpoint.dart';

class GetAdminScheduleChangeRequestDetailApi extends MetaliftBackendEndpoint {
  GetAdminScheduleChangeRequestDetailApi({
    required super.serviceApi,
    required Setting setting,
  }) : super(
         path: setting.metaLiftApi.adminScheduleChangeRequestDetail,
         method: 'GET',
       );
}
