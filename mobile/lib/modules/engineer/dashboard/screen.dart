import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:metalift_mobile/design_system/design_system.dart';
import 'package:metalift_mobile/modules/engineer/dashboard/controller.dart';
import 'package:metalift_mobile/modules/shared/workspace_data.dart';
import 'package:metalift_mobile/modules/shared/workspace_navigation_selection_scope.dart';

/// Buồng lái hiện trường (Field Cockpit) dành cho Kỹ thuật viên Meta Lift.
class EngineerDashboardScreen extends StatefulWidget {
  /// Tạo màn lịch trình hôm nay cùng callback mở chi tiết lịch và check-in GPS.
  const EngineerDashboardScreen({
    required this.controller,
    this.onOpenVisit,
    this.onCheckIn,
    super.key,
  });

  final EngineerDashboardController controller;
  final ValueChanged<String>? onOpenVisit;
  final ValueChanged<String>? onCheckIn;

  @override
  State<EngineerDashboardScreen> createState() =>
      _EngineerDashboardScreenState();
}

class _EngineerDashboardScreenState extends State<EngineerDashboardScreen> {
  Map<String, Object?> _overview = const {};
  List<Map<String, Object?>> _visits = const [];
  bool _loading = true;
  String? _error;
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

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final result = await widget.controller.loadFeature('engineer.overview');
      if (!mounted) return;
      setState(() {
        _overview = WorkspaceData.asMap(result.data);
        _visits = result.records;
        _error = result.error;
      });
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.ml;
    final colors = theme.colors;
    final metrics = <MlMetricData>[
      for (final entry in _overview.entries)
        if (entry.value is num)
          MlMetricData(
            label: WorkspaceData.labelFor(entry.key),
            value: WorkspaceData.humanizeValue(entry.value),
            icon: _metricIcon(entry.key),
            accentColor: entry.key.toLowerCase().contains('overdue')
                ? colors.error
                : colors.accent,
          ),
    ];

    final nextVisit = _visits.isNotEmpty ? _visits.first : null;
    final nextScheduleId = nextVisit == null
        ? ''
        : WorkspaceData.idFrom(nextVisit, 'scheduleId');

    return MlPageScaffold(
      title: 'Công việc hôm nay',
      subtitle: 'Lịch khảo sát, công trình và các mốc kỹ thuật cần xử lý.',
      showBackButton: false,
      onRefresh: _load,
      children: [
        if (_loading && _overview.isEmpty && _visits.isEmpty)
          const MlLoadingState(label: 'Đang tải lịch trình hiện trường…')
        else if (_error != null && _overview.isEmpty && _visits.isEmpty)
          MlErrorState(message: _error!, onRetry: _load)
        else ...[
          if (nextVisit != null)
            MlHeroCard(
              eyebrow: 'Nhiệm vụ ưu tiên tiếp theo',
              title:
                  WorkspaceData.firstValue(nextVisit, const [
                    'siteAddress',
                    'address',
                    'projectName',
                    'purpose',
                  ]).isEmpty
                  ? 'Lịch khảo sát công trình'
                  : WorkspaceData.humanizeValue(
                      WorkspaceData.firstValue(nextVisit, const [
                        'siteAddress',
                        'address',
                        'projectName',
                        'purpose',
                      ]),
                    ),
              subtitle: [
                WorkspaceData.humanizeValue(
                  WorkspaceData.firstValue(nextVisit, const ['purpose']),
                ),
                WorkspaceData.humanizeValue(
                  WorkspaceData.firstValue(nextVisit, const [
                    'scheduledAt',
                    'nextVisitAt',
                  ]),
                ),
              ].where((part) => part.isNotEmpty).join(' • '),
              bottom: Row(
                children: [
                  if (widget.onCheckIn != null && nextScheduleId.isNotEmpty)
                    Expanded(
                      child: MlButton(
                        label: 'Check-in GPS',
                        icon: Icons.my_location_rounded,
                        size: MlButtonSize.regular,
                        expand: true,
                        onPressed: () => widget.onCheckIn!(nextScheduleId),
                      ),
                    ),
                  if (widget.onCheckIn != null &&
                      widget.onOpenVisit != null &&
                      nextScheduleId.isNotEmpty)
                    const SizedBox(width: 8),
                  if (widget.onOpenVisit != null && nextScheduleId.isNotEmpty)
                    Expanded(
                      child: MlButton(
                        label: 'Xem lịch',
                        icon: Icons.event_note_rounded,
                        variant: MlButtonVariant.secondary,
                        size: MlButtonSize.regular,
                        expand: true,
                        onPressed: () => widget.onOpenVisit!(nextScheduleId),
                      ),
                    ),
                ],
              ),
            )
          else
            MlHeroCard(
              eyebrow: 'Kỹ thuật Meta Lift',
              title: 'Lịch trình hiện trường gọn gàng',
              subtitle: 'Mở danh sách công trình để xem tiến độ 16 bước QT-KT-01 hoặc lịch bảo trì.',
              bottom: MlButton(
                label: 'Mở công trình của tôi',
                icon: Icons.apartment_rounded,
                size: MlButtonSize.compact,
                expand: true,
                onPressed: () =>
                    GoRouter.maybeOf(context)?.go('/engineer/projects'),
              ),
            ),
          if (metrics.isNotEmpty) ...[
            const SizedBox(height: MlSpacing.xl),
            const MlSectionHeader('Tổng quan công việc'),
            MlMetricGrid(items: metrics),
          ],
          const SizedBox(height: MlSpacing.xl),
          MlSectionHeader(
            'Danh sách lịch khảo sát',
            trailingText: _visits.isEmpty ? null : '${_visits.length} lịch',
          ),
          if (_visits.isEmpty)
            const MlEmptyState(
              title: 'Chưa có lịch khảo sát mới',
              message: 'Các lịch khảo sát và kiểm tra công trình được giao sẽ hiển thị tại đây.',
              icon: Icons.event_available_rounded,
            )
          else
            for (final visit in _visits) ...[
              _EngineerVisitCard(
                visit: visit,
                onOpenVisit: widget.onOpenVisit,
                onCheckIn: widget.onCheckIn,
              ),
              const SizedBox(height: MlSpacing.sm),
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
    if (lower.contains('report') || lower.contains('construction')) {
      return Icons.engineering_rounded;
    }
    if (lower.contains('milestone') || lower.contains('incomplete')) {
      return Icons.checklist_rounded;
    }
    if (lower.contains('visit')) return Icons.event_note_rounded;
    if (lower.contains('project') || lower.contains('assignment')) {
      return Icons.apartment_rounded;
    }
    if (lower.contains('maint') || lower.contains('service')) {
      return Icons.build_rounded;
    }
    return Icons.calendar_month_rounded;
  }
}

class _EngineerVisitCard extends StatelessWidget {
  const _EngineerVisitCard({
    required this.visit,
    this.onOpenVisit,
    this.onCheckIn,
  });

  final Map<String, Object?> visit;
  final ValueChanged<String>? onOpenVisit;
  final ValueChanged<String>? onCheckIn;

  @override
  Widget build(BuildContext context) {
    final theme = context.ml;
    final colors = theme.colors;
    final scheduleId = WorkspaceData.idFrom(visit, 'scheduleId');
    final purpose = WorkspaceData.humanizeValue(
      WorkspaceData.firstValue(visit, const ['purpose', 'title']),
    );
    final address = WorkspaceData.firstValue(visit, const [
      'siteAddress',
      'address',
      'projectName',
    ]);
    final when = WorkspaceData.humanizeValue(
      WorkspaceData.firstValue(visit, const ['scheduledAt', 'nextVisitAt']),
    );
    final status = WorkspaceData.firstValue(visit, const ['status']);

    return MlCard(
      onTap: onOpenVisit != null && scheduleId.isNotEmpty
          ? () => onOpenVisit!(scheduleId)
          : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  purpose.isEmpty ? 'Khảo sát công trình' : purpose,
                  style: theme.typography.headline.copyWith(
                    color: colors.label,
                  ),
                ),
              ),
              if (status.isNotEmpty) ...[
                const SizedBox(width: 8),
                MlStatusBadge(
                  label: WorkspaceData.humanizeValue(status),
                  kind: mlStatusKindFrom(status),
                ),
              ],
            ],
          ),
          if (address.isNotEmpty) ...[
            const SizedBox(height: 5),
            Row(
              children: [
                Icon(
                  Icons.location_on_outlined,
                  size: 15,
                  color: colors.secondaryLabel,
                ),
                const SizedBox(width: 5),
                Expanded(
                  child: Text(
                    address,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.typography.footnote.copyWith(
                      color: colors.secondaryLabel,
                    ),
                  ),
                ),
              ],
            ),
          ],
          if (when.isNotEmpty) ...[
            const SizedBox(height: 4),
            Row(
              children: [
                Icon(
                  Icons.schedule_rounded,
                  size: 15,
                  color: colors.secondaryLabel,
                ),
                const SizedBox(width: 5),
                Text(
                  when,
                  style: theme.typography.caption1Emphasized.tabular.copyWith(
                    color: colors.secondaryLabel,
                  ),
                ),
              ],
            ),
          ],
          if (onCheckIn != null && scheduleId.isNotEmpty) ...[
            const SizedBox(height: MlSpacing.md),
            MlButton(
              label: 'Check-in GPS',
              icon: Icons.my_location_rounded,
              variant: MlButtonVariant.tonal,
              size: MlButtonSize.compact,
              expand: true,
              onPressed: () => onCheckIn!(scheduleId),
            ),
          ],
        ],
      ),
    );
  }
}
