import 'package:intl/intl.dart';

/// Chuẩn hóa payload role workflow thành giá trị an toàn cho UI.
///
/// Các bảng nhãn chỉ phục vụ trình bày; chúng không thay đổi giá trị gửi lên API.
abstract final class WorkspaceData {
  /// Nhãn tiếng Việt cho field thường xuất hiện trong màn dùng chung.
  static const Map<String, String> _labels = {
    'displayName': 'Họ tên',
    'fullName': 'Họ tên',
    'age': 'Tuổi',
    'pendingContractRequests': 'Hợp đồng chờ duyệt',
    'needsInfoContractRequests': 'Hợp đồng cần bổ sung',
    'upcomingSigningRecords': 'Lịch ký sắp tới',
    'openHandoverSupports': 'Bàn giao cần xử lý',
    'unreadNotifications': 'Thông báo chưa đọc',
    'leadCounts': 'Lead theo tiềm năng',
    'total': 'Tổng số',
    'name': 'Tên',
    'title': 'Tiêu đề',
    'customerName': 'Khách hàng',
    'leadName': 'Khách hàng',
    'ownerName': 'Chủ nhà',
    'projectName': 'Công trình',
    'siteName': 'Khu vực công trình',
    'code': 'Mã',
    'projectId': 'Mã công trình',
    'leadId': 'Mã khách hàng',
    'siteId': 'Mã khu vực',
    'saleId': 'Mã Sale',
    'status': 'Trạng thái',
    'stage': 'Giai đoạn',
    'potential': 'Tiềm năng',
    'latestPotential': 'Tiềm năng gần nhất',
    'initialPotential': 'Tiềm năng ban đầu',
    'sentiment': 'Cảm nhận',
    'potentialScore': 'Điểm tiềm năng',
    'latestCareScore': 'Điểm chăm sóc gần nhất',
    'score': 'Điểm',
    'address': 'Địa chỉ',
    'phone': 'Số điện thoại',
    'phoneMasked': 'Số điện thoại',
    'email': 'Email',
    'role': 'Vai trò',
    'roleName': 'Vai trò',
    'objective': 'Nhu cầu',
    'serviceName': 'Hạng mục',
    'scheduledAt': 'Lịch hẹn',
    'nextVisitAt': 'Lịch tiếp theo',
    'nextFollowUpAt': 'Lịch chăm sóc tiếp',
    'lastContactAt': 'Liên hệ gần nhất',
    'createdAt': 'Ngày tạo',
    'updatedAt': 'Cập nhật lúc',
    'asOf': 'Dữ liệu lúc',
    'contractValue': 'Giá trị hợp đồng',
    'amount': 'Giá trị',
    'progress': 'Tiến độ',
    'progressPercent': 'Tiến độ',
    'completionRate': 'Hoàn thành',
    'priority': 'Mức ưu tiên',
    'description': 'Mô tả',
    'notes': 'Ghi chú',
    'message': 'Nội dung',
    'durationMinutes': 'Thời lượng',
    'durationSeconds': 'Thời lượng',
    'technicianName': 'Kỹ thuật viên',
    'saleDisplayName': 'Nhân viên Sale',
    'customerDisplayName': 'Khách hàng',
    'siteCount': 'Số khu vực công trình',
    'accountStatus': 'Trạng thái tài khoản',
    'source': 'Nguồn khách hàng',
    'sourceName': 'Nguồn khách hàng',
    'followUpState': 'Lịch chăm sóc',
    'kind': 'Loại hoạt động',
    'channel': 'Kênh liên hệ',
    'direction': 'Chiều liên hệ',
    'rating': 'Mức hài lòng',
    'comment': 'Nhận xét',
    'purpose': 'Mục đích',
    'occurredAt': 'Thời điểm',
    'visitedAt': 'Thời điểm khảo sát',
    'reviewStatus': 'Trạng thái xác minh',
    'visitDate': 'Ngày khảo sát',
    'dueAt': 'Hạn xử lý',
  };

  /// Nhãn hiển thị cho enum/status phổ biến do backend trả về.
  static const Map<String, String> _values = {
    'ACTIVE': 'Đang hoạt động',
    'INACTIVE': 'Ngừng hoạt động',
    'PENDING': 'Chờ xử lý',
    'IN_PROGRESS': 'Đang thực hiện',
    'COMPLETED': 'Hoàn thành',
    'APPROVED': 'Đã duyệt',
    'REJECTED': 'Từ chối',
    'OVERDUE': 'Quá hạn',
    'UPCOMING': 'Sắp đến hạn',
    'SCHEDULED': 'Đã lên lịch',
    'SIGNED': 'Đã ký',
    'DRAFT': 'Bản nháp',
    'HIGH': 'Tiềm năng cao',
    'MEDIUM': 'Tiềm năng vừa',
    'LOW': 'Tiềm năng thấp',
    'HOT': 'Rất tiềm năng',
    'WARM': 'Tiềm năng cao',
    'COOL': 'Đang cân nhắc',
    'COLD': 'Tiềm năng thấp',
    'NOT_INTERESTED': 'Chưa quan tâm',
    'UNKNOWN': 'Chưa đánh giá',
    'NEW': 'Mới tiếp nhận',
    'SUBMITTED': 'Đã gửi',
    'ASSIGNED': 'Đã phân công',
    'CONSTRUCTION_TO_OH': 'Hố PIT & OH',
    'INSTALLATION': 'Lắp đặt',
    'MESSAGE': 'Tin nhắn',
    'CALL': 'Cuộc gọi',
    'IN_APP': 'Nội bộ ứng dụng',
    'TECHNICIAN': 'Kỹ thuật',
    'ENGINEER': 'Kỹ thuật',
    'CUSTOMER': 'Khách hàng',
    'SALE': 'Sale',
    'ADMIN': 'Admin',
  };

  /// Chuyển map JSON động sang map có khóa chuỗi; input khác trả map rỗng.
  static Map<String, Object?> asMap(Object? value) {
    if (value is Map) {
      return {
        for (final entry in value.entries) entry.key.toString(): entry.value,
      };
    }
    return const {};
  }

  /// Lấy ID theo key ưu tiên rồi mới dùng key chung `id`.
  static String idFrom(Map<String, Object?> value, String preferred) =>
      firstValue(value, [preferred, 'id']);

  /// Trả giá trị đầu tiên khác null/rỗng theo đúng thứ tự key được truyền vào.
  static String firstValue(Map<String, Object?> value, List<String> keys) {
    for (final key in keys) {
      final candidate = value[key];
      if (candidate != null && candidate.toString().trim().isNotEmpty) {
        return candidate.toString().trim();
      }
    }
    return '';
  }

  /// Chuyển scalar, list, map, enum và ngày giờ thành text dùng trong UI.
  ///
  /// Enum được tra theo bảng đã biết trước; giá trị chưa biết chỉ thay `_`
  /// bằng khoảng trắng để không làm mất nội dung backend trả về.
  static String humanizeValue(Object? value) {
    if (value == null) return '—';
    if (value is bool) return value ? 'Có' : 'Không';
    if (value is Map) return value.values.map(humanizeValue).join(' • ');
    if (value is List) return value.map(humanizeValue).join(', ');
    if (value is DateTime) return DateFormat('dd/MM/yyyy').format(value);
    final raw = value.toString();
    final enumLabel = _values[raw.toUpperCase()];
    if (enumLabel != null) return enumLabel;
    final parsedDate = DateTime.tryParse(raw);
    if (parsedDate != null && raw.length >= 10) {
      final hasTime = raw.contains('T') || raw.contains(':');
      return hasTime
          ? DateFormat('dd/MM/yyyy • HH:mm').format(parsedDate.toLocal())
          : DateFormat('dd/MM/yyyy').format(parsedDate.toLocal());
    }
    return raw.replaceAll('_', ' ');
  }

  /// Ưu tiên nhãn tiếng Việt đã khai báo, fallback tách camelCase/snake_case.
  static String labelFor(String key) {
    final known = _labels[key];
    if (known != null) return known;
    final separated = key.replaceAllMapped(
      RegExp(r'([a-z0-9])([A-Z])'),
      (match) => '${match[1]} ${match[2]}',
    );
    return separated.replaceAll('_', ' ').trim();
  }

  /// Lọc field scalar để summary card không lộ ID kỹ thuật hoặc object lồng.
  static Map<String, Object?> visibleScalarFields(Object? value) {
    final map = asMap(value);
    const hidden = {
      'id',
      'userId',
      'projectId',
      'leadId',
      'siteId',
      'requestId',
      'recordId',
      'communicationId',
      'conversationId',
      'evaluationId',
      'findingId',
      'insightId',
      'scheduleId',
      'installationPlanId',
      'milestoneId',
      'itemId',
      'createdAt',
      'updatedAt',
      'asOf',
    };
    return {
      for (final entry in map.entries)
        if (!hidden.contains(entry.key) &&
            entry.value != null &&
            entry.value is! Map &&
            entry.value is! List)
          entry.key: entry.value,
    };
  }
}
