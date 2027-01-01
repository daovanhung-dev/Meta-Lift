import 'package:intl/intl.dart';

/// Chuẩn hóa payload role workflow thành giá trị an toàn cho UI.
///
/// Các bảng nhãn chỉ phục vụ trình bày; chúng không thay đổi giá trị gửi lên API.
abstract final class WorkspaceData {
  /// Các khóa có thể mang danh sách bản ghi ở response của workflow.
  static const Set<String> recordListKeys = {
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
    'siteWorkflows',
    'milestones',
    'requests',
    'signingRecords',
  };

  /// Nhãn tiếng Việt cho field thường xuất hiện trong màn dùng chung.
  static const Map<String, String> _labels = {
    'displayName': 'Họ tên',
    'fullName': 'Họ tên',
    'age': 'Tuổi',
    'pendingContractRequests': 'Hợp đồng chờ duyệt',
    'lineItems': 'Hạng mục báo giá',
    'discountAmount': 'Chiết khấu',
    'vatAmount': 'Thuế VAT',
    'totalAmount': 'Tổng thanh toán',
    'validUntil': 'Hiệu lực đến',
    'paymentReference': 'Mã giao dịch',
    'targetPercent': 'Ngưỡng lũy kế (%)',
    'cumulativeDue': 'Ngưỡng thanh toán lũy kế',
    'sequenceNumber': 'Lần đề nghị',
    'needsInfoContractRequests': 'Hợp đồng cần bổ sung',
    'upcomingSigningRecords': 'Lịch ký sắp tới',
    'openHandoverSupports': 'Bàn giao cần xử lý',
    'adminScope': 'Phạm vi quản trị',
    'unreadNotifications': 'Thông báo chưa đọc',
    'activeAssignmentCount': 'Công trình đang phụ trách',
    'constructionReportsRequired': 'Báo cáo OH cần thực hiện',
    'incompleteMilestones': 'Mốc chưa hoàn tất',
    'leadCounts': 'Lead theo tiềm năng',
    'HOT': 'Rất tiềm năng',
    'WARM': 'Tiềm năng cao',
    'COOL': 'Đang cân nhắc',
    'COLD': 'Tiềm năng thấp',
    'NOT_INTERESTED': 'Chưa quan tâm',
    'UNKNOWN': 'Chưa đánh giá',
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
    'recordId': 'Mã lịch ký',
    'requestId': 'Mã yêu cầu',
    'siteId': 'Mã khu vực',
    'saleId': 'Mã Sale',
    'status': 'Trạng thái',
    'stage': 'Giai đoạn',
    'potential': 'Tiềm năng',
    'latestPotential': 'Tiềm năng gần nhất',
    'initialPotential': 'Tiềm năng ban đầu',
    'lastConversationAt': 'Liên hệ gần nhất',
    'lastActivityAt': 'Hoạt động gần nhất',
    'sentiment': 'Cảm nhận',
    'potentialScore': 'Điểm tiềm năng',
    'latestCareScore': 'Điểm chăm sóc gần nhất',
    'approachAdvice': 'Gợi ý tiếp cận',
    'analyzedAt': 'Thời điểm phân tích',
    'score': 'Điểm',
    'address': 'Địa chỉ',
    'ownerAddress': 'Địa chỉ công trình',
    'customerAddress': 'Địa chỉ công trình',
    'phone': 'Số điện thoại',
    'phoneMasked': 'Số điện thoại',
    'ownerPhone': 'Số điện thoại chủ nhà',
    'nationalId': 'CCCD',
    'nationalIdMasked': 'CCCD',
    'ownerFullName': 'Chủ nhà',
    'floorCount': 'Số tầng',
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
    'submittedAt': 'Ngày gửi',
    'signedAt': 'Thời điểm ký',
    'confirmedAt': 'Thời điểm xác nhận',
    'plannedDate': 'Ngày dự kiến',
    'capturedAt': 'Thời điểm chụp',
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
    'PENDING_APPROVAL': 'Chờ Admin duyệt',
    'NEEDS_CHANGES': 'Cần chỉnh sửa',
    'READY': 'Đã tạo tệp',
    'QUEUED': 'Đang chờ tạo tệp',
    'PROCESSING': 'Đang tạo tệp',
    'FAILED': 'Tạo tệp lỗi',
    'ISSUED': 'Đã phát hành',
    'SATISFIED': 'Đã đối soát đủ',
    'CANCELLED': 'Đã hủy',
    'DEPOSIT': 'Đặt cọc',
    'PRODUCTION': 'Trước sản xuất',
    'DELIVERY': 'Trước giao hàng',
    'HANDOVER': 'Bàn giao',
    'GLASS': 'Thang kính',
    'MASONRY': 'Thang hố gạch',
    'REJECTED': 'Từ chối',
    'OVERDUE': 'Quá hạn',
    'UPCOMING': 'Sắp đến hạn',
    'SCHEDULED': 'Đã lên lịch',
    'SIGNED': 'Đã ký',
    'CONFIRMED': 'Đã xác nhận',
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
    'POSITIVE': 'Tích cực',
    'NEUTRAL': 'Trung lập',
    'NEGATIVE': 'Tiêu cực',
    'NEW': 'Mới tiếp nhận',
    'SUBMITTED': 'Đã gửi',
    'ASSIGNED': 'Đã phân công',
    'CONSTRUCTION_TO_OH': 'Hố PIT & OH',
    'INITIAL_SURVEY': 'Khảo sát ban đầu',
    'PIT': 'Kiểm tra hố PIT',
    'CONSTRUCTION_CHECK': 'Kiểm tra công trình',
    'NOT_REQUIRED': 'Không yêu cầu',
    'VISIT_SCHEDULED': 'Lịch công trình mới',
    'PROJECT_ASSIGNED': 'Phân công công trình',
    'INITIAL_SURVEY_SCHEDULED': 'Lịch khảo sát ban đầu',
    'CARE_INSIGHT': 'Phân tích chăm sóc',
    'CONTRACT_REQUEST_DECISION': 'Cập nhật yêu cầu hợp đồng',
    'SERVICE_REMINDER': 'Nhắc lịch bảo trì',
    'SERVICE_OVERDUE': 'Bảo trì quá hạn',
    'INSTALLATION': 'Lắp đặt',
    'MESSAGE': 'Tin nhắn',
    'CALL': 'Cuộc gọi',
    'IN_APP': 'Ứng dụng',
    'TECHNICIAN': 'Kỹ thuật',
    'ENGINEER': 'Kỹ thuật',
    'GLOBAL': 'Toàn hệ thống',
    'SALES_MANAGER': 'Quản lý kinh doanh',
    'TECHNICAL_MANAGER': 'Trưởng phòng Kỹ thuật',
    'ACCOUNTING': 'Kế toán',
    'MATERIALS': 'Phụ trách vật tư',
    'MAINTENANCE': 'Bảo trì',
    'CUSTOMER': 'Khách hàng',
    'SALE': 'Sale',
    'ADMIN': 'Admin',
    'PROJECT': 'Dự án',
    'PROJECT_REQUEST': 'Yêu cầu bàn giao',
    'CONTRACT_REQUEST': 'Yêu cầu hợp đồng',
    'LEAD': 'Khách hàng tiềm năng',
    'CONVERSATION': 'Hội thoại chăm sóc',
    'SITE_VISIT': 'Lượt khảo sát',
    'LOCATION_REVIEW': 'Xác minh vị trí GPS',
    'SCHEDULE_CHANGE_REQUEST': 'Yêu cầu đổi lịch',
    'SERVICE_SCHEDULE': 'Lịch bảo trì',
    'CUSTOMER_REGISTRATION': 'Khách tự đăng ký',
    'AI_FINDING': 'Phát hiện vận hành',
    'AI_INSTRUCTION_REQUEST': 'Yêu cầu chỉ thị',
    'AI_CHAT_REPORT': 'Báo cáo từ Trợ lý AI',
    'AI_CHAT_SESSION': 'Phiên Trợ lý AI',
    'OUT_OF_RANGE': 'Lệch vị trí',
    'IN_RANGE': 'Đúng vị trí',
    'NO_GPS': 'Chưa có tín hiệu GPS',
    'MISSING_GPS': 'Thiếu vị trí GPS',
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

  /// Chỉ coi payload là danh sách nếu dùng đúng khóa collection của workflow.
  static bool hasRecordList(Object? value) {
    if (value is List) return true;
    if (value is! Map) return false;
    return recordListKeys.any((key) => value[key] is List);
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
    final cleaned = separated.replaceAll('_', ' ').trim();
    if (cleaned.isEmpty) return cleaned;
    return cleaned[0].toUpperCase() + cleaned.substring(1);
  }

  /// Chuyển lỗi kỹ thuật (mạng, thiết bị, định dạng) thành thông báo ngắn gọn cho người dùng cuối.
  static String userFriendlyError(
    Object error, {
    String fallback = 'Không thể hoàn tất thao tác. Vui lòng thử lại.',
  }) {
    final text = error.toString().trim();
    if (text.isEmpty ||
        text.contains('DioException') ||
        text.contains('SocketException') ||
        text.contains('TimeoutException') ||
        text.contains('FormatException') ||
        text.contains('PlatformException') ||
        text.contains('TypeError') ||
        text.contains("type '") ||
        text.contains('Exception:') ||
        text.contains('Instance of ') ||
        text.contains('HttpException')) {
      return fallback;
    }
    return text;
  }

  /// Lọc field scalar để summary card không lộ ID kỹ thuật hoặc object lồng.
  static Map<String, Object?> visibleScalarFields(Object? value) {
    final map = asMap(value);
    const hidden = {
      'id',
      'userId',
      'employeeId',
      'adminId',
      'technicianId',
      'saleId',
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
