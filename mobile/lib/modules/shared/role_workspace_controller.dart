import 'package:dio/dio.dart';
import 'package:metalift_mobile/services/metalift_backend/role_workflow_api.dart';
import 'package:uuid/uuid.dart';

/// Lỗi API nghiệp vụ đã chuẩn hóa cho các màn Sale, Kỹ thuật và Khách hàng.
class WorkspaceApiException implements Exception {
  const WorkspaceApiException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  @override
  String toString() => message;
}

/// Phiên role đã được endpoint riêng xác thực với token hiện hành.
class WorkspaceSession {
  const WorkspaceSession({
    required this.role,
    required this.displayName,
    required this.userId,
    required this.endpointKey,
  });

  final String role;
  final String displayName;
  final String userId;
  final String endpointKey;

  String get homePath => switch (role) {
    'SALE' => '/sale',
    'TECHNICIAN' || 'ENGINEER' => '/engineer',
    'CUSTOMER' => '/customer',
    _ => '/login',
  };
}

/// Điều phối API, chuẩn hóa envelope và tạo idempotency key cho lệnh ghi.
class RoleWorkspaceController {
  RoleWorkspaceController({required this._api});

  final RoleWorkflowApi _api;
  final Uuid _uuid = const Uuid();

  /// Tải và xác nhận phiên Sale, Kỹ thuật hoặc Khách hàng.
  Future<WorkspaceSession> loadSession(String role) async {
    final normalizedRole = role.toUpperCase();
    final endpointKey = switch (normalizedRole) {
      'SALE' => 'sale.session',
      'TECHNICIAN' || 'ENGINEER' => 'engineer.session',
      'CUSTOMER' => 'guest.session',
      _ => throw WorkspaceApiException('Vai trò $role chưa được hỗ trợ.'),
    };
    final data = _asMap(await read(endpointKey));
    final sessionRole = _string(data['role']).toUpperCase();
    final accepted = switch (normalizedRole) {
      'SALE' => sessionRole == 'SALE',
      'TECHNICIAN' ||
      'ENGINEER' => sessionRole == 'TECHNICIAN' || sessionRole == 'ENGINEER',
      'CUSTOMER' => sessionRole == 'CUSTOMER',
      _ => false,
    };
    if (!accepted) {
      throw const WorkspaceApiException(
        'Máy chủ trả về phiên không khớp với vai trò tài khoản.',
        statusCode: 403,
      );
    }
    return WorkspaceSession(
      role: sessionRole,
      displayName: _string(data['displayName'], fallback: 'Meta Lift'),
      userId: _string(data['userId']),
      endpointKey: endpointKey,
    );
  }

  /// Gọi endpoint đã đăng ký và trả phần data đã kiểm tra envelope.
  Future<Object?> read(
    String endpointKey, {
    Map<String, String> pathParameters = const {},
    Map<String, Object?>? queryParameters,
  }) async {
    try {
      final raw = await _api.call(
        endpointKey,
        pathParameters: pathParameters,
        queryParameters: queryParameters,
      );
      return _unwrap(raw);
    } on DioException catch (error) {
      throw _fromDio(error);
    }
  }

  /// Gửi lệnh ghi với idempotency key mới cho lần thao tác này.
  Future<Object?> submit(
    String endpointKey, {
    Map<String, String> pathParameters = const {},
    Map<String, Object?>? queryParameters,
    Object? data,
    bool idempotent = true,
  }) async {
    try {
      final raw = await _api.call(
        endpointKey,
        pathParameters: pathParameters,
        queryParameters: queryParameters,
        data: data,
        headers: idempotent ? {'Idempotency-Key': _uuid.v4()} : const {},
      );
      return _unwrap(raw);
    } on DioException catch (error) {
      throw _fromDio(error);
    }
  }

  /// Chuyển danh sách response thành map để screen render an toàn.
  List<Map<String, Object?>> rows(Object? data) {
    if (data is List) {
      return data.map(_asMap).toList(growable: false);
    }
    final map = _asMap(data);
    for (final key in const [
      'items',
      'records',
      'projects',
      'leads',
      'employees',
      'notifications',
      'schedules',
      'visitSchedules',
      'upcomingVisits',
      'siteVisits',
      'milestones',
      'requests',
      'signingRecords',
    ]) {
      final value = map[key];
      if (value is List) {
        return value.map(_asMap).toList(growable: false);
      }
    }
    return const [];
  }

  /// Đọc thông điệp lỗi backend mà không rò dữ liệu nhạy cảm.
  WorkspaceApiException _fromDio(DioException error) {
    final statusCode = error.response?.statusCode;
    final body = error.response?.data;
    if (body is Map) {
      final message = body['message'];
      if (message is String && message.trim().isNotEmpty) {
        return WorkspaceApiException(message, statusCode: statusCode);
      }
      final errors = body['errors'];
      if (errors is List && errors.isNotEmpty && errors.first is Map) {
        final detail = errors.first as Map;
        final fieldMessage = detail['message'] ?? detail['detail'];
        if (fieldMessage is String && fieldMessage.trim().isNotEmpty) {
          return WorkspaceApiException(fieldMessage, statusCode: statusCode);
        }
      }
    }
    return WorkspaceApiException(
      statusCode == null
          ? 'Không thể kết nối máy chủ. Hãy kiểm tra mạng và thử lại.'
          : 'Yêu cầu chưa hoàn tất (HTTP $statusCode).',
      statusCode: statusCode,
    );
  }

  /// Kiểm tra response envelope và trả data RAW cho lớp controller.
  Object? _unwrap(Object? raw) {
    final envelope = _asMap(raw);
    if (envelope['success'] != true) {
      final message = _string(
        envelope['message'],
        fallback: 'Máy chủ từ chối thao tác.',
      );
      throw WorkspaceApiException(message);
    }
    return envelope['data'];
  }

  /// Chuẩn hóa map JSON động từ Dio thành map có khóa String.
  Map<String, Object?> _asMap(Object? value) {
    if (value is Map) {
      return {
        for (final entry in value.entries) entry.key.toString(): entry.value,
      };
    }
    throw const WorkspaceApiException(
      'Phản hồi từ máy chủ không đúng định dạng.',
    );
  }

  /// Lấy chuỗi có fallback từ dữ liệu JSON động.
  String _string(Object? value, {String fallback = ''}) =>
      value is String && value.trim().isNotEmpty ? value.trim() : fallback;
}
