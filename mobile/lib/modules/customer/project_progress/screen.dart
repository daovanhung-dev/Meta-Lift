import 'package:flutter/material.dart';
import 'package:metalift_mobile/modules/customer/project_progress/controller.dart';
import 'package:metalift_mobile/modules/shared/workspace_data.dart';
import 'package:metalift_mobile/modules/shared/workspace_feature_screen.dart';

/// Tiến độ dự án chỉ đọc các mốc được Guest API cho phép.
class CustomerProjectProgressScreen extends StatelessWidget {
  const CustomerProjectProgressScreen({
    required this.controller,
    this.projectId,
    required this.onOpenProject,
    required this.onOpenFeedback,
    super.key,
  });
  final CustomerProjectProgressController controller;
  final String? projectId;
  final ValueChanged<String> onOpenProject;
  final ValueChanged<String> onOpenFeedback;

  @override
  Widget build(BuildContext context) => RoleFeatureScreen(
    controller: controller,
    title: 'Tiến độ dự án',
    screenId: 'G02',
    endpointKey: projectId == null
        ? 'guest.projects'
        : 'guest.project.progress',
    pathParameters: projectId == null ? const {} : {'projectId': projectId!},
    queryParameters: const {'page': 1, 'pageSize': 100},
    emptyTitle: projectId == null ? 'Chọn dự án' : 'Chưa có mốc tiến độ',
    emptyMessage: projectId == null
        ? 'Chọn một dự án được liên kết để xem tiến độ.'
        : 'Chưa có cập nhật tiến độ được chia sẻ cho khách hàng.',
    onOpenRecord: projectId == null
        ? (row) {
            final id = WorkspaceData.idFrom(row, 'projectId');
            if (id.isNotEmpty) onOpenProject(id);
          }
        : (row) {
            final siteVisitId = WorkspaceData.idFrom(row, 'siteVisitId');
            final feedbackStatus = WorkspaceData.firstValue(row, const [
              'feedbackStatus',
            ]);
            if (siteVisitId.isNotEmpty &&
                feedbackStatus.toUpperCase() != 'SUBMITTED') {
              onOpenFeedback(siteVisitId);
            }
          },
  );
}

/// Thông tin kỹ thuật hiện hành lấy từ assignment ACTIVE.
