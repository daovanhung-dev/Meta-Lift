import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:metalift_mobile/modules/admin/admin_models.dart';
import 'package:metalift_mobile/modules/admin/dashboard/controller.dart';
import 'package:metalift_mobile/modules/admin/shared/widgets.dart';

/// Màn Tổng quan Admin dùng dữ liệu thật từ API overview.
class AdminOverviewScreen extends StatefulWidget {
  /// Tạo màn tổng quan với dependency đã được composition root truyền vào.
  const AdminOverviewScreen({
    required this.controller,
    required this.session,
    this.onLogout,
    super.key,
  });

  /// Controller điều phối API Admin.
  final AdminDashboardController controller;

  /// Phiên Admin đã được xác nhận GLOBAL.
  final AdminSessionModel session;

  /// Thoát phiên Admin hiện tại.
  final VoidCallback? onLogout;

  @override
  State<AdminOverviewScreen> createState() => _AdminOverviewScreenState();
}

class _AdminOverviewScreenState extends State<AdminOverviewScreen> {
  AdminOverviewModel? _overview;
  String? _error;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final overview = await widget.controller.loadOverview();
      if (mounted) {
        setState(() => _overview = overview);
      }
    } catch (error) {
      if (mounted) {
        setState(() => _error = error.toString());
      }
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final overview = _overview;
    return AdminPageContainer(
      children: [
        AdminTopHeader(
          session: widget.session,
          onLogout: widget.onLogout,
          unreadCount: overview?.unreadNotifications,
          onNotifications: () => openAdminNotifications(context),
        ),
        const SizedBox(height: 22),
        const Text(
          'Tổng quan',
          style: TextStyle(
            color: AdminDesignColors.text,
            fontSize: 28,
            fontWeight: FontWeight.w700,
          ),
        ),
        if (overview?.asOf != null) ...[
          const SizedBox(height: 4),
          Text(
            'Dữ liệu cập nhật ${adminFormatDate(overview!.asOf)}',
            style: const TextStyle(
              color: AdminDesignColors.secondaryText,
              fontSize: 12,
            ),
          ),
        ],
        const SizedBox(height: 18),
        if (_loading && overview == null)
          const AdminStateMessage(
            message: 'Đang tải số liệu điều hành…',
            isLoading: true,
          )
        else if (_error != null && overview == null)
          AdminStateMessage(message: _error!, onRetry: _load)
        else if (overview != null) ...[
          _OverviewAiCard(
            waitingCount: overview.waitingAiInstructions,
            onOpen: () => context.go('/admin/ai'),
          ),
          const SizedBox(height: 18),
          const AdminSectionHeader(title: 'Tình hình vận hành'),
          const SizedBox(height: 10),
          _OverviewMetricGrid(overview: overview),
          const SizedBox(height: 20),
          const AdminSectionHeader(title: 'Cảnh báo và yêu cầu'),
          const SizedBox(height: 9),
          _OverviewAttentionCard(
            title: 'Yêu cầu đổi hoặc hủy lịch',
            count: overview.pendingScheduleChanges,
            icon: Icons.event_busy_outlined,
            onTap: () => context.push('/admin/schedule-changes'),
          ),
          const SizedBox(height: 8),
          _OverviewAttentionCard(
            title: 'Vị trí GPS chờ xét duyệt',
            count: overview.pendingLocationReviews,
            icon: Icons.location_searching_outlined,
            onTap: () => context.push('/admin/location-reviews'),
          ),
          const SizedBox(height: 22),
          const AdminSectionHeader(title: 'Lối tắt'),
          const SizedBox(height: 10),
          _OverviewLinkCard(
            icon: Icons.checklist_rtl_outlined,
            title: 'Mẫu checklist lắp đặt',
            subtitle: 'Khởi tạo và kích hoạt mẫu lắp đặt thang kính / hố gạch',
            onTap: () => context.push('/admin/installation-templates'),
          ),
          const SizedBox(height: 10),
          _OverviewLinkCard(
            icon: Icons.apartment_outlined,
            title: 'Dự án và bàn giao',
            subtitle:
                '${overview.activeProjects} dự án đang chạy • '
                '${overview.pendingProjectRequests} yêu cầu chờ giao kỹ thuật',
            onTap: () => context.go('/admin/projects'),
          ),
          const SizedBox(height: 10),
          _OverviewLinkCard(
            icon: Icons.groups_outlined,
            title: 'Nhân sự',
            subtitle: 'Xem chỉ số Sale và Kỹ thuật đã ghi nhận',
            onTap: () => context.go('/admin/employees'),
          ),
          const SizedBox(height: 10),
          _OverviewLinkCard(
            icon: Icons.people_alt_outlined,
            title: 'Data khách hàng',
            subtitle: 'Theo dõi Lead và lịch sử chăm sóc trong phạm vi Admin',
            onTap: () => context.go('/admin/leads'),
          ),
          const SizedBox(height: 10),
          _OverviewLinkCard(
            icon: Icons.tune_rounded,
            title: 'Cấu hình hệ thống',
            subtitle: 'Xem nhóm cấu hình; thao tác ghi chờ API backend',
            onTap: () => context.go('/admin/settings'),
          ),
          const SizedBox(height: 10),
          _OverviewLinkCard(
            icon: Icons.notifications_none,
            title: 'Thông báo',
            subtitle: '${overview.unreadNotifications} mục chưa đọc',
            onTap: () => openAdminNotifications(context),
          ),
          if (_error != null) ...[
            const SizedBox(height: 12),
            Text(
              'Làm mới thất bại: $_error',
              style: const TextStyle(color: AdminDesignColors.danger),
            ),
          ],
        ],
        const SizedBox(height: 14),
        if (!_loading && overview != null)
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              onPressed: _load,
              icon: const Icon(Icons.refresh, size: 18),
              label: const Text('Làm mới dữ liệu'),
            ),
          ),
      ],
    );
  }
}

/// Thẻ AI dùng các số liệu có thật từ API tổng quan.
class _OverviewAiCard extends StatelessWidget {
  const _OverviewAiCard({required this.waitingCount, required this.onOpen});

  final int waitingCount;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AdminDesignColors.darkSurface,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const CircleAvatar(
                radius: 18,
                backgroundColor: Color(0xFF353538),
                child: Icon(
                  Icons.smart_toy_outlined,
                  color: AdminDesignColors.gold,
                ),
              ),
              const SizedBox(width: 11),
              const Expanded(
                child: Text(
                  'Trợ lý AI',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              AdminStatusBadge(
                label: '$waitingCount chờ chỉ thị',
                kind: waitingCount > 0
                    ? AdminStatusKind.warning
                    : AdminStatusKind.success,
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            waitingCount > 0
                ? 'Có $waitingCount yêu cầu cần Admin xem xét và phản hồi.'
                : 'Hiện không có yêu cầu chỉ thị đang chờ.',
            style: const TextStyle(
              color: Color(0xFFD5D5D8),
              fontSize: 13,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: onOpen,
              style: FilledButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: AdminDesignColors.text,
                shape: const StadiumBorder(),
              ),
              icon: const Icon(Icons.arrow_forward, size: 17),
              label: const Text('Mở trợ lý AI'),
            ),
          ),
        ],
      ),
    );
  }
}

/// Các ô số liệu được dựng từ envelope AdminOverview.
class _OverviewMetricGrid extends StatelessWidget {
  const _OverviewMetricGrid({required this.overview});

  final AdminOverviewModel overview;

  @override
  Widget build(BuildContext context) {
    final metrics = [
      _MetricData('Dự án đang chạy', overview.activeProjects, Icons.apartment),
      _MetricData(
        'Yêu cầu hợp đồng chờ',
        overview.pendingContractRequests,
        Icons.description_outlined,
      ),
      _MetricData(
        'Chờ giao kỹ thuật',
        overview.pendingProjectRequests,
        Icons.assignment_ind_outlined,
      ),
      _MetricData(
        'Lịch khảo sát quá hạn',
        overview.overdueProjects,
        Icons.event_busy_outlined,
      ),
    ];
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 480 ? 4 : 2;
        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: metrics.length,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: columns,
            crossAxisSpacing: 10,
            mainAxisSpacing: 10,
            childAspectRatio: columns == 2 ? 1.3 : 1.0,
          ),
          itemBuilder: (context, index) =>
              _OverviewMetricCard(data: metrics[index]),
        );
      },
    );
  }
}

class _OverviewAttentionCard extends StatelessWidget {
  const _OverviewAttentionCard({
    required this.title,
    required this.count,
    required this.icon,
    this.onTap,
  });

  final String title;
  final int count;
  final IconData icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => AdminCard(
    onTap: onTap,
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
    child: Row(
      children: [
        Icon(icon, color: AdminDesignColors.gold),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            title,
            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12),
          ),
        ),
        AdminStatusBadge(
          label: '$count',
          kind: count > 0 ? AdminStatusKind.warning : AdminStatusKind.success,
        ),
        if (onTap != null) ...[
          const SizedBox(width: 4),
          const Icon(
            Icons.chevron_right,
            size: 18,
            color: AdminDesignColors.secondaryText,
          ),
        ],
      ],
    ),
  );
}

class _MetricData {
  const _MetricData(this.label, this.value, this.icon);

  final String label;
  final int value;
  final IconData icon;
}

class _OverviewMetricCard extends StatelessWidget {
  const _OverviewMetricCard({required this.data});

  final _MetricData data;

  @override
  Widget build(BuildContext context) {
    return AdminCard(
      padding: const EdgeInsets.all(13),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Icon(data.icon, size: 20, color: AdminDesignColors.secondaryText),
          Text(
            '${data.value}',
            style: const TextStyle(
              color: AdminDesignColors.text,
              fontSize: 23,
              fontWeight: FontWeight.w700,
            ),
          ),
          Text(
            data.label,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: AdminDesignColors.secondaryText,
              fontSize: 11,
              height: 1.2,
            ),
          ),
        ],
      ),
    );
  }
}

class _OverviewLinkCard extends StatelessWidget {
  const _OverviewLinkCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return AdminCard(
      onTap: onTap,
      child: Row(
        children: [
          Icon(icon, color: AdminDesignColors.text, size: 23),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: AdminDesignColors.text,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  subtitle,
                  style: const TextStyle(
                    color: AdminDesignColors.secondaryText,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          const Icon(
            Icons.chevron_right,
            color: AdminDesignColors.secondaryText,
          ),
        ],
      ),
    );
  }
}
