import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:metalift_mobile/core/logging/app_logger.dart';
import 'package:metalift_mobile/core/network/api_response.dart';
import 'package:metalift_mobile/core/network/api_response_handler.dart';
import 'package:metalift_mobile/core/network/dio_provider.dart';

// Giữ đường dẫn import cũ cho những nơi đã dùng dioProvider từ file này.
export 'package:metalift_mobile/core/network/dio_provider.dart'
    show dioProvider;

/// Gửi HTTP request qua Dio và chuyển response thành kiểu dữ liệu chung của app.
class ApiClient {
  /// Nhận kết nối Dio đã cấu hình cùng logger để sử dụng cho mọi request.
  ApiClient({required this._dio, required AppLogger logger})
    : _responseHandler = ApiResponseHandler(logger);

  final Dio _dio;
  final ApiResponseHandler _responseHandler;

  /// Đọc dữ liệu theo path và các query parameter.
  Future<ApiEnvelope<T>> get<T>(
    String path, {
    Map<String, Object?>? queryParameters,
    T Function(Object? rawData)? dataParser,
    Options? options,
    CancelToken? cancelToken,
  }) {
    return _send<T>(
      method: 'GET',
      path: path,
      queryParameters: queryParameters,
      dataParser: dataParser,
      options: options,
      cancelToken: cancelToken,
    );
  }

  /// Gửi dữ liệu để tạo resource hoặc thực hiện một thao tác nghiệp vụ.
  Future<ApiEnvelope<T>> post<T>(
    String path, {
    Object? data,
    Map<String, Object?>? queryParameters,
    T Function(Object? rawData)? dataParser,
    Options? options,
    CancelToken? cancelToken,
  }) {
    return _send<T>(
      method: 'POST',
      path: path,
      data: data,
      queryParameters: queryParameters,
      dataParser: dataParser,
      options: options,
      cancelToken: cancelToken,
    );
  }

  /// Gửi dữ liệu thay thế hoặc cập nhật toàn bộ resource.
  Future<ApiEnvelope<T>> put<T>(
    String path, {
    Object? data,
    Map<String, Object?>? queryParameters,
    T Function(Object? rawData)? dataParser,
    Options? options,
    CancelToken? cancelToken,
  }) {
    return _send<T>(
      method: 'PUT',
      path: path,
      data: data,
      queryParameters: queryParameters,
      dataParser: dataParser,
      options: options,
      cancelToken: cancelToken,
    );
  }

  /// Gửi các trường cần cập nhật của resource.
  Future<ApiEnvelope<T>> patch<T>(
    String path, {
    Object? data,
    Map<String, Object?>? queryParameters,
    T Function(Object? rawData)? dataParser,
    Options? options,
    CancelToken? cancelToken,
  }) {
    return _send<T>(
      method: 'PATCH',
      path: path,
      data: data,
      queryParameters: queryParameters,
      dataParser: dataParser,
      options: options,
      cancelToken: cancelToken,
    );
  }

  /// Yêu cầu xóa resource tại endpoint được cung cấp.
  Future<ApiEnvelope<T>> delete<T>(
    String path, {
    Map<String, Object?>? queryParameters,
    T Function(Object? rawData)? dataParser,
    Options? options,
    CancelToken? cancelToken,
  }) {
    return _send<T>(
      method: 'DELETE',
      path: path,
      queryParameters: queryParameters,
      dataParser: dataParser,
      options: options,
      cancelToken: cancelToken,
    );
  }

  /// Gửi file và trường dữ liệu bằng multipart/form-data.
  Future<ApiEnvelope<T>> uploadMultipart<T>(
    String path, {
    required FormData formData,
    T Function(Object? rawData)? dataParser,
    Options? options,
    CancelToken? cancelToken,
  }) {
    return _send<T>(
      method: 'POST',
      path: path,
      data: formData,
      dataParser: dataParser,
      options: options,
      cancelToken: cancelToken,
    );
  }

  /// Điểm gửi request chung, trả về ApiEnvelope hoặc ném ApiException nếu lỗi.
  Future<ApiEnvelope<T>> _send<T>({
    required String method,
    required String path,
    Object? data,
    Map<String, Object?>? queryParameters,
    T Function(Object? rawData)? dataParser,
    Options? options,
    CancelToken? cancelToken,
  }) async {
    final requestOptions = (options ?? Options()).copyWith(method: method);
    try {
      final response = await _dio.request<Object?>(
        path,
        data: data,
        queryParameters: queryParameters,
        options: requestOptions,
        cancelToken: cancelToken,
      );
      return _responseHandler.parseSuccessResponse<T>(response, dataParser);
    } on DioException catch (error) {
      throw _responseHandler.mapDioException(error);
    }
  }
}

/// Chia sẻ ApiClient cho các service và repository trong phạm vi ứng dụng.
final apiClientProvider = Provider<ApiClient>((ref) {
  return ApiClient(
    dio: ref.watch(dioProvider),
    logger: ref.watch(appLoggerProvider),
  );
});
