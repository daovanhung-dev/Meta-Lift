/// Trạng thái hiển thị của từng mốc tiến độ trong thiết kế.
enum GuestMilestoneStatus { completed, active, upcoming }

/// Dữ liệu của một mốc tiến độ dự án.
class GuestMilestone {
  const GuestMilestone(this.label, this.status);

  final String label;
  final GuestMilestoneStatus status;
}

/// Dữ liệu tổng quan dự án mà khách hàng nhìn thấy.
class GuestDashboardModel {
  const GuestDashboardModel({
    required this.customerName,
    required this.customerInitials,
    required this.projectCode,
    required this.projectName,
    required this.projectDescription,
    required this.projectStage,
    required this.milestones,
    required this.nextAppointment,
    required this.appointmentDescription,
    required this.technicianName,
    required this.technicianInitials,
    required this.technicianInfo,
    required this.contactDescription,
    required this.surveyDate,
  });

  final String customerName;
  final String customerInitials;
  final String projectCode;
  final String projectName;
  final String projectDescription;
  final String projectStage;
  final List<GuestMilestone> milestones;
  final String nextAppointment;
  final String appointmentDescription;
  final String technicianName;
  final String technicianInitials;
  final String technicianInfo;
  final String contactDescription;
  final String surveyDate;

  /// Dữ liệu mẫu được lấy từ HTML, dùng để xem trước giao diện Guest.
  static const preview = GuestDashboardModel(
    customerName: 'Anh Lê Quốc Bảo • Chủ nhà',
    customerInitials: 'QB',
    projectCode: 'ML-204',
    projectName: 'Biệt thự Thảo Điền',
    projectDescription: 'Thang máy gia đình 450kg • 4 tầng',
    projectStage: 'Hố pit & OH',
    milestones: [
      GuestMilestone('1. Ký HĐ', GuestMilestoneStatus.completed),
      GuestMilestone('2. Hố pit', GuestMilestoneStatus.active),
      GuestMilestone('3. Lắp đặt', GuestMilestoneStatus.upcoming),
      GuestMilestone('4. Bảo trì', GuestMilestoneStatus.upcoming),
    ],
    nextAppointment: '09:30 ngày 22/12/2026',
    appointmentDescription: 'Kỹ thuật đến đo đạc kiểm tra hố pit.',
    technicianName: 'Nguyễn Hoàng Nam',
    technicianInitials: 'HN',
    technicianInfo: 'Tổ trưởng Kỹ thuật • 4.9★ (42 công trình)',
    contactDescription: 'Gọi trực tiếp qua ứng dụng (có ghi âm đảm bảo chất lượng). Sale Minh Tuấn vẫn đồng hành hỗ trợ bạn.',
    surveyDate: '19/12/2026',
  );
}
