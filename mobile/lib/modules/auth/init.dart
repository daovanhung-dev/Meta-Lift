import 'package:metalift_mobile/core/config.dart';
import 'package:metalift_mobile/core/database.dart';
import 'package:metalift_mobile/core/query_database/auth.dart';
import 'package:metalift_mobile/core/service_api.dart';
import 'package:metalift_mobile/modules/auth/login/controller.dart';
import 'package:metalift_mobile/modules/auth/register/controller.dart';
import 'package:metalift_mobile/services/metalift_backend/post_auth_first_password_api.dart';
import 'package:metalift_mobile/services/metalift_backend/post_auth_login_api.dart';
import 'package:metalift_mobile/services/metalift_backend/post_auth_refresh_api.dart';
import 'package:metalift_mobile/services/metalift_backend/post_auth_web_logout_api.dart';
import 'package:metalift_mobile/services/metalift_backend/post_guest_registration_api.dart';

/// Controller đăng nhập và tự đăng ký dùng API/database từ composition root.
class AuthModule {
  AuthModule({
    required ServiceApi authServiceApi,
    required AppDatabase database,
    required Setting setting,
  }) : login = LoginController(
         loginApi: PostAuthLoginApi(
           serviceApi: authServiceApi,
           setting: setting,
         ),
         firstPasswordApi: PostAuthFirstPasswordApi(
           serviceApi: authServiceApi,
           setting: setting,
         ),
         refreshApi: PostAuthRefreshApi(
           serviceApi: authServiceApi,
           setting: setting,
         ),
         authTokensQuery: AuthTokensQuery(database),
         webLogoutApi: PostAuthWebLogoutApi(
           serviceApi: authServiceApi,
           setting: setting,
         ),
       ),
       registration = CustomerRegistrationController(
         registrationApi: PostGuestRegistrationApi(
           serviceApi: authServiceApi,
           setting: setting,
         ),
       );

  final LoginController login;
  final CustomerRegistrationController registration;
}
