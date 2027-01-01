import 'package:dio/dio.dart';
import 'package:metalift_mobile/core/service_api.dart';

/// Gửi request tới một endpoint Meta Lift và trả response data RAW.
abstract class MetaliftBackendEndpoint {
  /// Gắn transport, HTTP method và path endpoint cho API cụ thể.
  const MetaliftBackendEndpoint({
    required this.serviceApi,
    required this.path,
    required this.method,
    this.receiveTimeout,
    this.responseType,
  });

  final ServiceApi serviceApi;
  final String path;
  final String method;
  final Duration? receiveTimeout;
  final ResponseType? responseType;

  /// Gửi request với path/query/body tùy endpoint và trả response data nguyên bản.
  Future<Object?> call({
    Map<String, String> pathParameters = const {},
    Map<String, Object?>? queryParameters,
    Object? data,
    Map<String, Object?>? headers,
    CancelToken? cancelToken,
  }) {
    var resolvedPath = path;
    for (final parameter in pathParameters.entries) {
      resolvedPath = resolvedPath.replaceAll(
        '{${parameter.key}}',
        Uri.encodeComponent(parameter.value),
      );
    }
    if (RegExp(r'\{[^}]+\}').hasMatch(resolvedPath)) {
      throw ArgumentError.value(
        pathParameters,
        'pathParameters',
        'Thiếu tham số path bắt buộc cho endpoint $path.',
      );
    }
    return serviceApi.request(
      server: 'metalift',
      path: resolvedPath,
      method: method,
      data: data,
      queryParameters: queryParameters,
      headers: headers,
      receiveTimeout: receiveTimeout,
      responseType: responseType,
      cancelToken: cancelToken,
    );
  }
}
