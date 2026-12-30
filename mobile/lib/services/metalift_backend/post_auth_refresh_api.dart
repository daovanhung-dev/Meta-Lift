import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:metalift_mobile/core/config.dart';
import 'package:metalift_mobile/services/metalift_backend/metalift_backend_endpoint.dart';

/// API POST /api/v1/auth/refresh; trả response data RAW cho controller xử lý.
class PostAuthRefreshApi extends MetaliftBackendEndpoint {
  /// Tạo client cho endpoint /api/v1/auth/refresh.
  PostAuthRefreshApi({required super.serviceApi, required Setting setting})
    : super(
        path: kIsWeb
            ? setting.metaLiftApi.authWebRefresh
            : setting.metaLiftApi.authRefresh,
        method: 'POST',
      );
}
