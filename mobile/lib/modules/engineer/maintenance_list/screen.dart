import 'package:flutter/material.dart';
import 'package:metalift_mobile/modules/engineer/maintenance_list/controller.dart';
import 'package:metalift_mobile/modules/shared/workspace_data.dart';
import 'package:metalift_mobile/modules/shared/workspace_feature_screen.dart';

/// Danh sách dịch vụ bảo trì do API Engineer trả về.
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
    subtitle: 'Lịch dịch vụ được giao cho Kỹ thuật hiện tại.',
    screenId: 'E06',
    endpointKey: 'engineer.service.schedules',
    queryParameters: const {'page': 1, 'pageSize': 100},
    searchEnabled: true,
    onOpenRecord: (row) {
      final id = WorkspaceData.idFrom(row, 'serviceScheduleId');
      if (id.isNotEmpty) onOpenTask(id);
    },
  );
}

/// Lên lịch khảo sát theo API và các trường nghiệp vụ được hỗ trợ.
