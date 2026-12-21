import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:metalift_mobile/core/constants/api_constants.dart';
import 'package:metalift_mobile/core/network/api_client.dart';
import 'package:metalift_mobile/core/network/api_response.dart';

/// Điểm gọi API chung mà các repository của mobile sử dụng.
class ApiService {
  /// Sử dụng ApiClient để gửi request và xử lý response.
  const ApiService(this._client);

  final ApiClient _client;

  /// Chuẩn hóa đường dẫn nghiệp vụ với /api/v1; giữ nguyên các route health.
  String _resolvePath(String path) {
    final normalized = path.startsWith('/') ? path : '/$path';
    if (normalized == ApiConstants.healthLivePath ||
        normalized == ApiConstants.healthReadyPath) {
      return normalized;
    }
    if (normalized == ApiConstants.apiV1Prefix ||
        normalized.startsWith('${ApiConstants.apiV1Prefix}/')) {
      return normalized;
    }
    return '${ApiConstants.apiV1Prefix}$normalized';
  }

  /// Đọc dữ liệu từ server, trả ApiEnvelope chứa data kiểu T.
  Future<ApiEnvelope<T>> get<T>(
    String path, {
    Map<String, Object?>? queryParameters,
    T Function(Object? rawData)? dataParser,
    Options? options,
    CancelToken? cancelToken,
  }) {
    return _client.get<T>(
      _resolvePath(path),
      queryParameters: queryParameters,
      dataParser: dataParser,
      options: options,
      cancelToken: cancelToken,
    );
  }

  /// Gửi POST tới endpoint nghiệp vụ và phân tích envelope chuẩn.
  Future<ApiEnvelope<T>> post<T>(
    String path, {
    Object? data,
    Map<String, Object?>? queryParameters,
    T Function(Object? rawData)? dataParser,
    Options? options,
    CancelToken? cancelToken,
  }) {
    return _client.post<T>(
      _resolvePath(path),
      data: data,
      queryParameters: queryParameters,
      dataParser: dataParser,
      options: options,
      cancelToken: cancelToken,
    );
  }

  /// Gửi PUT tới endpoint nghiệp vụ và phân tích envelope chuẩn.
  Future<ApiEnvelope<T>> put<T>(
    String path, {
    Object? data,
    Map<String, Object?>? queryParameters,
    T Function(Object? rawData)? dataParser,
    Options? options,
    CancelToken? cancelToken,
  }) {
    return _client.put<T>(
      _resolvePath(path),
      data: data,
      queryParameters: queryParameters,
      dataParser: dataParser,
      options: options,
      cancelToken: cancelToken,
    );
  }

  /// Gửi PATCH tới endpoint nghiệp vụ và phân tích envelope chuẩn.
  Future<ApiEnvelope<T>> patch<T>(
    String path, {
    Object? data,
    Map<String, Object?>? queryParameters,
    T Function(Object? rawData)? dataParser,
    Options? options,
    CancelToken? cancelToken,
  }) {
    return _client.patch<T>(
      _resolvePath(path),
      data: data,
      queryParameters: queryParameters,
      dataParser: dataParser,
      options: options,
      cancelToken: cancelToken,
    );
  }

  /// Gửi DELETE tới endpoint nghiệp vụ và phân tích envelope chuẩn.
  Future<ApiEnvelope<T>> delete<T>(
    String path, {
    Map<String, Object?>? queryParameters,
    T Function(Object? rawData)? dataParser,
    Options? options,
    CancelToken? cancelToken,
  }) {
    return _client.delete<T>(
      _resolvePath(path),
      queryParameters: queryParameters,
      dataParser: dataParser,
      options: options,
      cancelToken: cancelToken,
    );
  }
}

/// Chia sẻ một ApiService dùng ApiClient đã cấu hình chung của ứng dụng.
final apiServiceProvider = Provider<ApiService>((ref) {
  return ApiService(ref.watch(apiClientProvider));
});
