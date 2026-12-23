import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:metalift_mobile/core/config.dart';

/// Cung cấp access token và làm mới phiên cho các request được bảo vệ.
abstract interface class AuthTokenSession {
  /// Trả access token hiện có sau khi khôi phục phiên đã ghi nhớ.
  Future<String?> currentAccessToken();

  /// Làm mới access token và trả null nếu phiên không còn hợp lệ.
  Future<String?> refreshAccessToken();
}

/// Cung cấp coordinator xác thực cho ServiceApi.
final authTokenSessionProvider = Provider<AuthTokenSession>((ref) {
  throw StateError('AuthTokenSession chưa được đăng ký khi khởi tạo ứng dụng.');
});

/// Gửi request HTTP tới server được chọn và trả lại response data.
class ServiceApi {
  ServiceApi({
    required Setting setting,
    this._authSession,
    Map<String, Dio>? clients,
  }) : _clients = Map<String, Dio>.unmodifiable(
         clients ?? _buildClients(setting),
       );

  final Map<String, Dio> _clients;
  final AuthTokenSession? _authSession;

  /// Đóng các client khi scope sở hữu ServiceApi kết thúc.
  void close() {
    for (final client in _clients.values) {
      client.close();
    }
  }

  /// Gửi GET với query parameters tùy chọn.
  Future<Object?> get({
    required String server,
    required String path,
    Map<String, Object?>? queryParameters,
    Map<String, Object?>? headers,
  }) {
    return request(
      server: server,
      path: path,
      method: 'GET',
      queryParameters: queryParameters,
      headers: headers,
    );
  }

  /// Gửi POST với body JSON tùy chọn.
  Future<Object?> post({
    required String server,
    required String path,
    Object? data,
    Map<String, Object?>? queryParameters,
    Map<String, Object?>? headers,
  }) {
    return request(
      server: server,
      path: path,
      method: 'POST',
      data: data,
      queryParameters: queryParameters,
      headers: headers,
    );
  }

  /// Gửi PUT với body JSON tùy chọn.
  Future<Object?> put({
    required String server,
    required String path,
    Object? data,
    Map<String, Object?>? queryParameters,
    Map<String, Object?>? headers,
  }) {
    return request(
      server: server,
      path: path,
      method: 'PUT',
      data: data,
      queryParameters: queryParameters,
      headers: headers,
    );
  }

  /// Gửi PATCH với body JSON tùy chọn.
  Future<Object?> patch({
    required String server,
    required String path,
    Object? data,
    Map<String, Object?>? queryParameters,
    Map<String, Object?>? headers,
  }) {
    return request(
      server: server,
      path: path,
      method: 'PATCH',
      data: data,
      queryParameters: queryParameters,
      headers: headers,
    );
  }

  /// Gửi DELETE với query parameters và body tùy chọn.
  Future<Object?> delete({
    required String server,
    required String path,
    Object? data,
    Map<String, Object?>? queryParameters,
    Map<String, Object?>? headers,
  }) {
    return request(
      server: server,
      path: path,
      method: 'DELETE',
      data: data,
      queryParameters: queryParameters,
      headers: headers,
    );
  }

  /// Chọn client theo alias, gửi request và trả response data RAW.
  Future<Object?> request({
    required String server,
    required String path,
    required String method,
    Object? data,
    Map<String, Object?>? queryParameters,
    Map<String, Object?>? headers,
  }) async {
    final client = _clients[server];
    if (client == null) {
      throw ArgumentError.value(
        server,
        'server',
        'Alias server chưa được cấu hình.',
      );
    }

    final requestHeaders = Map<String, Object?>.of(headers ?? const {});
    final authSession = _authSession;
    final usesSessionToken =
        authSession != null &&
        !_isAuthPath(path) &&
        !requestHeaders.keys.any((key) => key.toLowerCase() == 'authorization');
    if (usesSessionToken) {
      final accessToken = await authSession.currentAccessToken();
      if (accessToken != null) {
        requestHeaders['Authorization'] = 'Bearer $accessToken';
      }
    }

    try {
      final response = await client.request<Object?>(
        path,
        data: data,
        queryParameters: queryParameters,
        options: Options(method: method, headers: requestHeaders),
      );
      return response.data;
    } on DioException catch (error, stackTrace) {
      if (authSession == null ||
          !usesSessionToken ||
          error.response?.statusCode != 401) {
        Error.throwWithStackTrace(error, stackTrace);
      }

      final refreshedToken = await authSession.refreshAccessToken();
      if (refreshedToken == null) {
        Error.throwWithStackTrace(error, stackTrace);
      }
      requestHeaders['Authorization'] = 'Bearer $refreshedToken';
      final response = await client.request<Object?>(
        path,
        data: data,
        queryParameters: queryParameters,
        options: Options(method: method, headers: requestHeaders),
      );
      return response.data;
    }
  }

  /// Bỏ qua refresh khi request đang gọi endpoint đăng nhập hoặc refresh.
  static bool _isAuthPath(String path) {
    return path.endsWith('/auth/login') || path.endsWith('/auth/refresh');
  }

  /// Tạo một Dio client riêng cho từng alias server trong Setting.
  static Map<String, Dio> _buildClients(Setting setting) {
    return {
      for (final server in setting.servers.entries)
        server.key: Dio(
          BaseOptions(
            baseUrl: server.value.toString(),
            connectTimeout: setting.connectTimeout,
            receiveTimeout: setting.receiveTimeout,
            headers: const {'Accept': 'application/json'},
          ),
        ),
    };
  }
}

/// Tạo ServiceApi dùng chung dựa trên cấu hình ứng dụng.
final serviceApiProvider = Provider<ServiceApi>((ref) {
  final serviceApi = ServiceApi(
    setting: ref.watch(settingProvider),
    authSession: ref.watch(authTokenSessionProvider),
  );
  ref.onDispose(serviceApi.close);
  return serviceApi;
});

/// Cung cấp transport RAW không gắn phiên cho login và refresh.
final rawServiceApiProvider = Provider<ServiceApi>((ref) {
  final serviceApi = ServiceApi(setting: ref.watch(settingProvider));
  ref.onDispose(serviceApi.close);
  return serviceApi;
});
