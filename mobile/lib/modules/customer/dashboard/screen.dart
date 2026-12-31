import 'dart:async';

import 'package:flutter/material.dart';
import 'package:metalift_mobile/design_system/design_system.dart';
import 'package:metalift_mobile/modules/customer/dashboard/controller.dart';
import 'package:metalift_mobile/modules/shared/workspace_data.dart';
import 'package:metalift_mobile/modules/shared/workspace_navigation_selection_scope.dart';

/// Trang chủ Khách hàng chuẩn Apple Home — rõ tiến độ công trình và liên hệ trực tiếp.
class CustomerDashboardScreen extends StatefulWidget {
  /// Tạo màn tổng quan dự án cho chủ nhà.
  const CustomerDashboardScreen({
    required this.controller,
    required this.onOpenProject,
    required this.onOpenTechnician,
    super.key,
  });

  final CustomerDashboardController controller;
  final ValueChanged<String> onOpenProject;
  final ValueChanged<String> onOpenTechnician;

  @override
  State<CustomerDashboardScreen> createState() =>
      _CustomerDashboardScreenState();
}

class _CustomerDashboardScreenState extends State<CustomerDashboardScreen> {
  List<Map<String, Object?>> _projects = const [];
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
      final result = await widget.controller.loadFeature(
        'guest.projects',
        queryParameters: const {'page': 1, 'pageSize': 100},
      );
      if (!mounted) return;
      setState(() {
        _projects = result.records;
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
    return MlPageScaffold(
      title: 'Công trình của tôi',
      subtitle: 'Theo dõi hành trình lắp đặt và chăm sóc thang máy Meta Lift.',
      showBackButton: false,
      onRefresh: _load,
      children: [
        if (_loading && _projects.isEmpty)
          const MlLoadingState(label: 'Đang tải thông tin công trình…')
        else if (_error != null && _projects.isEmpty)
          MlErrorState(message: _error!, onRetry: _load)
        else if (_projects.isEmpty)
          const MlEmptyState(
            title: 'Chưa có công trình được liên kết',
            message: 'Tài khoản của bạn đã sẵn sàng. Nhân viên kinh doanh Meta Lift sẽ liên hệ tư vấn và liên kết công trình sau khi ký hợp đồng.',
            icon: Icons.home_work_outlined,
          )
        else
          for (final project in _projects) ...[
            _CustomerProjectHomeCard(
              project: project,
              onOpenProject: widget.onOpenProject,
              onOpenTechnician: widget.onOpenTechnician,
              accentColor: colors.accent,
            ),
            const SizedBox(height: MlSpacing.md),
          ],
      ],
    );
  }
}

class _CustomerProjectHomeCard extends StatelessWidget {
  const _CustomerProjectHomeCard({
    required this.project,
    required this.onOpenProject,
    required this.onOpenTechnician,
    required this.accentColor,
  });

  final Map<String, Object?> project;
  final ValueChanged<String> onOpenProject;
  final ValueChanged<String> onOpenTechnician;
  final Color accentColor;

  @override
  Widget build(BuildContext context) {
    final theme = context.ml;
    final colors = theme.colors;
    final projectId = WorkspaceData.idFrom(project, 'projectId');
    final title = WorkspaceData.firstValue(project, const [
      'projectName',
      'address',
      'name',
      'serviceName',
    ]);
    final address = WorkspaceData.firstValue(project, const ['address']);
    final stage = WorkspaceData.firstValue(project, const ['stage', 'status']);
    final technician = WorkspaceData.firstValue(project, const [
      'technicianName',
    ]);
    final progressRaw =
        project['progressPercent'] ??
        project['progress'] ??
        _estimateStageProgress(stage);
    final progress = progressRaw is num
        ? (progressRaw.toDouble() / 100).clamp(0.0, 1.0)
        : 0.2;

    return MlCard(
      radius: MlShapes.radiusPanel,
      padding: const EdgeInsets.all(MlSpacing.lg),
      onTap: projectId.isEmpty ? null : () => onOpenProject(projectId),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: colors.elevatedHero,
                  borderRadius: MlShapes.rowRadius,
                ),
                child: Icon(
                  Icons.elevator_rounded,
                  color: colors.gold,
                  size: 24,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title.isEmpty ? 'Dự án thang máy Meta Lift' : title,
                      style: theme.typography.headline.copyWith(
                        color: colors.label,
                      ),
                    ),
                    if (address.isNotEmpty && address != title) ...[
                      const SizedBox(height: 3),
                      Text(
                        address,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.typography.footnote.copyWith(
                          color: colors.secondaryLabel,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (stage.isNotEmpty) ...[
                const SizedBox(width: 8),
                MlStatusBadge(
                  label: WorkspaceData.humanizeValue(stage),
                  kind: mlStatusKindFrom(stage),
                ),
              ],
            ],
          ),
          const SizedBox(height: MlSpacing.lg),
          MlStepProgressBar(
            progress: progress,
            label: 'Tiến độ hành trình thang máy',
            trailingLabel: '${(progress * 100).round()}%',
            color: progress >= 1.0 ? colors.systemGreen : accentColor,
          ),
          if (technician.isNotEmpty) ...[
            const SizedBox(height: MlSpacing.md),
            Row(
              children: [
                Icon(
                  Icons.engineering_rounded,
                  size: 16,
                  color: colors.secondaryLabel,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'Kỹ thuật phụ trách: $technician',
                    style: theme.typography.footnote.copyWith(
                      color: colors.secondaryLabel,
                    ),
                  ),
                ),
              ],
            ),
          ],
          if (projectId.isNotEmpty) ...[
            const SizedBox(height: MlSpacing.lg),
            Row(
              children: [
                Expanded(
                  child: MlButton(
                    label: 'Xem tiến độ',
                    icon: Icons.timeline_rounded,
                    size: MlButtonSize.compact,
                    expand: true,
                    onPressed: () => onOpenProject(projectId),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: MlButton(
                    label: 'Liên hệ kỹ thuật',
                    icon: Icons.support_agent_rounded,
                    variant: MlButtonVariant.tonal,
                    size: MlButtonSize.compact,
                    expand: true,
                    onPressed: () => onOpenTechnician(projectId),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  double _estimateStageProgress(String stage) => switch (stage.toUpperCase()) {
    'HANDOVER' => 15,
    'INITIAL_SURVEY' => 30,
    'CONSTRUCTION_TO_OH' => 55,
    'INSTALLATION' => 80,
    'COMPLETED' => 100,
    _ => 20,
  };
}
