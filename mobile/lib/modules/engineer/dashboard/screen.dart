import 'package:flutter/material.dart';
import 'package:metalift_mobile/modules/engineer/dashboard/controller.dart';
import 'package:metalift_mobile/modules/shared/workspace_feature_screen.dart';

class EngineerDashboardScreen extends StatelessWidget {
  const EngineerDashboardScreen({required this.controller, super.key});
  final EngineerDashboardController controller;

  @override
  Widget build(BuildContext context) => RoleFeatureScreen(
    controller: controller,
    title: 'Công việc hôm nay',
    subtitle: 'Lịch, dự án và mốc cần xử lý.',
    screenId: 'E01',
    endpointKey: 'engineer.overview',
  );
}

/// Danh sách dự án thuộc phân công hiện tại của Kỹ thuật.
