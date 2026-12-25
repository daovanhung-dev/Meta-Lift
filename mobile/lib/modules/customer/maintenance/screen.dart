import 'package:flutter/material.dart';
import 'package:metalift_mobile/modules/customer/maintenance/controller.dart';
import 'package:metalift_mobile/modules/shared/workspace_data.dart';
import 'package:metalift_mobile/modules/shared/workspace_feature_screen.dart';

/// Danh sách công trình và lịch sử bảo trì thuộc tài khoản khách.
class CustomerMaintenanceScreen extends StatelessWidget {
  const CustomerMaintenanceScreen({
    required this.controller,
    this.projectId,
    required this.onOpenProject,
    super.key,
  });
  final CustomerMaintenanceController controller;
  final String? projectId;
  final ValueChanged<String> onOpenProject;

  @override
  Widget build(BuildContext context) => RoleFeatureScreen(
    controller: controller,
    title: 'Bảo trì',
    subtitle: 'Lịch hẹn, kỹ thuật phụ trách và kết quả đã ghi nhận.',
    screenId: 'G05',
    endpointKey: projectId == null ? 'guest.projects' : 'guest.maintenance',
    pathParameters: projectId == null ? const {} : {'projectId': projectId!},
    emptyMessage: 'Chưa có dữ liệu dự án được liên kết.',
    unavailableMessage: 'Chưa thể tải lịch sử bảo trì của công trình này.',
    onOpenRecord: projectId == null
        ? (row) {
            final id = WorkspaceData.idFrom(row, 'projectId');
            if (id.isNotEmpty) onOpenProject(id);
          }
        : null,
  );
}

/// Form đánh giá gắn chính xác với SiteVisit đã hoàn tất.
