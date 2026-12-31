import 'package:flutter/material.dart';
import 'package:metalift_mobile/design_system/design_system.dart';
import 'package:metalift_mobile/modules/engineer/projects/controller.dart';
import 'package:metalift_mobile/modules/shared/site_workflow_controller.dart';
import 'package:metalift_mobile/modules/shared/site_workflow_sites_panel.dart';
import 'package:metalift_mobile/modules/shared/workspace_data.dart';
import 'package:metalift_mobile/modules/shared/workspace_feature_screen.dart';

/// Danh sách công trình thuộc phân công hiện tại của Kỹ thuật viên.
class EngineerProjectListScreen extends StatelessWidget {
  const EngineerProjectListScreen({
    required this.controller,
    required this.siteWorkflow,
    required this.onOpenProject,
    required this.onOpenWorkflow,
    super.key,
  });

  final EngineerProjectsController controller;
  final SiteWorkflowController siteWorkflow;
  final ValueChanged<String> onOpenProject;
  final ValueChanged<Map<String, Object?>> onOpenWorkflow;

  @override
  Widget build(BuildContext context) => RoleFeatureScreen(
    controller: controller,
    title: 'Công trình',
    subtitle:
        'Các công trình và quy trình kỹ thuật QT-KT-01 bạn đang phụ trách.',
    screenId: 'E02',
    endpointKey: 'engineer.projects',
    queryParameters: const {'page': 1, 'pageSize': 100},
    searchEnabled: true,
    emptyTitle: 'Chưa có công trình được giao',
    emptyMessage:
        'Công trình sẽ hiển thị tại đây ngay khi Admin phân công cho bạn.',
    headerWidgets: [
      MySiteWorkflowPanel(controller: siteWorkflow, onOpenSite: onOpenWorkflow),
      const SizedBox(height: MlSpacing.md),
    ],
    onOpenRecord: (row) {
      final id = WorkspaceData.idFrom(row, 'projectId');
      if (id.isNotEmpty) onOpenProject(id);
    },
  );
}

/// Chọn công trình được giao trước khi mở kế hoạch lắp đặt.
class EngineerInstallationPickerScreen extends StatelessWidget {
  const EngineerInstallationPickerScreen({
    required this.controller,
    required this.onOpenProject,
    super.key,
  });

  final EngineerProjectsController controller;
  final ValueChanged<String> onOpenProject;

  @override
  Widget build(BuildContext context) => RoleFeatureScreen(
    controller: controller,
    title: 'Lắp đặt',
    subtitle: 'Chọn công trình để theo dõi tiến độ và checklist lắp đặt.',
    screenId: 'E02',
    endpointKey: 'engineer.projects',
    queryParameters: const {'page': 1, 'pageSize': 100},
    searchEnabled: true,
    emptyTitle: 'Chưa có công trình lắp đặt',
    emptyMessage: 'Các công trình sẵn sàng theo dõi checklist lắp đặt sẽ xuất hiện tại đây.',
    onOpenRecord: (row) {
      final id = WorkspaceData.idFrom(row, 'projectId');
      if (id.isNotEmpty) onOpenProject(id);
    },
  );
}

/// Chi tiết công trình kỹ thuật kèm thanh hành động Liquid Glass nổi (Khảo sát / Lắp đặt).
class EngineerProjectDetailScreen extends StatelessWidget {
  const EngineerProjectDetailScreen({
    required this.controller,
    required this.projectId,
    required this.onSchedule,
    required this.onInstallation,
    required this.siteWorkflow,
    required this.onOpenWorkflow,
    super.key,
  });

  final EngineerProjectsController controller;
  final String projectId;
  final VoidCallback onSchedule;
  final VoidCallback onInstallation;
  final SiteWorkflowController siteWorkflow;
  final ValueChanged<Map<String, Object?>> onOpenWorkflow;

  @override
  Widget build(BuildContext context) => RoleFeatureScreen(
    controller: controller,
    title: 'Chi tiết công trình',
    subtitle: 'Theo dõi hồ sơ kỹ thuật, lịch khảo sát và tiến độ lắp đặt.',
    screenId: 'E03',
    endpointKey: 'engineer.project.detail',
    pathParameters: {'projectId': projectId},
    headerWidgets: [
      SiteWorkflowSitesPanel(
        controller: siteWorkflow,
        projectId: projectId,
        onOpenSite: onOpenWorkflow,
      ),
      const SizedBox(height: MlSpacing.md),
    ],
    stickyFooter: Row(
      children: [
        Expanded(
          child: MlButton(
            label: 'Lên lịch khảo sát',
            icon: Icons.calendar_month_outlined,
            variant: MlButtonVariant.secondary,
            size: MlButtonSize.compact,
            onPressed: onSchedule,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: MlButton(
            label: 'Lắp đặt',
            icon: Icons.checklist_rtl_rounded,
            size: MlButtonSize.compact,
            onPressed: onInstallation,
          ),
        ),
      ],
    ),
  );
}
