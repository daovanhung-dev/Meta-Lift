/// JSON map chuẩn hóa sau khi controller đọc response RAW từ backend.
typedef AdminJson = Map<String, Object?>;

/// Lỗi dữ liệu API an toàn để controller hiển thị trong giao diện.
class AdminApiException implements Exception {
  /// Tạo lỗi với nội dung do backend trả hoặc thông báo dự phòng.
  const AdminApiException(this.message, {this.statusCode});

  /// Nội dung lỗi đã được lọc về chuỗi an toàn.
  final String message;

  /// Mã HTTP nếu có.
  final int? statusCode;

  @override
  String toString() => message;
}

/// Chuẩn hóa một giá trị JSON map với khóa String.
AdminJson adminJsonMap(Object? value) {
  if (value is Map) {
    return {
      for (final entry in value.entries) entry.key.toString(): entry.value,
    };
  }
  throw const AdminApiException('Phản hồi từ máy chủ không đúng định dạng.');
}

/// Đọc danh sách JSON map, bỏ qua phần tử có cấu trúc sai.
List<AdminJson> adminJsonList(Object? value) {
  if (value is! List) {
    throw const AdminApiException('Danh sách phản hồi không đúng định dạng.');
  }
  return [
    for (final item in value)
      if (item is Map)
        {for (final entry in item.entries) entry.key.toString(): entry.value},
  ];
}

/// Đọc data trong response envelope và giữ thông báo lỗi của backend.
AdminJson adminResponseData(Object? raw) {
  final envelope = adminJsonMap(raw);
  if (envelope['success'] != true) {
    final message = envelope['message'];
    throw AdminApiException(
      message is String && message.isNotEmpty
          ? message
          : 'Yêu cầu không được máy chủ chấp nhận.',
    );
  }
  return adminJsonMap(envelope['data']);
}

/// Đọc danh sách data từ response envelope có phân trang.
List<AdminJson> adminResponseList(Object? raw) {
  final envelope = adminJsonMap(raw);
  if (envelope['success'] != true) {
    final message = envelope['message'];
    throw AdminApiException(
      message is String && message.isNotEmpty
          ? message
          : 'Không thể tải dữ liệu từ máy chủ.',
    );
  }
  return adminJsonList(envelope['data']);
}

/// Trang dữ liệu và metadata phân trang từ response API.
class AdminPage<T> {
  /// Tạo trang đã parse.
  const AdminPage({
    required this.items,
    required this.page,
    required this.pageSize,
    required this.total,
    required this.totalPages,
  });

  /// Các hàng dữ liệu trên trang hiện tại.
  final List<T> items;

  /// Số trang hiện tại.
  final int page;

  /// Kích thước trang.
  final int pageSize;

  /// Tổng số hàng.
  final int total;

  /// Tổng số trang.
  final int totalPages;
}

/// Parse list và metadata pagination trong envelope API.
AdminPage<T> adminResponsePage<T>(
  Object? raw,
  T Function(AdminJson) parseItem,
) {
  final envelope = adminJsonMap(raw);
  if (envelope['success'] != true) {
    final message = envelope['message'];
    throw AdminApiException(
      message is String && message.isNotEmpty
          ? message
          : 'Không thể tải dữ liệu từ máy chủ.',
    );
  }
  final meta = envelope['meta'] is Map
      ? adminJsonMap(envelope['meta'])
      : const <String, Object?>{};
  final pagination = meta['pagination'] is Map
      ? adminJsonMap(meta['pagination'])
      : const <String, Object?>{};
  return AdminPage<T>(
    items: adminJsonList(envelope['data']).map(parseItem).toList(),
    page: adminInt(pagination['page'], 1),
    pageSize: adminInt(pagination['pageSize'], 20),
    total: adminInt(pagination['total']),
    totalPages: adminInt(pagination['totalPages'], 1),
  );
}

/// Đọc chuỗi nullable, giữ dữ liệu gốc để định dạng ngày ở lớp giao diện.
String? adminOptionalString(Object? value) => value is String ? value : null;

/// Đọc số nguyên từ các kiểu số JSON phổ biến.
int adminInt(Object? value, [int fallback = 0]) {
  if (value is int) {
    return value;
  }
  if (value is num) {
    return value.toInt();
  }
  return fallback;
}

/// Đọc số thập phân từ các kiểu số JSON phổ biến.
double? adminOptionalDouble(Object? value) =>
    value is num ? value.toDouble() : null;
