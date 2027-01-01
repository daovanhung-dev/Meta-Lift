import 'package:dio/dio.dart';
import 'package:metalift_mobile/services/metalift_backend/metalift_backend_endpoint.dart';

/// Bọc một thao tác quy trình dùng HTTP method và path đã cấu hình.
class WorkflowOperationApi extends MetaliftBackendEndpoint {
  /// Tạo endpoint cho một thao tác QT-KT-01.
  const WorkflowOperationApi({
    required super.serviceApi,
    required super.path,
    required super.method,
  });

  /// Chuyển khóa path camelCase từ controller sang tên biến path backend.
  @override
  Future<Object?> call({
    Map<String, String> pathParameters = const {},
    Map<String, Object?>? queryParameters,
    Object? data,
    Map<String, Object?>? headers,
    CancelToken? cancelToken,
  }) => super.call(
    pathParameters: {
      for (final entry in pathParameters.entries)
        path.contains('{${entry.key}}')
                ? entry.key
                : _toBackendPathKey(entry.key):
            entry.value,
    },
    queryParameters: queryParameters,
    data: data,
    headers: headers,
    cancelToken: cancelToken,
  );

  /// Chuẩn hóa một khóa camelCase thành snake_case.
  String _toBackendPathKey(String key) => key.replaceAllMapped(
    RegExp(r'[A-Z]'),
    (match) => '_${match.group(0)!.toLowerCase()}',
  );
}
