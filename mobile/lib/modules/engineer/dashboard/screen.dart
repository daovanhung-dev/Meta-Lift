import 'package:flutter/material.dart';
import 'package:metalift_mobile/modules/engineer/dashboard/controller.dart';
import 'package:metalift_mobile/modules/shared/workspace_data.dart';
import 'package:metalift_mobile/modules/shared/workspace_feature_screen.dart';

class EngineerDashboardScreen extends StatelessWidget {
  const EngineerDashboardScreen({
    required this.controller,
    this.onOpenVisit,
    this.onCheckIn,
    super.key,
  });
  final EngineerDashboardController controller;
  final ValueChanged<String>? onOpenVisit;
  final ValueChanged<String>? onCheckIn;

  @override
  Widget build(BuildContext context) => RoleFeatureScreen(
    controller: controller,
    title: 'Công việc hôm nay',
    subtitle: 'Lịch, dự án và mốc cần xử lý.',
    screenId: 'E01',
    endpointKey: 'engineer.overview',
    onOpenRecord: onOpenVisit == null
        ? null
        : (row) {
            final id = WorkspaceData.idFrom(row, 'scheduleId');
            if (id.isNotEmpty) onOpenVisit!(id);
          },
    onSecondaryRecord: onCheckIn == null
        ? null
        : (row) {
            final id = WorkspaceData.idFrom(row, 'scheduleId');
            if (id.isNotEmpty) onCheckIn!(id);
          },
    secondaryRecordLabel: 'Check-in GPS',
  );
}

/// Danh sách dự án thuộc phân công hiện tại của Kỹ thuật.
