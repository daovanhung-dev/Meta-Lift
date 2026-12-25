import 'package:flutter/material.dart';
import 'package:metalift_mobile/modules/sale/performance/controller.dart';
import 'package:metalift_mobile/modules/shared/workspace_feature_screen.dart';

/// Hiệu suất Sale hiển thị báo cáo tổng hợp thực tế và đánh giá chăm sóc.
class SalePerformanceScreen extends StatelessWidget {
  const SalePerformanceScreen({required this.controller, super.key});
  final SalePerformanceController controller;

  @override
  Widget build(BuildContext context) => RoleFeatureScreen(
    controller: controller,
    title: 'Hiệu suất',
    subtitle: 'Số liệu và đánh giá chăm sóc do máy chủ ghi nhận.',
    screenId: 'S04',
    endpointKey: 'sale.overview',
    unavailableMessage:
        'API hiện chưa trả số cuộc gọi, tỷ lệ chuyển đổi hoặc điểm KPI tổng hợp. '
        'Màn hình chỉ hiển thị các số liệu thực sự có trong phản hồi.',
  );
}

/// Xác nhận ký chỉ chạy khi người dùng cung cấp dữ liệu API yêu cầu.
