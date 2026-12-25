import 'package:metalift_mobile/modules/common/profile/controller.dart';
import 'package:metalift_mobile/services/metalift_backend/role_workflow_api.dart';

/// Controllers dùng chung cho các màn tài khoản và kích hoạt.
class CommonModule {
  CommonModule({required RoleWorkflowApi api})
    : profile = CommonProfileController(api: api);

  final CommonProfileController profile;
}
