import 'package:material_ui/material_ui.dart';
import 'package:metalift_mobile/core/constants/app_colors.dart';
import 'package:metalift_mobile/features/admin/dashboard/dashboard_model.dart';

/// Tiêu đề của từng phần, có thể kèm liên kết thao tác.
class DashboardSectionTitle extends StatelessWidget {
  const DashboardSectionTitle({super.key, required this.title, this.onViewAll});

  final String title;
  final VoidCallback? onViewAll;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.2,
            color: DashboardColors.text,
          ),
        ),
        if (onViewAll != null)
          InkWell(
            onTap: onViewAll,
            child: const Padding(
              padding: EdgeInsets.symmetric(vertical: 4),
              child: Text(
                'Xem tất cả',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: DashboardColors.blue,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// Card trợ lý AI với thông tin đề xuất và hai thao tác.
class DashboardAiCard extends StatelessWidget {
  const DashboardAiCard({
    super.key,
    required this.data,
    required this.onSend,
    required this.onDismiss,
  });

  final DashboardModel data;
  final VoidCallback onSend;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: DashboardColors.text,
        borderRadius: BorderRadius.circular(28),
        boxShadow: const [
          BoxShadow(
            color: Color(0x1A000000),
            blurRadius: 8,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: const BoxDecoration(
                  color: DashboardColors.darkSurface,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.smart_toy_outlined,
                  size: 22,
                  color: DashboardColors.gold,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Trợ lý AI điều hành',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        height: 1.35,
                      ),
                    ),
                    Text(
                      data.aiSummary,
                      style: const TextStyle(
                        color: DashboardColors.darkSecondary,
                        fontSize: 12,
                        height: 1.3,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 4),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: DashboardColors.darkSurface,
                  borderRadius: BorderRadius.circular(30),
                ),
                child: const Text(
                  'Chờ chỉ thị',
                  style: TextStyle(
                    color: DashboardColors.gold,
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            data.aiMessage,
            style: const TextStyle(
              color: DashboardColors.background,
              fontSize: 14,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _AiButton(
                  label: 'Gửi chỉ thị',
                  onTap: onSend,
                  primary: true,
                ),
              ),
              const SizedBox(width: 8),
              _AiButton(label: 'Bỏ qua', onTap: onDismiss, primary: false),
            ],
          ),
        ],
      ),
    );
  }
}

/// Hai nút dạng pill trong card AI.
class _AiButton extends StatelessWidget {
  const _AiButton({
    required this.label,
    required this.onTap,
    required this.primary,
  });

  final String label;
  final VoidCallback onTap;
  final bool primary;

  @override
  Widget build(BuildContext context) => Material(
    color: primary ? DashboardColors.surface : DashboardColors.darkSurface,
    borderRadius: BorderRadius.circular(32),
    child: InkWell(
      borderRadius: BorderRadius.circular(32),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: primary ? DashboardColors.text : DashboardColors.background,
            fontWeight: FontWeight.w600,
            fontSize: 14,
          ),
        ),
      ),
    ),
  );
}

/// Card chỉ số vận hành dùng chung cho bốn loại chỉ số.
class DashboardMetricCard extends StatelessWidget {
  const DashboardMetricCard({super.key, required this.metric});

  final DashboardMetric metric;

  @override
  Widget build(BuildContext context) {
    // Mỗi loại chỉ số có một biểu tượng và màu nhấn riêng.
    final (icon, color) = switch (metric.type) {
      DashboardMetricType.projects => (
        Icons.elevator_outlined,
        DashboardColors.brown,
      ),
      DashboardMetricType.handover => (
        Icons.assignment_ind_outlined,
        DashboardColors.warning,
      ),
      DashboardMetricType.sale => (
        Icons.support_agent,
        DashboardColors.success,
      ),
      DashboardMetricType.maintenance => (
        Icons.build_circle_outlined,
        DashboardColors.blue,
      ),
    };
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: DashboardColors.surface,
        border: Border.all(color: DashboardColors.border),
        borderRadius: BorderRadius.circular(20),
        // Bóng mờ nhẹ tạo độ nổi cho card trắng trên nền màn hình.
        boxShadow: const [
          BoxShadow(
            color: Color(0x12000000),
            blurRadius: 8,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  metric.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: DashboardColors.secondaryText,
                  ),
                ),
              ),
              const SizedBox(width: 4),
              Icon(icon, color: color, size: 20),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            metric.value,
            style: const TextStyle(
              fontSize: 28,
              height: 1.2,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.5,
              color: DashboardColors.text,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            metric.description,
            style: const TextStyle(
              fontSize: 12,
              height: 1.25,
              color: DashboardColors.secondaryText,
            ),
          ),
        ],
      ),
    );
  }
}

/// Một hàng yêu cầu phân công trong danh sách.
class DashboardHandoverRow extends StatelessWidget {
  const DashboardHandoverRow({
    super.key,
    required this.handover,
    required this.onTap,
  });

  final DashboardHandover handover;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  handover.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: DashboardColors.text,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  handover.description,
                  style: const TextStyle(
                    fontSize: 12,
                    color: DashboardColors.secondaryText,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          const Text(
            'Giao thợ',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: DashboardColors.blue,
            ),
          ),
          const SizedBox(width: 4),
          const Icon(
            Icons.chevron_right,
            size: 18,
            color: DashboardColors.secondaryText,
          ),
        ],
      ),
    ),
  );
}

/// Thanh điều hướng dưới gồm bốn mục theo HTML thiết kế.
class DashboardTabBar extends StatelessWidget {
  const DashboardTabBar({super.key, required this.onSelect});

  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    const labels = ['Tổng quan', 'Dự án', 'Nhân sự', 'Trợ lý AI'];
    const icons = [
      Icons.dashboard,
      Icons.apartment_outlined,
      Icons.groups_outlined,
      Icons.smart_toy_outlined,
    ];
    return Container(
      decoration: const BoxDecoration(
        color: DashboardColors.surface,
        border: Border(top: BorderSide(color: DashboardColors.border)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: Row(
            children: List<Widget>.generate(labels.length, (index) {
              final color = index == 0
                  ? DashboardColors.text
                  : DashboardColors.secondaryText;
              return Expanded(
                child: InkWell(
                  onTap: () => onSelect(index),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(icons[index], size: 22, color: color),
                      const SizedBox(height: 3),
                      Text(
                        labels[index],
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: color,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }
}
