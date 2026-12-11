/// Field-level validation or domain error item inside `errors[]`.
class ApiErrorDetail {
  const ApiErrorDetail({
    required this.code,
    required this.message,
    this.field,
    this.rejectedValue,
  });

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

/// Standard list pagination metadata inside `meta.pagination`.
class PaginationMeta {
  const PaginationMeta({
    required this.page,
    required this.pageSize,
    required this.total,
    required this.totalPages,
  });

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

/// Standard JSON envelope shared across all Meta Lift REST endpoints.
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

  factory ApiEnvelope.fromJson(
    Map<String, dynamic> json,
    T Function(Object? rawData)? dataParser,
  ) {
    final rawMeta = json['meta'];
    final parsedMeta = rawMeta is Map<String, dynamic>
        ? Map<String, Object?>.unmodifiable(rawMeta)
        : const <String, Object?>{};

    final rawErrors = json['errors'];
    final parsedErrors = rawErrors is List
        ? rawErrors
              .whereType<Map<String, dynamic>>()
              .map(ApiErrorDetail.fromJson)
              .toList(growable: false)
        : const <ApiErrorDetail>[];

    final rawData = json['data'];
    final parsedData = rawData == null
        ? null
        : (dataParser != null ? dataParser(rawData) : rawData as T);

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

  PaginationMeta? get pagination {
    final rawPagination = meta['pagination'];
    if (rawPagination is Map<String, dynamic>) {
      return PaginationMeta.fromJson(rawPagination);
    }
    return null;
  }
}
