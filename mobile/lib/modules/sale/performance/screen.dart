import 'package:flutter/material.dart';
import 'package:metalift_mobile/modules/sale/performance/controller.dart';
import 'package:metalift_mobile/modules/shared/workspace_feature_screen.dart';

/// Hiệu suất Sale hiển thị số liệu thực tế và điểm đánh giá chăm sóc.
class SalePerformanceScreen extends StatelessWidget {
  const SalePerformanceScreen({required this.controller, super.key});

  final SalePerformanceController controller;

  @override
  Widget build(BuildContext context) => RoleFeatureScreen(
    controller: controller,
    title: 'Hiệu suất',
    subtitle: 'Tổng hợp số liệu chăm sóc khách hàng và hồ sơ bán hàng của bạn.',
    screenId: 'S04',
    endpointKey: 'sale.overview',
  );
}
