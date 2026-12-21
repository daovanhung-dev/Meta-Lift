import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:metalift_mobile/core/constants/api_constants.dart';
<<<<<<< HEAD
import 'package:metalift_mobile/core/logging/app_logger.dart';
import 'package:metalift_mobile/core/network/api_response.dart';
import 'package:metalift_mobile/core/network/api_response_handler.dart';
import 'package:metalift_mobile/core/network/dio_provider.dart';

/// Điểm gọi API chung mà các repository của mobile sử dụng.
class ApiService {
  /// Nhận kết nối Dio và logger để gửi request và xử lý phản hồi.
  ApiService({required this._dio, required AppLogger logger})
    : _responseHandler = ApiResponseHandler(logger);

  final Dio _dio;
  final ApiResponseHandler _responseHandler;

  /// Chuẩn hóa đường dẫn nghiệp vụ với /api/v1; giữ nguyên các route health.
  String _resolvePath(String path) {
    // Chuẩn hóa cả trường hợp nơi gọi truyền 'admin/session' hoặc '/admin/session'.
=======
import 'package:metalift_mobile/core/network/api_client.dart';
import 'package:metalift_mobile/core/network/api_response.dart';

/// Điểm gọi API chung mà các repository của mobile sử dụng.
class ApiService {
  /// Sử dụng ApiClient để gửi request và xử lý response.
  const ApiService(this._client);

  final ApiClient _client;

  /// Chuẩn hóa đường dẫn nghiệp vụ với /api/v1; giữ nguyên các route health.
  String _resolvePath(String path) {
>>>>>>> 44f67b6 (feat(mobile): build app codebase)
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
<<<<<<< HEAD
    return _send<T>(
      method: 'GET',
      path: path,
=======
    return _client.get<T>(
      _resolvePath(path),
>>>>>>> 44f67b6 (feat(mobile): build app codebase)
      queryParameters: queryParameters,
      dataParser: dataParser,
      options: options,
      cancelToken: cancelToken,
    );
  }

<<<<<<< HEAD
  /// Gửi POST tới endpoint nghiệp vụ, với data là JSON hoặc FormData để tải file.
=======
  /// Gửi POST tới endpoint nghiệp vụ và phân tích envelope chuẩn.
>>>>>>> 44f67b6 (feat(mobile): build app codebase)
  Future<ApiEnvelope<T>> post<T>(
    String path, {
    Object? data,
    Map<String, Object?>? queryParameters,
    T Function(Object? rawData)? dataParser,
    Options? options,
    CancelToken? cancelToken,
  }) {
<<<<<<< HEAD
    return _send<T>(
      method: 'POST',
      path: path,
=======
    return _client.post<T>(
      _resolvePath(path),
>>>>>>> 44f67b6 (feat(mobile): build app codebase)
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
<<<<<<< HEAD
    return _send<T>(
      method: 'PUT',
      path: path,
=======
    return _client.put<T>(
      _resolvePath(path),
>>>>>>> 44f67b6 (feat(mobile): build app codebase)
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
<<<<<<< HEAD
    return _send<T>(
      method: 'PATCH',
      path: path,
=======
    return _client.patch<T>(
      _resolvePath(path),
>>>>>>> 44f67b6 (feat(mobile): build app codebase)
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
<<<<<<< HEAD
    return _send<T>(
      method: 'DELETE',
      path: path,
=======
    return _client.delete<T>(
      _resolvePath(path),
>>>>>>> 44f67b6 (feat(mobile): build app codebase)
      queryParameters: queryParameters,
      dataParser: dataParser,
      options: options,
      cancelToken: cancelToken,
    );
  }
<<<<<<< HEAD

  /// Chuẩn hóa endpoint, gửi HTTP request và trả response hoặc lỗi đã xử lý.
  Future<ApiEnvelope<T>> _send<T>({
    required String method,
    required String path,
    Object? data,
    Map<String, Object?>? queryParameters,
    T Function(Object? rawData)? dataParser,
    Options? options,
    CancelToken? cancelToken,
  }) async {
    // Bước 1. Xác định endpoint và HTTP method của request.
    final endpoint = _resolvePath(path);
    final requestOptions = (options ?? Options()).copyWith(method: method);
    try {
      // Bước 2. Gửi request qua Dio. Interceptor tự bổ sung header và token.
      final response = await _dio.request<Object?>(
        endpoint,
        data: data,
        queryParameters: queryParameters,
        options: requestOptions,
        cancelToken: cancelToken,
      );
      // Bước 3. Chuyển JSON trả về thành ApiEnvelope cho repository.
      return _responseHandler.parseSuccessResponse<T>(response, dataParser);
    } on DioException catch (error) {
      // Chuẩn hóa lỗi HTTP hoặc kết nối để ViewModel có một kiểu lỗi chung.
      throw _responseHandler.mapDioException(error);
    }
  }
}

/// Cung cấp một ApiService dùng chung cho các repository của ứng dụng.
final apiServiceProvider = Provider<ApiService>((ref) {
  // Riverpod lấy Dio và logger đã được tạo trong các provider tương ứng.
  return ApiService(
    dio: ref.watch(dioProvider),
    logger: ref.watch(appLoggerProvider),
  );
=======
}

/// Chia sẻ một ApiService dùng ApiClient đã cấu hình chung của ứng dụng.
final apiServiceProvider = Provider<ApiService>((ref) {
  return ApiService(ref.watch(apiClientProvider));
>>>>>>> 44f67b6 (feat(mobile): build app codebase)
});
