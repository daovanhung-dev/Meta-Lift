import 'package:flutter/material.dart';
import 'package:metalift_mobile/modules/sale/customers/controller.dart';
import 'package:metalift_mobile/modules/shared/workspace_data.dart';
import 'package:metalift_mobile/modules/shared/workspace_feature_screen.dart';

/// Danh sách Lead được giới hạn trong phạm vi tài khoản Sale hiện tại.
class SaleCustomerListScreen extends StatefulWidget {
  const SaleCustomerListScreen({
    required this.controller,
    required this.onCreateLead,
    required this.onOpenLead,
    super.key,
  });
  final SaleCustomersController controller;
  final Future<bool?> Function() onCreateLead;
  final ValueChanged<String> onOpenLead;

  /// Tạo state để tải lại Lead sau khi form con lưu thành công.
  @override
  State<SaleCustomerListScreen> createState() => _SaleCustomerListScreenState();
}

/// Đồng bộ danh sách sau khi người dùng tạo Lead từ route con.
class _SaleCustomerListScreenState extends State<SaleCustomerListScreen> {
  int _refreshRevision = 0;

  /// Chờ route tạo Lead đóng rồi chỉ tải lại danh sách khi lưu thành công.
  Future<void> _createLead() async {
    final created = await widget.onCreateLead();
    if (created == true && mounted) {
      setState(() => _refreshRevision++);
    }
  }

  /// Hiển thị danh sách API và gắn bộ điều khiển refresh sau khi tạo Lead.
  @override
  Widget build(BuildContext context) => RoleFeatureScreen(
    controller: widget.controller,
    title: 'Khách hàng',
    subtitle: 'Lead được giao cho tài khoản Sale hiện tại.',
    screenId: 'S02',
    endpointKey: 'sale.leads',
    queryParameters: const {'page': 1, 'pageSize': 100},
    refreshRevision: _refreshRevision,
    searchEnabled: true,
    footerWidgets: [
      const SizedBox(height: 14),
      OutlinedButton.icon(
        onPressed: _createLead,
        icon: const Icon(Icons.person_add_alt_1_rounded),
        label: const Text('Tiếp nhận khách hàng mới'),
      ),
    ],
    onOpenRecord: (row) {
      final id = WorkspaceData.idFrom(row, 'leadId');
      if (id.isNotEmpty) widget.onOpenLead(id);
    },
  );
}

/// Quản lý yêu cầu hợp đồng và trạng thái ký do API Sale trả về.
