import 'package:flutter/material.dart';
import 'package:metalift_mobile/modules/engineer/maintenance_list/controller.dart';
import 'package:metalift_mobile/modules/shared/workspace_data.dart';
import 'package:metalift_mobile/modules/shared/workspace_feature_screen.dart';

/// Danh sách lịch bảo trì định kỳ được giao cho Kỹ thuật viên.
class EngineerMaintenanceListScreen extends StatelessWidget {
  const EngineerMaintenanceListScreen({
    required this.controller,
    required this.onOpenTask,
    super.key,
  });

  final EngineerMaintenanceListController controller;
  final ValueChanged<String> onOpenTask;

  @override
  Widget build(BuildContext context) => RoleFeatureScreen(
    controller: controller,
    title: 'Lịch bảo trì',
    subtitle: 'Các lượt bảo trì định kỳ BM-11 được giao cho bạn.',
    screenId: 'E06',
    endpointKey: 'engineer.service.schedules',
    queryParameters: const {'page': 1, 'pageSize': 100},
    searchEnabled: true,
    emptyTitle: 'Chưa có lịch bảo trì',
    emptyMessage:
        'Các lượt bảo trì định kỳ được giao sẽ hiển thị tại đây kèm nhắc lịch.',
    onOpenRecord: (row) {
      final id = WorkspaceData.idFrom(row, 'serviceScheduleId');
      if (id.isNotEmpty) onOpenTask(id);
    },
  );
}
