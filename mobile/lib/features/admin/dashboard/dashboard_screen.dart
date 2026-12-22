import 'package:material_ui/material_ui.dart';
import 'package:metalift_mobile/core/constants/app_colors.dart';
import 'package:metalift_mobile/features/admin/dashboard/dashboard_components.dart';
import 'package:metalift_mobile/features/admin/dashboard/dashboard_controller.dart';
import 'package:metalift_mobile/features/admin/dashboard/dashboard_model.dart';

/// Màn hình Tổng quan Admin, dựng giao diện từ DashboardModel.
class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final DashboardController controller = DashboardController();

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  /// Thông báo các chức năng còn chờ API hoặc màn hình đích.
  void showPending(String feature) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text('$feature chưa được tích hợp.')));
  }

  /// Hiển thị thêm thông tin của yêu cầu phân công trong bản xem trước.
  void showHandover(DashboardHandover handover) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(handover.title),
        content: Text(handover.description),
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
      // Thanh điều hướng luôn ở cuối màn hình, nội dung phía trên cuộn được.
      bottomNavigationBar: Center(
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 390),
          child: DashboardTabBar(
            onSelect: (index) {
              if (index == 0) return;
              showPending(
                ['Tổng quan', 'Dự án', 'Nhân sự', 'Trợ lý AI'][index],
              );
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
                    // Header: avatar, tên quản trị viên, thông báo và tiêu đề.
                    Row(
                      children: [
                        Container(
                          width: 32,
                          height: 32,
                          decoration: const BoxDecoration(
                            color: DashboardColors.text,
                            shape: BoxShape.circle,
                          ),
                          alignment: Alignment.center,
                          child: const Text(
                            'ML',
                            style: TextStyle(
                              color: DashboardColors.gold,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            data.adminName,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: DashboardColors.secondaryText,
                            ),
                          ),
                        ),
                        Stack(
                          clipBehavior: Clip.none,
                          children: [
                            Material(
                              color: DashboardColors.surface,
                              shape: const CircleBorder(
                                side: BorderSide(color: DashboardColors.border),
                              ),
                              child: InkWell(
                                customBorder: const CircleBorder(),
                                onTap: () => showPending('Thông báo'),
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
                            Positioned(
                              top: -4,
                              right: -4,
                              child: Container(
                                constraints: const BoxConstraints(
                                  minWidth: 16,
                                  minHeight: 16,
                                ),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 3,
                                ),
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: DashboardColors.danger,
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Text(
                                  '${data.notificationCount}',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 11,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Tổng quan',
                      style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.5,
                        color: DashboardColors.text,
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Đề xuất AI có thể ẩn trong bản xem trước.
                    if (controller.showAiSuggestion) ...[
                      DashboardAiCard(
                        data: data,
                        onSend: () => showPending('Gửi chỉ thị AI'),
                        onDismiss: () {
                          controller.dismissAiSuggestion();
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: const Text(
                                'Đã ẩn đề xuất trong bản xem trước.',
                              ),
                              action: SnackBarAction(
                                label: 'Hoàn tác',
                                onPressed: controller.restoreAiSuggestion,
                              ),
                            ),
                          );
                        },
                      ),
                      const SizedBox(height: 24),
                    ],

                    // Lưới hai cột có kích thước tự thích nghi theo chiều ngang.
                    const DashboardSectionTitle(title: 'Chỉ số vận hành'),
                    const SizedBox(height: 8),
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final cardWidth = (constraints.maxWidth - 12) / 2;
                        return Wrap(
                          spacing: 12,
                          runSpacing: 12,
                          children: data.metrics
                              .map(
                                (metric) => SizedBox(
                                  width: cardWidth,
                                  child: DashboardMetricCard(metric: metric),
                                ),
                              )
                              .toList(),
                        );
                      },
                    ),
                    const SizedBox(height: 24),

                    // Yêu cầu phân công: các hàng dùng chung một khung trắng.
                    DashboardSectionTitle(
                      title: 'Yêu cầu phân công',
                      onViewAll: () =>
                          showPending('Danh sách yêu cầu phân công'),
                    ),
                    const SizedBox(height: 8),
                    Material(
                      color: DashboardColors.surface,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                        side: const BorderSide(color: DashboardColors.border),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: Column(
                        children: List<Widget>.generate(data.handovers.length, (
                          index,
                        ) {
                          final handover = data.handovers[index];
                          return Column(
                            children: [
                              if (index > 0)
                                const Divider(
                                  height: 1,
                                  color: DashboardColors.border,
                                ),
                              DashboardHandoverRow(
                                handover: handover,
                                onTap: () => showHandover(handover),
                              ),
                            ],
                          );
                        }),
                      ),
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
