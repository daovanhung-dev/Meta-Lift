import 'package:metalift_mobile/core/config.dart';
import 'package:metalift_mobile/services/metalift_backend/metalift_backend_endpoint.dart';

class PostAdminInstallationTemplateActivateApi extends MetaliftBackendEndpoint {
  PostAdminInstallationTemplateActivateApi({
    required super.serviceApi,
    required Setting setting,
  }) : super(path: setting.metaLiftApi.adminTemplateActivate, method: 'POST');
}
