import 'package:material_ui/material_ui.dart';
import 'package:metalift_mobile/core/constants/app_colors.dart';
import 'package:metalift_mobile/features/guest/dashboard/guest_dashboard_model.dart';

/// Card tiến độ dự án màu tối, gồm các mốc và lịch hẹn tiếp theo.
class GuestProjectCard extends StatelessWidget {
  const GuestProjectCard({super.key, required this.data});

  final GuestDashboardModel data;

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
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      data.projectCode,
                      style: const TextStyle(
                        fontSize: 12,
                        fontFamily: 'monospace',
                        fontWeight: FontWeight.w500,
                        color: DashboardColors.gold,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      data.projectName,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                    Text(
                      data.projectDescription,
                      style: const TextStyle(
                        fontSize: 14,
                        height: 1.4,
                        color: DashboardColors.darkSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: DashboardColors.darkSurface,
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Text(
                  data.projectStage,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: DashboardColors.gold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          // Mỗi mốc hiển thị thanh màu tương ứng trạng thái hiện tại.
          Row(
            children: data.milestones
                .asMap()
                .entries
                .map(
                  (entry) => Expanded(
                    child: Padding(
                      padding: EdgeInsets.only(
                        right: entry.key == data.milestones.length - 1 ? 0 : 4,
                      ),
                      child: _MilestoneBar(milestone: entry.value),
                    ),
                  ),
                )
                .toList(),
          ),
          const SizedBox(height: 12),
          Text.rich(
            TextSpan(
              style: const TextStyle(
                fontSize: 14,
                height: 1.45,
                color: DashboardColors.darkSecondary,
              ),
              children: [
                const TextSpan(text: 'Lịch hẹn tiếp theo: '),
                TextSpan(
                  text: data.nextAppointment,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                TextSpan(text: ' — ${data.appointmentDescription}'),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Thanh tiến độ và nhãn của một mốc xây dựng.
class _MilestoneBar extends StatelessWidget {
  const _MilestoneBar({required this.milestone});

  final GuestMilestone milestone;

  @override
  Widget build(BuildContext context) {
    final (barColor, labelColor) = switch (milestone.status) {
      GuestMilestoneStatus.completed => (
        DashboardColors.success,
        DashboardColors.background,
      ),
      GuestMilestoneStatus.active => (
        DashboardColors.gold,
        DashboardColors.gold,
      ),
      GuestMilestoneStatus.upcoming => (
        DashboardColors.darkSurface,
        DashboardColors.darkSecondary,
      ),
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          height: 6,
          decoration: BoxDecoration(
            color: barColor,
            borderRadius: BorderRadius.circular(16),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          milestone.label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w500,
            color: labelColor,
          ),
        ),
      ],
    );
  }
}

/// Card thông tin kỹ thuật viên và các nút liên hệ.
class GuestTechnicianCard extends StatelessWidget {
  const GuestTechnicianCard({
    super.key,
    required this.data,
    required this.onCallTechnician,
    required this.onCallSale,
  });

  final GuestDashboardModel data;
  final VoidCallback onCallTechnician;
  final VoidCallback onCallSale;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: DashboardColors.surface,
        border: Border.all(color: DashboardColors.border),
        borderRadius: BorderRadius.circular(20),
        // Bóng nhẹ giúp card nổi khỏi nền như thiết kế Stitch.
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
              Container(
                width: 48,
                height: 48,
                alignment: Alignment.center,
                decoration: const BoxDecoration(
                  color: DashboardColors.text,
                  shape: BoxShape.circle,
                ),
                child: Text(
                  data.technicianInitials,
                  style: const TextStyle(
                    color: DashboardColors.gold,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      data.technicianName,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: DashboardColors.text,
                      ),
                    ),
                    Text(
                      data.technicianInfo,
                      style: const TextStyle(
                        fontSize: 12,
                        height: 1.3,
                        color: DashboardColors.secondaryText,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            data.contactDescription,
            style: const TextStyle(
              fontSize: 14,
              height: 1.45,
              color: DashboardColors.secondaryText,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _ContactButton(
                  label: 'Gọi kỹ thuật',
                  icon: Icons.call_outlined,
                  primary: true,
                  onTap: onCallTechnician,
                ),
              ),
              const SizedBox(width: 8),
              _ContactButton(
                label: 'Gọi Sale',
                icon: Icons.support_agent,
                primary: false,
                onTap: onCallSale,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Nút liên hệ dạng pill theo thiết kế HTML.
class _ContactButton extends StatelessWidget {
  const _ContactButton({
    required this.label,
    required this.icon,
    required this.primary,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool primary;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = primary ? Colors.white : DashboardColors.text;
    return Material(
      color: primary ? DashboardColors.text : DashboardColors.background,
      borderRadius: BorderRadius.circular(28),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(28),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 14),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 18, color: color),
              const SizedBox(width: 4),
              Text(
                label,
                style: TextStyle(
                  color: color,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Card mở chức năng đánh giá buổi khảo sát.
class GuestRatingCard extends StatelessWidget {
  const GuestRatingCard({
    super.key,
    required this.surveyDate,
    required this.onTap,
  });

  final String surveyDate;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: DashboardColors.surface,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(20),
      side: const BorderSide(color: DashboardColors.border),
    ),
    elevation: 2,
    shadowColor: const Color(0x1F000000),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: const BoxDecoration(
                color: DashboardColors.warningSurface,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.stars,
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
                    'Đánh giá thái độ kỹ thuật',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: DashboardColors.text,
                    ),
                  ),
                  Text(
                    'Buổi khảo sát ngày $surveyDate',
                    style: const TextStyle(
                      fontSize: 14,
                      height: 1.4,
                      color: DashboardColors.secondaryText,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            const Icon(
              Icons.chevron_right,
              size: 20,
              color: DashboardColors.secondaryText,
            ),
          ],
        ),
      ),
    ),
  );
}

/// Thanh điều hướng dành cho khách hàng.
class GuestDashboardTabBar extends StatelessWidget {
  const GuestDashboardTabBar({super.key, required this.onSelect});

  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    const labels = ['Dự án', 'Tiến độ', 'Kỹ thuật', 'Bảo trì'];
    const icons = [
      Icons.home,
      Icons.timeline,
      Icons.engineering,
      Icons.verified_user_outlined,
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
                          color: color,
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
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
