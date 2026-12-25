import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:metalift_mobile/modules/admin/shared/model.dart';
import 'package:uuid/uuid.dart';

/// Hỗ trợ parse envelope, chuẩn hóa lỗi và idempotency cho controller Admin.
abstract class AdminControllerSupport {
  /// Tạo helper dùng chung trong vòng đời controller feature.
  AdminControllerSupport();

  final Uuid _uuid = const Uuid();
  final Map<String, String> _pendingIdempotencyKeys = {};

  /// Đọc data object qua endpoint service và đổi lỗi transport thành lỗi UI.
  Future<AdminJson> readData(Future<Object?> request) async {
    try {
      return adminResponseData(await request);
    } catch (error) {
      throw toAdminException(error);
    }
  }

  /// Đọc data list qua endpoint service.
  Future<List<AdminJson>> readList(Future<Object?> request) async {
    try {
      return adminResponseList(await request);
    } catch (error) {
      throw toAdminException(error);
    }
  }

  /// Gửi một nhóm request song song và giữ thứ tự kết quả đầu vào.
  Future<List<Object?>> readTogether(
    List<Future<Object?> Function()> requests,
  ) async {
    try {
      return await Future.wait(requests.map((request) => request()));
    } catch (error) {
      throw toAdminException(error);
    }
  }

  /// Chuyển lỗi HTTP, envelope và transport thành thông báo ngắn cho UI.
  AdminApiException toAdminException(Object error) {
    if (error is AdminApiException) {
      return error;
    }
    if (error is DioException) {
      final response = error.response?.data;
      if (response is Map) {
        final message = response['message'];
        if (message is String && message.isNotEmpty) {
          return AdminApiException(
            message,
            statusCode: error.response?.statusCode,
          );
        }
      }
      return AdminApiException(
        'Không thể kết nối máy chủ. Hãy kiểm tra mạng và thử lại.',
        statusCode: error.response?.statusCode,
      );
    }
    return const AdminApiException('Không thể tải dữ liệu. Vui lòng thử lại.');
  }

  /// Tính trung bình có trọng số theo số mẫu backend trả về.
  double? weightedAverage(
    List<AdminJson> rows, {
    required String scoreField,
    required String countField,
  }) {
    var weightedScore = 0.0;
    var totalCount = 0;
    for (final row in rows) {
      final average = adminOptionalDouble(row[scoreField]);
      final count = adminInt(row[countField]);
      if (average != null && count > 0) {
        weightedScore += average * count;
        totalCount += count;
      }
    }
    return totalCount == 0 ? null : weightedScore / totalCount;
  }

  /// Trả cùng key khi cùng command được thử lại sau lỗi transport.
  String idempotencyKey(String operation, Map<String, Object?> payload) {
    final fingerprint = '$operation:${jsonEncode(payload)}';
    return _pendingIdempotencyKeys.putIfAbsent(fingerprint, _uuid.v4);
  }

  /// Xóa key sau khi backend xác nhận command thành công.
  void forgetIdempotencyKey(String operation, Map<String, Object?> payload) {
    _pendingIdempotencyKeys.remove('$operation:${jsonEncode(payload)}');
  }
}
