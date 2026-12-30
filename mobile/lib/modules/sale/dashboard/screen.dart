import 'package:flutter/material.dart';
import 'package:metalift_mobile/modules/sale/dashboard/controller.dart';
import 'package:metalift_mobile/modules/shared/workspace_feature_screen.dart';

class SaleDashboardScreen extends StatefulWidget {
  const SaleDashboardScreen({
    required this.controller,
    required this.onOpenHandover,
    super.key,
  });
  final SaleDashboardController controller;
  final VoidCallback onOpenHandover;

  @override
  State<SaleDashboardScreen> createState() => SaleDashboardScreenState();
}

/// Nối dashboard Sale với lần chọn lại tab Tổng quan.
class SaleDashboardScreenState extends State<SaleDashboardScreen> {
  int _refreshRevision = 0;

  /// Báo màn API tải lại dữ liệu sau khi dashboard được chọn lại.
  void refresh() {
    setState(() => _refreshRevision++);
  }

  @override
  Widget build(BuildContext context) => RoleFeatureScreen(
    controller: widget.controller,
    title: 'Tổng quan Sale',
    subtitle: 'Khách hàng, lịch chăm sóc và bàn giao của bạn.',
    screenId: 'S01',
    endpointKey: 'sale.overview',
    refreshRevision: _refreshRevision,
    footerWidgets: [
      const SizedBox(height: 12),
      OutlinedButton.icon(
        onPressed: widget.onOpenHandover,
        icon: const Icon(Icons.outbox_outlined),
        label: const Text('Mở bàn giao dự án'),
      ),
    ],
  );
}

/// Danh sách Lead được giới hạn trong phạm vi tài khoản Sale hiện tại.
