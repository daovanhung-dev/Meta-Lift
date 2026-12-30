import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:metalift_mobile/core/config.dart';
import 'package:metalift_mobile/services/metalift_backend/metalift_backend_endpoint.dart';

/// API POST /api/v1/auth/login; trả response data RAW cho controller xử lý.
class PostAuthLoginApi extends MetaliftBackendEndpoint {
  /// Tạo client cho endpoint /api/v1/auth/login.
  PostAuthLoginApi({required super.serviceApi, required Setting setting})
    : super(
        path: kIsWeb
            ? setting.metaLiftApi.authWebLogin
            : setting.metaLiftApi.authLogin,
        method: 'POST',
      );
}
