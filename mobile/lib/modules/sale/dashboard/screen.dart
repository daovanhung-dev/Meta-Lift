import 'package:flutter/material.dart';
import 'package:metalift_mobile/modules/sale/dashboard/controller.dart';
import 'package:metalift_mobile/modules/shared/workspace_feature_screen.dart';

class SaleDashboardScreen extends StatelessWidget {
  const SaleDashboardScreen({required this.controller, super.key});
  final SaleDashboardController controller;

  @override
  Widget build(BuildContext context) => RoleFeatureScreen(
    controller: controller,
    title: 'Tổng quan Sale',
    subtitle: 'Khách hàng, lịch chăm sóc và bàn giao của bạn.',
    screenId: 'S01',
    endpointKey: 'sale.overview',
  );
}

/// Danh sách Lead được giới hạn trong phạm vi tài khoản Sale hiện tại.
