import 'package:flutter/material.dart';
import 'package:metalift_mobile/modules/engineer/maintenance_execution/controller.dart';
import 'package:metalift_mobile/modules/shared/workspace_feature_screen.dart';

/// Chi tiết lịch bảo trì; backend chưa có mutation ghi kết quả bảo trì.
class EngineerMaintenanceExecutionScreen extends StatelessWidget {
  const EngineerMaintenanceExecutionScreen({
    required this.controller,
    required this.scheduleId,
    super.key,
  });
  final EngineerMaintenanceExecutionController controller;
  final String scheduleId;

  @override
  Widget build(BuildContext context) => RoleFeatureScreen(
    controller: controller,
    title: 'Thực hiện bảo trì',
    subtitle: 'Lịch dịch vụ $scheduleId',
    screenId: 'E09',
    endpointKey: 'engineer.service.schedule.detail',
    pathParameters: {'serviceScheduleId': scheduleId},
    unavailableMessage: 'Backend hiện chỉ cung cấp đọc lịch bảo trì; chưa có endpoint check-in, checklist, kết quả hoặc xác nhận hoàn thành.',
  );
}
