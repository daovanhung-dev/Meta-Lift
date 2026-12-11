import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:metalift_mobile/core/constants/api_constants.dart';
import 'package:metalift_mobile/core/network/api_client.dart';

/// Result returned by backend operational health endpoints.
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

/// Repository calling `/health/live` and `/health/ready` via [ApiClient].
class HealthRepository {
  const HealthRepository(this._apiClient);

  final ApiClient _apiClient;

  Future<HealthCheckResult> checkLiveness() {
    return _check(ApiConstants.healthLivePath);
  }

  Future<HealthCheckResult> checkReadiness() {
    return _check(ApiConstants.healthReadyPath);
  }

  Future<HealthCheckResult> _check(String path) async {
    final envelope = await _apiClient.get<Map<String, dynamic>>(
      path,
      dataParser: (Object? raw) {
        if (raw is Map<String, dynamic>) {
          return raw;
        }
        return const <String, dynamic>{};
      },
    );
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

final healthRepositoryProvider = Provider<HealthRepository>((ref) {
  return HealthRepository(ref.watch(apiClientProvider));
});
