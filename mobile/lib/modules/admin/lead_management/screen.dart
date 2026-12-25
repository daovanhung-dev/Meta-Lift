import 'package:flutter/material.dart';
import 'package:metalift_mobile/modules/admin/lead_management/controller.dart';
import 'package:metalift_mobile/modules/shared/role_feature_screens.dart';

/// A09 đọc data Lead Admin; chuyển/phân công chỉ bật khi API hỗ trợ.
class AdminLeadManagementScreen extends StatelessWidget {
  const AdminLeadManagementScreen({required this.controller, super.key});

  final AdminLeadManagementController controller;

  @override
  Widget build(BuildContext context) => RoleFeatureScreen(
    controller: controller,
    title: 'Quản lý data khách hàng',
    subtitle: 'Danh sách Lead trong phạm vi Admin.',
    screenId: 'A09',
    endpointKey: 'admin.leads',
    queryParameters: const {'page': 1, 'pageSize': 100},
    searchEnabled: true,
    unavailableMessage: 'Backend hiện chỉ hỗ trợ đọc Lead, chi tiết, hội thoại và follow-up. Chưa có API tạo Lead Admin, phân phối hoặc chuyển giao Sale.',
    emptyMessage: 'Chưa có Lead trong phạm vi truy vấn.',
  );
}
