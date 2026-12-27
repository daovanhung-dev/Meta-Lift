import 'package:flutter/material.dart';
import 'package:metalift_mobile/modules/engineer/projects/controller.dart';
import 'package:metalift_mobile/modules/shared/site_workflow_controller.dart';
import 'package:metalift_mobile/modules/shared/site_workflow_sites_panel.dart';
import 'package:metalift_mobile/modules/shared/workspace_data.dart';
import 'package:metalift_mobile/modules/shared/workspace_feature_screen.dart';

/// Danh sách dự án thuộc phân công hiện tại của Kỹ thuật.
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
    subtitle: 'Dự án trong phạm vi phân công của bạn.',
    screenId: 'E02',
    endpointKey: 'engineer.projects',
    queryParameters: const {'page': 1, 'pageSize': 100},
    searchEnabled: true,
    headerWidgets: [
      MySiteWorkflowPanel(controller: siteWorkflow, onOpenSite: onOpenWorkflow),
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
    subtitle: 'Chọn công trình để xem tiến độ và checklist lắp đặt.',
    screenId: 'E02',
    endpointKey: 'engineer.projects',
    queryParameters: const {'page': 1, 'pageSize': 100},
    searchEnabled: true,
    onOpenRecord: (row) {
      final id = WorkspaceData.idFrom(row, 'projectId');
      if (id.isNotEmpty) onOpenProject(id);
    },
  );
}

/// Chi tiết dự án kỹ thuật, cùng hành động đến lịch/lắp đặt.

/// Chi tiết dự án kỹ thuật, cùng hành động đến lịch/lắp đặt.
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
    subtitle: projectId,
    screenId: 'E03',
    endpointKey: 'engineer.project.detail',
    pathParameters: {'projectId': projectId},
    headerWidgets: [
      SiteWorkflowSitesPanel(
        controller: siteWorkflow,
        projectId: projectId,
        onOpenSite: onOpenWorkflow,
      ),
    ],
    stickyFooter: SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 12),
        child: Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: onSchedule,
                icon: const Icon(Icons.calendar_month_outlined),
                label: const Text('Lên lịch khảo sát'),
              ),
            ),
            const SizedBox(width: 9),
            Expanded(
              child: FilledButton.icon(
                onPressed: onInstallation,
                icon: const Icon(Icons.checklist_rtl_rounded),
                label: const Text('Lắp đặt'),
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFF18181A),
                  foregroundColor: Colors.white,
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

/// Check-in theo lịch khảo sát và xác minh GPS từ vị trí thiết bị.
