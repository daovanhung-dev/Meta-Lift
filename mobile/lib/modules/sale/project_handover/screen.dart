import 'package:flutter/material.dart';
import 'package:metalift_mobile/modules/sale/project_handover/controller.dart';
import 'package:metalift_mobile/modules/shared/workspace_data.dart';
import 'package:metalift_mobile/modules/shared/workspace_feature_screen.dart';

/// Bàn giao dự án dùng danh sách và yêu cầu bàn giao có thật.
class SaleProjectHandoverScreen extends StatelessWidget {
  const SaleProjectHandoverScreen({
    required this.controller,
    required this.onOpenRequest,
    required this.onLinkCustomer,
    super.key,
  });
  final SaleProjectHandoverController controller;
  final ValueChanged<String> onOpenRequest;
  final VoidCallback onLinkCustomer;

  @override
  Widget build(BuildContext context) => RoleFeatureScreen(
    controller: controller,
    title: 'Bàn giao dự án',
    subtitle: 'Theo dõi project và yêu cầu đã gửi Admin.',
    screenId: 'S06',
    endpointKey: 'sale.project.requests',
    queryParameters: const {'page': 1, 'pageSize': 100},
    onOpenRecord: (row) {
      final id = WorkspaceData.idFrom(row, 'requestId');
      if (id.isNotEmpty) onOpenRequest(id);
    },
    action: WorkspaceFormAction(
      label: 'Gửi yêu cầu bàn giao',
      endpointKey: 'sale.project.request.create',
      icon: Icons.outbox_outlined,
      fields: const [
        WorkspaceFormField(
          keyName: 'projectId',
          label: 'Mã dự án',
          required: true,
          autocorrect: false,
          enableSuggestions: false,
        ),
        WorkspaceFormField(
          keyName: 'fullName',
          label: 'Họ tên chủ nhà',
          required: true,
        ),
        WorkspaceFormField(
          keyName: 'phone',
          label: 'Số điện thoại',
          required: true,
          keyboardType: TextInputType.phone,
        ),
        WorkspaceFormField(
          keyName: 'address',
          label: 'Địa chỉ công trình',
          required: true,
        ),
        WorkspaceFormField(
          keyName: 'age',
          label: 'Tuổi chủ nhà',
          keyboardType: TextInputType.number,
        ),
        WorkspaceFormField(keyName: 'nationalId', label: 'CCCD'),
        WorkspaceFormField(keyName: 'serviceName', label: 'Loại thang'),
        WorkspaceFormField(keyName: 'notes', label: 'Ghi chú', multiline: true),
      ],
      mapValues: (values) => {
        'projectId': values['projectId'],
        'ownerDetails': {
          for (final key in const [
            'fullName',
            'phone',
            'address',
            'age',
            'nationalId',
            'serviceName',
            'notes',
          ])
            if (values[key] != null) key: values[key],
        },
      },
      notice: 'Tài khoản khách phải được xác minh và liên kết trước khi backend chấp nhận bàn giao.',
    ),
    footerWidgets: [
      const SizedBox(height: 10),
      OutlinedButton.icon(
        onPressed: onLinkCustomer,
        icon: const Icon(Icons.link_rounded),
        label: const Text('Liên kết tài khoản khách hàng'),
      ),
    ],
  );
}

/// Màn con S06 liên kết tài khoản Customer đã xác minh với Project.

/// Màn con S06 liên kết tài khoản Customer đã xác minh với Project.
class SaleCustomerLinkScreen extends StatelessWidget {
  /// Tạo form link account và project theo API Sale.
  const SaleCustomerLinkScreen({required this.controller, super.key});

  final SaleProjectHandoverController controller;

  @override
  Widget build(BuildContext context) => RoleFeatureScreen(
    controller: controller,
    title: 'Liên kết tài khoản khách',
    subtitle: 'Customer phải hoạt động, xác minh điện thoại và khớp Lead.',
    screenId: 'S06',
    endpointKey: 'sale.projects',
    queryParameters: const {'page': 1, 'pageSize': 100},
    searchEnabled: true,
    action: const WorkspaceFormAction(
      label: 'Liên kết Customer với Project',
      endpointKey: 'sale.customer.link',
      fields: [
        WorkspaceFormField(
          keyName: 'projectId',
          label: 'Mã dự án',
          required: true,
          autocorrect: false,
          enableSuggestions: false,
        ),
        WorkspaceFormField(
          keyName: 'customerAccountId',
          label: 'Mã tài khoản Customer',
          required: true,
          autocorrect: false,
          enableSuggestions: false,
        ),
      ],
      pathParameterFields: {'projectId': 'projectId'},
      notice: 'Lấy mã account sau khi khách đăng ký và xác minh. Backend kiểm tra quyền sở hữu và số điện thoại.',
    ),
  );
}

/// Chi tiết yêu cầu bàn giao và kỹ thuật đang được phân công.

/// Chi tiết yêu cầu bàn giao và kỹ thuật đang được phân công.
class SaleProjectRequestDetailScreen extends StatelessWidget {
  /// Tạo màn đọc ProjectRequest trong phạm vi Sale hiện tại.
  const SaleProjectRequestDetailScreen({
    required this.controller,
    required this.requestId,
    super.key,
  });

  final SaleProjectHandoverController controller;
  final String requestId;

  @override
  Widget build(BuildContext context) => RoleFeatureScreen(
    controller: controller,
    title: 'Theo dõi phân công kỹ thuật',
    subtitle: 'Yêu cầu bàn giao $requestId',
    screenId: 'S06',
    endpointKey: 'sale.project.request.detail',
    pathParameters: {'requestId': requestId},
    unavailableMessage:
        'Trạng thái phân công và kết nối kỹ thuật do backend cập nhật.',
  );
}

/// Form tạo Lead theo đúng body POST /sale/leads.
