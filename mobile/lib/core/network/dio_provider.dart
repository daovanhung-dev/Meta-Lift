import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:metalift_mobile/core/config/app_config.dart';
import 'package:metalift_mobile/core/network/interceptors/request_headers_interceptor.dart';
import 'package:metalift_mobile/core/storage/token_storage.dart';

/// Khởi tạo một kết nối Dio dùng chung từ URL và timeout trong AppConfig.
final dioProvider = Provider<Dio>((ref) {
  final config = ref.watch(appConfigProvider);
  final tokenStorage = ref.watch(tokenStorageProvider);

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
  ref.onDispose(dio.close);
  return dio;
});
