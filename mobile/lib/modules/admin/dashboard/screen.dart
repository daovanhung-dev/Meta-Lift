import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:metalift_mobile/design_system/design_system.dart';
import 'package:metalift_mobile/modules/admin/admin_models.dart';
import 'package:metalift_mobile/modules/admin/dashboard/controller.dart';
import 'package:metalift_mobile/modules/admin/shared/widgets.dart';

/// Màn Tổng quan điều hành Admin chuẩn Apple Liquid Glass (iOS 26 / macOS 26).
class AdminOverviewScreen extends StatefulWidget {
  /// Tạo màn tổng quan với dependency được inject từ composition root.
  const AdminOverviewScreen({
    required this.controller,
    required this.session,
    this.onLogout,
    super.key,
  });

  final AdminDashboardController controller;
  final AdminSessionModel session;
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
    unawaited(_load());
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
    final theme = context.ml;
    final colors = theme.colors;
    final overview = _overview;

    return MlPageScaffold(
      title: 'Tổng quan',
      subtitle: overview?.asOf != null
          ? 'Cập nhật lúc ${adminFormatDate(overview!.asOf)}'
          : 'Trung tâm điều hành dự án, nhân sự và trợ lý AI.',
      showBackButton: false,
      onRefresh: _load,
      children: [
        if (_loading && overview == null)
          const MlLoadingState(label: 'Đang tải số liệu điều hành…')
        else if (_error != null && overview == null)
          MlErrorState(message: _error!, onRetry: _load)
        else if (overview != null) ...[
          MlHeroCard(
            eyebrow: 'Trợ lý AI điều hành',
            title: overview.waitingAiInstructions > 0
                ? '${overview.waitingAiInstructions} yêu cầu đang chờ chỉ thị'
                : 'Hệ thống vận hành ổn định',
            subtitle: overview.waitingAiInstructions > 0
                ? 'AI đã tổng hợp bất thường cần Admin xem xét và giao hướng xử lý.'
                : 'Hiện không có yêu cầu chỉ thị tồn đọng cần phản hồi.',
            trailing: MlStatusBadge(
              label: overview.waitingAiInstructions > 0
                  ? 'Cần duyệt'
                  : 'Ổn định',
              kind: overview.waitingAiInstructions > 0
                  ? MlStatusKind.gold
                  : MlStatusKind.success,
            ),
            bottom: MlButton(
              label: 'Mở trợ lý AI',
              icon: Icons.auto_awesome_rounded,
              variant: MlButtonVariant.primary,
              size: MlButtonSize.compact,
              expand: true,
              onPressed: () => context.go('/admin/ai'),
            ),
          ),
          const SizedBox(height: MlSpacing.xl),
          const MlSectionHeader('Tình hình vận hành'),
          MlMetricGrid(
            items: [
              MlMetricData(
                label: 'Dự án đang chạy',
                value: '${overview.activeProjects}',
                icon: Icons.apartment_rounded,
                accentColor: colors.accent,
                onTap: () => context.go('/admin/projects'),
              ),
              MlMetricData(
                label: 'Hợp đồng chờ duyệt',
                value: '${overview.pendingContractRequests}',
                icon: Icons.description_rounded,
                accentColor: colors.systemIndigo,
                onTap: () => context.push('/admin/contract-requests'),
              ),
              MlMetricData(
                label: 'Chờ giao kỹ thuật',
                value: '${overview.pendingProjectRequests}',
                icon: Icons.assignment_ind_rounded,
                accentColor: colors.gold,
                onTap: () => context.go('/admin/projects'),
              ),
              MlMetricData(
                label: 'Lịch quá hạn',
                value: '${overview.overdueProjects}',
                icon: Icons.event_busy_rounded,
                accentColor: overview.overdueProjects > 0
                    ? colors.error
                    : colors.success,
                onTap: () => context.go('/admin/projects'),
              ),
            ],
          ),
          const SizedBox(height: MlSpacing.xl),
          const MlSectionHeader('Cần xem xét ngay'),
          MlInsetGroup(
            children: [
              MlListRow(
                title: 'Yêu cầu đổi hoặc hủy lịch',
                subtitle: 'Xét duyệt thay đổi lịch khảo sát từ kỹ thuật',
                icon: Icons.edit_calendar_rounded,
                iconColor: colors.warning,
                iconBackground: colors.warningSoft,
                trailing: MlStatusBadge(
                  label: '${overview.pendingScheduleChanges}',
                  kind: overview.pendingScheduleChanges > 0
                      ? MlStatusKind.warning
                      : MlStatusKind.success,
                  showIcon: false,
                ),
                showChevron: true,
                onTap: () => context.push('/admin/schedule-changes'),
              ),
              MlListRow(
                title: 'Vị trí GPS chờ xét duyệt',
                subtitle: 'Rà soát lượt check-in thiếu hoặc lệch vị trí',
                icon: Icons.location_searching_rounded,
                iconColor: colors.error,
                iconBackground: colors.errorSoft,
                trailing: MlStatusBadge(
                  label: '${overview.pendingLocationReviews}',
                  kind: overview.pendingLocationReviews > 0
                      ? MlStatusKind.error
                      : MlStatusKind.success,
                  showIcon: false,
                ),
                showChevron: true,
                onTap: () => context.push('/admin/location-reviews'),
              ),
              MlListRow(
                title: 'Yêu cầu duyệt hợp đồng',
                subtitle: 'Kiểm tra hồ sơ khách hàng trước khi lập lịch ký',
                icon: Icons.fact_check_rounded,
                iconColor: colors.accent,
                iconBackground: colors.accentSoft,
                trailing: MlStatusBadge(
                  label: '${overview.pendingContractRequests}',
                  kind: overview.pendingContractRequests > 0
                      ? MlStatusKind.info
                      : MlStatusKind.success,
                  showIcon: false,
                ),
                showChevron: true,
                onTap: () => context.push('/admin/contract-requests'),
              ),
            ],
          ),
          const SizedBox(height: MlSpacing.xl),
          const MlSectionHeader('Phân hệ quản trị'),
          MlInsetGroup(
            children: [
              MlListRow(
                title: 'Báo giá & Hồ sơ thương mại',
                subtitle: 'Bảng giá, phê duyệt báo giá và hồ sơ pháp nhân',
                icon: Icons.request_quote_rounded,
                iconColor: colors.gold,
                iconBackground: colors.goldSoft,
                onTap: () => context.push('/admin/commercial'),
              ),
              MlListRow(
                title: 'Data khách hàng tiềm năng',
                subtitle: 'Nhập danh sách, lọc tiềm năng và phân công Sale',
                icon: Icons.people_alt_rounded,
                iconColor: colors.accent,
                iconBackground: colors.accentSoft,
                onTap: () => context.push('/admin/leads'),
              ),
              MlListRow(
                title: 'Dự án và bàn giao',
                subtitle:
                    '${overview.activeProjects} đang vận hành • ${overview.pendingProjectRequests} chờ giao KT',
                icon: Icons.apartment_rounded,
                iconColor: colors.systemIndigo,
                iconBackground: colors.systemIndigo.withValues(alpha: 0.14),
                onTap: () => context.go('/admin/projects'),
              ),
              MlListRow(
                title: 'Mẫu checklist lắp đặt',
                subtitle: 'Quản lý mẫu kiểm tra thang kính và thang hố gạch',
                icon: Icons.checklist_rtl_rounded,
                iconColor: colors.systemTeal,
                iconBackground: colors.systemTeal.withValues(alpha: 0.14),
                onTap: () => context.push('/admin/installation-templates'),
              ),
              MlListRow(
                title: 'Nhân sự & Chức trách',
                subtitle:
                    'Hiệu suất kinh doanh, kỹ thuật và phân quyền chuyên môn',
                icon: Icons.groups_rounded,
                iconColor: colors.systemGreen,
                iconBackground: colors.successSoft,
                onTap: () => context.go('/admin/employees'),
              ),
              MlListRow(
                title: 'Thông báo hệ thống',
                subtitle: '${overview.unreadNotifications} thông báo chưa đọc',
                icon: Icons.notifications_rounded,
                iconColor: colors.systemOrange,
                iconBackground: colors.warningSoft,
                onTap: () => context.push('/admin/notifications'),
              ),
              MlListRow(
                title: 'Cấu hình hệ thống',
                subtitle: 'Danh mục công trình và quy chuẩn vận hành',
                icon: Icons.tune_rounded,
                iconColor: colors.secondaryLabel,
                iconBackground: colors.fill,
                onTap: () => context.push('/admin/settings'),
              ),
            ],
          ),
          if (_error != null) ...[
            const SizedBox(height: MlSpacing.md),
            MlBanner(
              title: 'Làm mới chưa thành công',
              message: _error!,
              kind: MlStatusKind.error,
              actionLabel: 'Thử lại',
              onAction: _load,
            ),
          ],
        ],
      ],
    );
  }
}
