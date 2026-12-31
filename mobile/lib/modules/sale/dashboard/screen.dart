import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:metalift_mobile/design_system/design_system.dart';
import 'package:metalift_mobile/modules/sale/dashboard/controller.dart';
import 'package:metalift_mobile/modules/shared/workspace_data.dart';
import 'package:metalift_mobile/modules/shared/workspace_navigation_selection_scope.dart';

/// Tổng quan Sale thiết kế riêng theo Apple Liquid Glass — hiển thị KPI thật,
/// thao tác nhanh và lịch trình chăm sóc mà không phụ thuộc renderer JSON chung.
class SaleDashboardScreen extends StatefulWidget {
  /// Tạo màn tổng quan Sale với controller và lối mở bàn giao dự án.
  const SaleDashboardScreen({
    required this.controller,
    required this.onOpenHandover,
    super.key,
  });

  final SaleDashboardController controller;
  final VoidCallback onOpenHandover;

  @override
  State<SaleDashboardScreen> createState() => SaleDashboardScreenState();
}

/// Quản lý nạp dữ liệu tổng quan và tự làm mới khi quay lại tab Tổng quan.
class SaleDashboardScreenState extends State<SaleDashboardScreen> {
  Map<String, Object?> _overview = const {};
  List<Map<String, Object?>> _records = const [];
  String? _error;
  bool _loading = true;
  int? _lastSelectedBranch;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final selectedBranch =
        WorkspaceNavigationSelectionScope.maybeSelectedBranchOf(context);
    final previous = _lastSelectedBranch;
    _lastSelectedBranch = selectedBranch;
    if (previous != null && previous != selectedBranch && selectedBranch == 0) {
      unawaited(_load());
    }
  }

  /// Làm mới dữ liệu theo yêu cầu bên ngoài khi tab được kích hoạt lại.
  void refresh() {
    unawaited(_load());
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final state = await widget.controller.loadFeature('sale.overview');
      if (!mounted) return;
      setState(() {
        _overview = WorkspaceData.asMap(state.data);
        _records = state.records;
        _error = state.error;
      });
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.ml.colors;
    final numericMetrics = <MlMetricData>[
      for (final entry in _overview.entries)
        if (entry.value is num)
          MlMetricData(
            label: WorkspaceData.labelFor(entry.key),
            value: WorkspaceData.humanizeValue(entry.value),
            icon: _metricIcon(entry.key),
            accentColor: _metricColor(entry.key, colors),
          ),
    ];

    final headline = WorkspaceData.firstValue(_overview, const [
      'displayName',
      'saleDisplayName',
    ]);
    final summaryFields = WorkspaceData.visibleScalarFields(_overview).entries
        .where((e) => e.value is! num && e.key != 'displayName')
        .toList(growable: false);

    return MlPageScaffold(
      title: 'Tổng quan Sale',
      subtitle: 'Khách hàng tiềm năng, lịch ký và tiến độ bàn giao của bạn.',
      showBackButton: false,
      onRefresh: _load,
      children: [
        if (_loading && _overview.isEmpty && _records.isEmpty)
          const MlLoadingState(label: 'Đang tải tổng quan kinh doanh…')
        else if (_error != null && _overview.isEmpty && _records.isEmpty)
          MlErrorState(message: _error!, onRetry: _load)
        else ...[
          MlHeroCard(
            eyebrow: 'Kinh doanh Meta Lift',
            title: headline.isNotEmpty
                ? 'Xin chào, $headline'
                : 'Không gian kinh doanh',
            subtitle: _records.isNotEmpty
                ? 'Bạn có ${_records.length} mục cần ưu tiên theo dõi hôm nay.'
                : 'Tiếp nhận khách mới, lập báo giá và theo sát tiến độ bàn giao.',
            bottom: Row(
              children: [
                Expanded(
                  child: MlButton(
                    label: 'Khách mới',
                    icon: Icons.person_add_alt_1_rounded,
                    size: MlButtonSize.compact,
                    expand: true,
                    onPressed: () {
                      final router = GoRouter.maybeOf(context);
                      router?.push('/sale/customers/new');
                    },
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: MlButton(
                    label: 'Bàn giao dự án',
                    icon: Icons.outbox_rounded,
                    variant: MlButtonVariant.secondary,
                    size: MlButtonSize.compact,
                    expand: true,
                    onPressed: widget.onOpenHandover,
                  ),
                ),
              ],
            ),
          ),
          if (numericMetrics.isNotEmpty) ...[
            const SizedBox(height: MlSpacing.xl),
            const MlSectionHeader('Chỉ số hiện tại'),
            MlMetricGrid(items: numericMetrics),
          ],
          const SizedBox(height: MlSpacing.xl),
          const MlSectionHeader('Lối tắt kinh doanh'),
          MlInsetGroup(
            children: [
              MlListRow(
                title: 'Mở bàn giao dự án',
                subtitle:
                    'Liên kết tài khoản khách hàng và gửi hồ sơ sang Admin',
                icon: Icons.outbox_rounded,
                iconColor: colors.accent,
                iconBackground: colors.accentSoft,
                onTap: widget.onOpenHandover,
              ),
              MlListRow(
                title: 'Lập phương án & Báo giá',
                subtitle:
                    'Cấu hình nhiều thang, dựng bản vẽ sơ bộ và trình duyệt',
                icon: Icons.request_quote_rounded,
                iconColor: colors.gold,
                iconBackground: colors.goldSoft,
                onTap: () =>
                    GoRouter.maybeOf(context)
                        ?.push('/sale/contracts/commercial'),
              ),
              MlListRow(
                title: 'Khách hàng đang chăm sóc',
                subtitle: 'Lọc tiềm năng, xem đánh giá AI và lịch hẹn lại',
                icon: Icons.person_search_rounded,
                iconColor: colors.systemGreen,
                iconBackground: colors.successSoft,
                onTap: () => GoRouter.maybeOf(context)?.go('/sale/customers'),
              ),
              MlListRow(
                title: 'Hợp đồng & Lịch ký',
                subtitle: 'Theo dõi yêu cầu duyệt và xác nhận ký kèm ảnh',
                icon: Icons.description_rounded,
                iconColor: colors.systemIndigo,
                iconBackground: colors.systemIndigo.withValues(alpha: 0.14),
                onTap: () => GoRouter.maybeOf(context)?.go('/sale/contracts'),
              ),
            ],
          ),
          if (_records.isNotEmpty) ...[
            const SizedBox(height: MlSpacing.xl),
            MlSectionHeader(
              'Cần theo dõi',
              trailingText: '${_records.length} mục',
            ),
            MlInsetGroup(
              dividerIndent: 16,
              children: [
                for (final row in _records) _SaleOverviewRecordRow(row: row),
              ],
            ),
          ] else if (summaryFields.isNotEmpty) ...[
            const SizedBox(height: MlSpacing.xl),
            const MlSectionHeader('Chi tiết phiên'),
            MlInsetGroup(
              dividerIndent: 16,
              children: [
                for (final entry in summaryFields)
                  MlKeyValueRow(
                    label: WorkspaceData.labelFor(entry.key),
                    value: WorkspaceData.humanizeValue(entry.value),
                  ),
              ],
            ),
          ],
          if (_error != null) ...[
            const SizedBox(height: MlSpacing.md),
            MlBanner(
              title: 'Chưa thể làm mới',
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

  IconData _metricIcon(String key) {
    final lower = key.toLowerCase();
    if (lower.contains('overdue')) return Icons.warning_amber_rounded;
    if (lower.contains('unread') || lower.contains('notif')) {
      return Icons.notifications_active_rounded;
    }
    if (lower.contains('needsinfo') || lower.contains('needs_info')) {
      return Icons.edit_note_rounded;
    }
    if (lower.contains('pending')) return Icons.pending_actions_rounded;
    if (lower.contains('sign')) return Icons.draw_rounded;
    if (lower.contains('contract')) return Icons.description_rounded;
    if (lower.contains('lead') || lower.contains('customer')) {
      return Icons.people_alt_rounded;
    }
    if (lower.contains('follow') || lower.contains('schedule')) {
      return Icons.alarm_rounded;
    }
    if (lower.contains('handover') || lower.contains('support')) {
      return Icons.handshake_rounded;
    }
    if (lower.contains('project')) return Icons.apartment_rounded;
    return Icons.insights_rounded;
  }

  Color _metricColor(String key, MlColorTokens colors) {
    final lower = key.toLowerCase();
    if (lower.contains('overdue')) return colors.error;
    if (lower.contains('sign') || lower.contains('contract')) {
      return colors.gold;
    }
    if (lower.contains('lead')) return colors.accent;
    return colors.systemIndigo;
  }
}

class _SaleOverviewRecordRow extends StatelessWidget {
  const _SaleOverviewRecordRow({required this.row});

  final Map<String, Object?> row;

  @override
  Widget build(BuildContext context) {
    final title = WorkspaceData.firstValue(row, const [
      'fullName',
      'displayName',
      'customerName',
      'projectName',
      'title',
    ]);
    final sub = WorkspaceData.firstValue(row, const [
      'plannedDate',
      'nextFollowUpAt',
      'scheduledAt',
      'address',
      'objective',
    ]);
    final status = WorkspaceData.firstValue(row, const ['status', 'potential']);
    final leadId = WorkspaceData.idFrom(row, 'leadId');
    final recordId = WorkspaceData.idFrom(row, 'recordId');

    return MlListRow(
      title: title.isEmpty ? 'Hồ sơ kinh doanh' : title,
      subtitle: sub.isEmpty ? null : WorkspaceData.humanizeValue(sub),
      trailing: status.isEmpty
          ? null
          : MlStatusBadge(
              label: WorkspaceData.humanizeValue(status),
              kind: mlStatusKindFrom(status),
            ),
      showChevron: leadId.isNotEmpty || recordId.isNotEmpty,
      onTap: leadId.isNotEmpty
          ? () => GoRouter.maybeOf(context)?.push('/sale/customers/$leadId')
          : recordId.isNotEmpty
          ? () =>
                GoRouter.maybeOf(context)
                    ?.push('/sale/contracts/signing/$recordId')
          : null,
    );
  }
}
