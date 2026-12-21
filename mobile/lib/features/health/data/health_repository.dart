import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:metalift_mobile/core/constants/api_constants.dart';
import 'package:metalift_mobile/core/network/api_service.dart';
<<<<<<< HEAD
import 'package:metalift_mobile/features/health/data/health_model.dart';
=======

/// Dữ liệu kiểm tra kết nối và trạng thái sẵn sàng của backend.
class HealthCheckResult {
  const HealthCheckResult({
    required this.endpoint,
    required this.status,
    required this.businessCode,
    required this.message,
    required this.traceId,
  });

  final String endpoint;
  final String status;
  final String businessCode;
  final String message;
  final String traceId;
}
>>>>>>> 44f67b6 (feat(mobile): build app codebase)

/// Gọi hai API kiểm tra server thông qua ApiService dùng chung.
class HealthRepository {
  const HealthRepository(this._apiService);

  final ApiService _apiService;

<<<<<<< HEAD
  /// Kiểm tra backend đang hoạt động hoặc sẵn sàng truy cập database.
  Future<HealthCheckResult> check({bool readiness = false}) async {
    // Chọn endpoint tùy theo nút kiểm tra mà người dùng đã bấm.
    final path = readiness
        ? ApiConstants.healthReadyPath
        : ApiConstants.healthLivePath;

    // Gọi API qua service chung và nhận phần data dưới dạng Map JSON.
=======
  /// Kiểm tra tiến trình backend có đang hoạt động hay không.
  Future<HealthCheckResult> checkLiveness() {
    return _check(ApiConstants.healthLivePath);
  }

  /// Kiểm tra backend có sẵn sàng truy cập database của server hay không.
  Future<HealthCheckResult> checkReadiness() {
    return _check(ApiConstants.healthReadyPath);
  }

  /// Gọi endpoint health và chuyển ApiEnvelope thành HealthCheckResult cho UI.
  Future<HealthCheckResult> _check(String path) async {
>>>>>>> 44f67b6 (feat(mobile): build app codebase)
    final envelope = await _apiService.get<Map<String, dynamic>>(
      path,
      dataParser: (Object? raw) {
        if (raw is Map<String, dynamic>) {
          return raw;
        }
        return const <String, dynamic>{};
      },
    );
<<<<<<< HEAD
    // Chuyển response chung thành model mà màn hình kiểm tra server cần.
=======
>>>>>>> 44f67b6 (feat(mobile): build app codebase)
    final statusValue = envelope.data?['status']?.toString() ?? 'unknown';
    return HealthCheckResult(
      endpoint: path,
      status: statusValue,
      businessCode: envelope.businessCode,
      message: envelope.message,
      traceId: envelope.traceId,
    );
  }
}

/// Cung cấp repository cho các màn hình cần kiểm tra backend.
final healthRepositoryProvider = Provider<HealthRepository>((ref) {
  return HealthRepository(ref.watch(apiServiceProvider));
});
