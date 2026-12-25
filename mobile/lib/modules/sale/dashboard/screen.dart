import 'package:flutter/material.dart';
import 'package:metalift_mobile/modules/sale/dashboard/controller.dart';
import 'package:metalift_mobile/modules/shared/workspace_feature_screen.dart';

class SaleDashboardScreen extends StatelessWidget {
  const SaleDashboardScreen({
    required this.controller,
    required this.onOpenHandover,
    super.key,
  });
  final SaleDashboardController controller;
  final VoidCallback onOpenHandover;

  @override
  Widget build(BuildContext context) => RoleFeatureScreen(
    controller: controller,
    title: 'Tổng quan Sale',
    subtitle: 'Khách hàng, lịch chăm sóc và bàn giao của bạn.',
    screenId: 'S01',
    endpointKey: 'sale.overview',
    footerWidgets: [
      const SizedBox(height: 12),
      OutlinedButton.icon(
        onPressed: onOpenHandover,
        icon: const Icon(Icons.outbox_outlined),
        label: const Text('Mở bàn giao dự án'),
      ),
    ],
  );
}

/// Danh sách Lead được giới hạn trong phạm vi tài khoản Sale hiện tại.
