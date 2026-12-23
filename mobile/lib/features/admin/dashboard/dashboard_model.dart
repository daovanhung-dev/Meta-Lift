/// Các nhóm chỉ số được hiển thị trên dashboard.
enum DashboardMetricType { projects, handover, sale, maintenance }

/// Dữ liệu của một ô chỉ số vận hành.
class DashboardMetric {
  const DashboardMetric(this.type, this.title, this.value, this.description);

  final DashboardMetricType type;
  final String title;
  final String value;
  final String description;
}

/// Dữ liệu của một yêu cầu bàn giao cần phân công kỹ thuật.
class DashboardHandover {
  const DashboardHandover({required this.title, required this.description});

  final String title;
  final String description;
}

/// Model chứa dữ liệu cần thiết để dựng màn Tổng quan Admin.
class DashboardModel {
  const DashboardModel({
    required this.adminName,
    required this.notificationCount,
    required this.aiSummary,
    required this.aiMessage,
    required this.metrics,
    required this.handovers,
  });

  final String adminName;
  final int notificationCount;
  final String aiSummary;
  final String aiMessage;
  final List<DashboardMetric> metrics;
  final List<DashboardHandover> handovers;

  /// Dữ liệu mẫu lấy từ HTML thiết kế, phục vụ xem trước giao diện.
  static const preview = DashboardModel(
    adminName: 'Trần Quốc Việt • Admin',
    notificationCount: 3,
    aiSummary: 'Rà soát 18 dự án • 08:45',
    aiMessage:
        'Công trình ML-204 (Thảo Điền) đã qua hẹn hoàn thiện hố pit '
        'nhưng chưa có báo cáo đo đạc. Gửi nhắc nhở cho kỹ thuật Hoàng Nam?',
    metrics: [
      DashboardMetric(
        DashboardMetricType.projects,
        'Dự án chạy',
        '18',
        '4 hố pit • 6 lắp đặt',
      ),
      DashboardMetric(
        DashboardMetricType.handover,
        'Chờ giao thợ',
        '3',
        'Hợp đồng mới ký',
      ),
      DashboardMetric(
        DashboardMetricType.sale,
        'Sale đạt chuẩn',
        '92%',
        'Điểm AI chăm sóc',
      ),
      DashboardMetric(
        DashboardMetricType.maintenance,
        'Nhắc bảo trì',
        '4',
        'Hạn trong 3 ngày',
      ),
    ],
    handovers: [
      DashboardHandover(
        title: 'Phú Mỹ Hưng — ML-209',
        description: 'Anh Đức • Sale Minh Tuấn • Kính 450kg',
      ),
      DashboardHandover(
        title: 'Bình Thạnh — ML-210',
        description: 'Chị Hạnh • Sale Lan Anh • 350kg',
      ),
    ],
  );
}
