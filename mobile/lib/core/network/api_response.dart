/// Chi tiết lỗi của một trường dữ liệu trong danh sách errors của response.
class ApiErrorDetail {
  const ApiErrorDetail({
    required this.code,
    required this.message,
    this.field,
    this.rejectedValue,
  });

  /// Chuyển JSON chi tiết lỗi từ server thành đối tượng Dart.
  factory ApiErrorDetail.fromJson(Map<String, dynamic> json) {
    return ApiErrorDetail(
      field: json['field'] as String?,
      code: (json['code'] as String?) ?? '',
      message: (json['message'] as String?) ?? '',
      rejectedValue: json['rejectedValue'],
    );
  }

  final String? field;
  final String code;
  final String message;
  final Object? rejectedValue;
}

/// Thông tin phân trang trong meta.pagination của API danh sách.
class PaginationMeta {
  const PaginationMeta({
    required this.page,
    required this.pageSize,
    required this.total,
    required this.totalPages,
  });

  /// Đọc số trang, kích thước trang, tổng bản ghi và tổng số trang từ JSON.
  factory PaginationMeta.fromJson(Map<String, dynamic> json) {
    return PaginationMeta(
      page: (json['page'] as num?)?.toInt() ?? 1,
      pageSize: (json['pageSize'] as num?)?.toInt() ?? 20,
      total: (json['total'] as num?)?.toInt() ?? 0,
      totalPages: (json['totalPages'] as num?)?.toInt() ?? 0,
    );
  }

  final int page;
  final int pageSize;
  final int total;
  final int totalPages;
}

/// Kiểu response chung của Meta Lift, với data có kiểu T do nơi gọi chọn.
class ApiEnvelope<T> {
  const ApiEnvelope({
    required this.success,
    required this.businessCode,
    required this.message,
    required this.data,
    required this.meta,
    required this.traceId,
    required this.errors,
  });

  /// Phân tích cấu trúc response chung và dùng dataParser để chuyển data nếu có.
  factory ApiEnvelope.fromJson(
    Map<String, dynamic> json,
    T Function(Object? rawData)? dataParser,
  ) {
<<<<<<< HEAD
    // Metadata chứa thông tin bổ sung như phân trang.
=======
>>>>>>> 44f67b6 (feat(mobile): build app codebase)
    final rawMeta = json['meta'];
    final parsedMeta = rawMeta is Map<String, dynamic>
        ? Map<String, Object?>.unmodifiable(rawMeta)
        : const <String, Object?>{};

<<<<<<< HEAD
    // Danh sách lỗi validation hoặc lỗi nghiệp vụ từ server.
=======
>>>>>>> 44f67b6 (feat(mobile): build app codebase)
    final rawErrors = json['errors'];
    final parsedErrors = rawErrors is List
        ? rawErrors
              .whereType<Map<String, dynamic>>()
              .map(ApiErrorDetail.fromJson)
              .toList(growable: false)
        : const <ApiErrorDetail>[];

<<<<<<< HEAD
    // Data có thể null; nếu có parser thì dùng parser của repository để tạo model.
    final rawData = json['data'];
    T? parsedData;
    if (rawData != null) {
      parsedData = dataParser != null ? dataParser(rawData) : rawData as T;
    }

    // Ghép lại các trường chuẩn để repository có cùng một kiểu response.
=======
    final rawData = json['data'];
    final parsedData = rawData == null
        ? null
        : (dataParser != null ? dataParser(rawData) : rawData as T);

>>>>>>> 44f67b6 (feat(mobile): build app codebase)
    return ApiEnvelope<T>(
      success: (json['success'] as bool?) ?? false,
      businessCode: (json['businessCode'] as String?) ?? '',
      message: (json['message'] as String?) ?? '',
      data: parsedData,
      meta: parsedMeta,
      traceId: (json['traceId'] as String?) ?? '',
      errors: parsedErrors,
    );
  }

  final bool success;
  final String businessCode;
  final String message;
  final T? data;
  final Map<String, Object?> meta;
  final String traceId;
  final List<ApiErrorDetail> errors;

  /// Trả thông tin phân trang nếu API có trả meta.pagination.
  PaginationMeta? get pagination {
    final rawPagination = meta['pagination'];
    if (rawPagination is Map<String, dynamic>) {
      return PaginationMeta.fromJson(rawPagination);
    }
    return null;
  }
}
