import 'package:flutter/material.dart';
import 'package:metalift_mobile/modules/customer/maintenance/controller.dart';
import 'package:metalift_mobile/modules/shared/workspace_data.dart';
import 'package:metalift_mobile/modules/shared/workspace_feature_screen.dart';

/// Danh sách bảo trì khách hàng có quyền đọc; chưa có endpoint bảo trì Guest.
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
    subtitle: 'Thông tin hiển thị theo phạm vi API Khách hàng.',
    screenId: 'G05',
    endpointKey: projectId == null ? 'guest.projects' : 'guest.project.detail',
    pathParameters: projectId == null ? const {} : {'projectId': projectId!},
    emptyMessage: 'Chưa có dữ liệu dự án được liên kết.',
    unavailableMessage: 'Guest API hiện chưa cung cấp lịch sử, xác nhận đổi lịch hoặc báo cáo sự cố bảo trì.',
    onOpenRecord: projectId == null
        ? (row) {
            final id = WorkspaceData.idFrom(row, 'projectId');
            if (id.isNotEmpty) onOpenProject(id);
          }
        : null,
  );
}

/// Form đánh giá gắn chính xác với SiteVisit đã hoàn tất.
