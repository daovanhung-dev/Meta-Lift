import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:metalift_mobile/core/config/app_config.dart';
import 'package:metalift_mobile/core/network/interceptors/request_headers_interceptor.dart';
import 'package:metalift_mobile/core/storage/token_storage.dart';

/// Khởi tạo một kết nối Dio dùng chung từ URL và timeout trong AppConfig.
final dioProvider = Provider<Dio>((ref) {
  // Lấy domain, thời gian chờ và kho token từ cấu hình dùng chung.
  final config = ref.watch(appConfigProvider);
  final tokenStorage = ref.watch(tokenStorageProvider);

  // Tạo HTTP client. Mỗi path được ghép với baseUrl của ứng dụng.
  final dio = Dio(
    BaseOptions(
      baseUrl: config.apiBaseUrl.toString(),
      connectTimeout: config.connectTimeout,
      receiveTimeout: config.receiveTimeout,
      responseType: ResponseType.json,
    ),
  );

  // Mọi request qua Dio đều được interceptor bổ sung các header cần thiết.
  dio.interceptors.add(RequestHeadersInterceptor(tokenStorage: tokenStorage));
  // Đóng kết nối khi provider bị giải phóng.
  ref.onDispose(dio.close);
  return dio;
});
