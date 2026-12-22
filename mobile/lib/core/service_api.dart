import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:metalift_mobile/core/config.dart';

/// Gửi request HTTP tới server được chọn và trả lại response data.
class ServiceApi {
  ServiceApi({required Setting setting, Map<String, Dio>? clients})
    : _clients = Map<String, Dio>.unmodifiable(
        clients ?? _buildClients(setting),
      );

  final Map<String, Dio> _clients;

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
    return _request(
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
    return _request(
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
    return _request(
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
    return _request(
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
    return _request(
      server: server,
      path: path,
      method: 'DELETE',
      data: data,
      queryParameters: queryParameters,
      headers: headers,
    );
  }

  /// Chọn client theo alias, thực hiện request và trả về response data.
  Future<Object?> _request({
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

    final response = await client.request<Object?>(
      path,
      data: data,
      queryParameters: queryParameters,
      options: Options(method: method, headers: headers),
    );
    return response.data;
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
  final serviceApi = ServiceApi(setting: ref.watch(settingProvider));
  ref.onDispose(serviceApi.close);
  return serviceApi;
});
