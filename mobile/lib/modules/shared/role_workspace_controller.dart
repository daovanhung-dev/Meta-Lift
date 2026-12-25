import 'package:dio/dio.dart';
import 'package:metalift_mobile/services/metalift_backend/role_workflow_api.dart';
import 'package:uuid/uuid.dart';

/// Lỗi API nghiệp vụ đã chuẩn hóa cho các màn Sale, Kỹ thuật và Khách hàng.
///
/// Giữ status HTTP để luồng session phân biệt unauthorized với role bị từ chối.
class WorkspaceApiException implements Exception {
  /// Tạo lỗi có thông điệp an toàn cho UI và status nếu Dio có trả về.
  const WorkspaceApiException(this.message, {this.statusCode});

  /// Nội dung đã rút gọn để có thể hiển thị cho người dùng.
  final String message;

  /// HTTP status nếu lỗi phát sinh từ response của server.
  final int? statusCode;

  /// Chỉ trả message nghiệp vụ, không in Dio request/body nhạy cảm.
  @override
  String toString() => message;
}

/// Phiên role đã được endpoint riêng xác thực với token hiện hành.
///
/// Chỉ lưu metadata cần cho app shell; token vẫn do auth controller quản lý.
class WorkspaceSession {
  /// Tạo snapshot phiên sau khi response role đã được kiểm tra.
  const WorkspaceSession({
    required this.role,
    required this.displayName,
    required this.userId,
    required this.endpointKey,
  });

  /// Role được endpoint session xác nhận.
  final String role;

  /// Tên hiển thị trả về từ session, có fallback nếu server bỏ trống.
  final String displayName;

  /// Định danh người dùng do server trả về.
  final String userId;

  /// Endpoint session đã xác minh role này.
  final String endpointKey;

  /// Chọn root route theo role đã chuẩn hóa từ endpoint session.
  String get homePath => switch (role) {
    'SALE' => '/sale',
    'TECHNICIAN' || 'ENGINEER' => '/engineer',
    'CUSTOMER' => '/customer',
    _ => '/login',
  };
}

/// Điều phối API, chuẩn hóa envelope và tạo idempotency key cho lệnh ghi.
///
/// Dùng chung transport cho role workflow; feature controller bổ sung allowlist.
class RoleWorkspaceController {
  /// Gắn một role workflow API đã được cấu hình bằng shared client.
  RoleWorkspaceController({required this._api});

  /// API transport/envelope dùng chung cho các feature role.
  final RoleWorkflowApi _api;

  /// Tạo Idempotency-Key riêng cho mỗi lần submit.
  final Uuid _uuid = const Uuid();

  /// Tải và xác nhận phiên Sale, Kỹ thuật hoặc Khách hàng.
  ///
  /// Mapping role sang endpoint diễn ra trước khi kiểm tra role API trả về.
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
  ///
  /// Dio error được đổi sang exception nghiệp vụ trước khi rời controller.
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
  ///
  /// Mỗi lần gọi tạo key mới; tắt idempotency sẽ gửi header rỗng.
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

  /// Tìm danh sách ở các envelope field đã biết và chuẩn hóa từng row thành map.
  ///
  /// Nếu payload không phải list hoặc không có list key phù hợp, trả list rỗng.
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

  /// Trích message backend hoặc trả thông điệp HTTP/network đã rút gọn.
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

  /// Yêu cầu envelope báo success rồi trả nguyên `data` cho feature controller.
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

  /// Chuẩn hóa khóa map động; ném lỗi nếu payload không phải object JSON.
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

  /// Chỉ nhận String không rỗng; các kiểu khác dùng fallback đã chỉ định.
  String _string(Object? value, {String fallback = ''}) =>
      value is String && value.trim().isNotEmpty ? value.trim() : fallback;
}
