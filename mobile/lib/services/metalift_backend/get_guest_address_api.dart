import 'package:metalift_mobile/core/config.dart';
import 'package:metalift_mobile/services/metalift_backend/metalift_backend_endpoint.dart';

class GetGuestAddressApi extends MetaliftBackendEndpoint {
  GetGuestAddressApi({required super.serviceApi, required Setting setting})
    : super(path: setting.metaLiftApi.guestAddress, method: 'GET');
}
