import 'package:flutter/material.dart';
import 'package:metalift_mobile/modules/sale/customers/controller.dart';
import 'package:metalift_mobile/modules/shared/workspace_data.dart';
import 'package:metalift_mobile/modules/shared/workspace_feature_screen.dart';

/// Danh sách Lead được giới hạn trong phạm vi tài khoản Sale hiện tại.
class SaleCustomerListScreen extends StatelessWidget {
  const SaleCustomerListScreen({
    required this.controller,
    required this.onCreateLead,
    required this.onOpenLead,
    super.key,
  });
  final SaleCustomersController controller;
  final VoidCallback onCreateLead;
  final ValueChanged<String> onOpenLead;

  @override
  Widget build(BuildContext context) => RoleFeatureScreen(
    controller: controller,
    title: 'Khách hàng',
    subtitle: 'Lead được giao cho tài khoản Sale hiện tại.',
    screenId: 'S02',
    endpointKey: 'sale.leads',
    queryParameters: const {'page': 1, 'pageSize': 100},
    searchEnabled: true,
    footerWidgets: [
      const SizedBox(height: 14),
      OutlinedButton.icon(
        onPressed: onCreateLead,
        icon: const Icon(Icons.person_add_alt_1_rounded),
        label: const Text('Tiếp nhận khách hàng mới'),
      ),
    ],
    onOpenRecord: (row) {
      final id = WorkspaceData.idFrom(row, 'leadId');
      if (id.isNotEmpty) onOpenLead(id);
    },
  );
}

/// Quản lý yêu cầu hợp đồng và trạng thái ký do API Sale trả về.
