import 'package:flutter/material.dart';
import 'package:metalift_mobile/modules/customer/dashboard/controller.dart';
import 'package:metalift_mobile/modules/shared/workspace_data.dart';
import 'package:metalift_mobile/modules/shared/workspace_feature_screen.dart';

class CustomerDashboardScreen extends StatelessWidget {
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
  Widget build(BuildContext context) => RoleFeatureScreen(
    controller: controller,
    title: 'Dự án của tôi',
    subtitle: 'Thông tin được giới hạn theo liên kết dự án của tài khoản.',
    screenId: 'G01',
    endpointKey: 'guest.projects',
    queryParameters: const {'page': 1, 'pageSize': 100},
    emptyTitle: 'Chưa có dự án liên kết',
    emptyMessage:
        'Hãy liên hệ Sale để hoàn tất liên kết tài khoản với dự án đã ký.',
    onOpenRecord: (row) {
      final id = WorkspaceData.idFrom(row, 'projectId');
      if (id.isNotEmpty) onOpenProject(id);
    },
    onSecondaryRecord: (row) {
      final id = WorkspaceData.idFrom(row, 'projectId');
      if (id.isNotEmpty) onOpenTechnician(id);
    },
    secondaryRecordLabel: 'Gọi / nhắn kỹ thuật',
  );
}

/// Tiến độ dự án chỉ đọc các mốc được Guest API cho phép.
