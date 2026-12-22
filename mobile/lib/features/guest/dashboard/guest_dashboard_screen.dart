import 'package:material_ui/material_ui.dart';
import 'package:metalift_mobile/core/constants/app_colors.dart';
import 'package:metalift_mobile/features/guest/dashboard/guest_dashboard_components.dart';
import 'package:metalift_mobile/features/guest/dashboard/guest_dashboard_controller.dart';

/// Màn Dự án của tôi dành cho khách hàng Guest.
class GuestDashboardScreen extends StatefulWidget {
  const GuestDashboardScreen({super.key});

  @override
  State<GuestDashboardScreen> createState() => _GuestDashboardScreenState();
}

class _GuestDashboardScreenState extends State<GuestDashboardScreen> {
  final GuestDashboardController controller = GuestDashboardController();

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  /// Báo trạng thái khi người dùng bấm tính năng chưa kết nối backend.
  void showPending(String feature) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text('$feature chưa được tích hợp.')));
  }

  /// Mở thông tin cập nhật dự án từ dữ liệu xem trước.
  void showUpdate() {
    controller.markUpdateViewed();
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Lịch hẹn tiếp theo'),
        content: Text(
          '${controller.data.nextAppointment}\n${controller.data.appointmentDescription}',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Đóng'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: DashboardColors.background,
      bottomNavigationBar: Center(
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 390),
          child: GuestDashboardTabBar(
            onSelect: (index) {
              if (index == 0) return;
              showPending(['Dự án', 'Tiến độ', 'Kỹ thuật', 'Bảo trì'][index]);
            },
          ),
        ),
      ),
      body: SafeArea(
        bottom: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 390),
            child: ListenableBuilder(
              listenable: controller,
              builder: (context, child) {
                final data = controller.data;
                return ListView(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
                  children: [
                    // Header gồm tên chủ nhà, trạng thái thông báo và tiêu đề.
                    Row(
                      children: [
                        Container(
                          width: 32,
                          height: 32,
                          alignment: Alignment.center,
                          decoration: const BoxDecoration(
                            color: DashboardColors.text,
                            shape: BoxShape.circle,
                          ),
                          child: Text(
                            data.customerInitials,
                            style: const TextStyle(
                              color: DashboardColors.gold,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            data.customerName,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: DashboardColors.secondaryText,
                            ),
                          ),
                        ),
                        Stack(
                          children: [
                            Material(
                              color: DashboardColors.surface,
                              shape: const CircleBorder(
                                side: BorderSide(color: DashboardColors.border),
                              ),
                              child: InkWell(
                                customBorder: const CircleBorder(),
                                onTap: showUpdate,
                                child: const SizedBox(
                                  width: 36,
                                  height: 36,
                                  child: Icon(
                                    Icons.notifications_outlined,
                                    size: 19,
                                    color: DashboardColors.text,
                                  ),
                                ),
                              ),
                            ),
                            if (controller.hasUnreadUpdate)
                              const Positioned(
                                top: 2,
                                right: 2,
                                child: IgnorePointer(
                                  child: DecoratedBox(
                                    decoration: BoxDecoration(
                                      color: DashboardColors.danger,
                                      shape: BoxShape.circle,
                                    ),
                                    child: SizedBox(width: 10, height: 10),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Dự án của tôi',
                      style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.5,
                        color: DashboardColors.text,
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Tiến độ và lịch hẹn của dự án đang theo dõi.
                    GuestProjectCard(data: data),
                    const SizedBox(height: 24),

                    // Thông tin kỹ thuật viên cùng thao tác liên hệ.
                    const Text(
                      'Kỹ thuật viên phụ trách',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.2,
                        color: DashboardColors.text,
                      ),
                    ),
                    const SizedBox(height: 8),
                    GuestTechnicianCard(
                      data: data,
                      onCallTechnician: () => showPending('Gọi kỹ thuật'),
                      onCallSale: () => showPending('Gọi Sale'),
                    ),
                    const SizedBox(height: 24),

                    // Lời nhắc đánh giá buổi khảo sát gần nhất.
                    const Text(
                      'Đánh giá buổi khảo sát',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.2,
                        color: DashboardColors.text,
                      ),
                    ),
                    const SizedBox(height: 8),
                    GuestRatingCard(
                      surveyDate: data.surveyDate,
                      onTap: () => showPending('Đánh giá kỹ thuật'),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
