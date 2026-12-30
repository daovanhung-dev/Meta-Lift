import 'package:flutter/material.dart';
import 'package:metalift_mobile/modules/sale/lead_intake/controller.dart';
import 'package:metalift_mobile/modules/shared/workspace_feature_screen.dart';

/// Form tạo Lead theo đúng body POST /sale/leads.
class SaleCreateLeadScreen extends StatelessWidget {
  const SaleCreateLeadScreen({
    required this.controller,
    required this.onCreated,
    super.key,
  });
  final SaleLeadIntakeController controller;
  final VoidCallback onCreated;

  @override
  Widget build(BuildContext context) => RoleFeatureScreen(
    controller: controller,
    title: 'Tiếp nhận khách mới',
    subtitle: 'Hồ sơ sẽ được gắn với tài khoản Sale đang đăng nhập.',
    screenId: 'S07',
    stickyAction: true,
    onActionCompleted: onCreated,
    action: const WorkspaceFormAction(
      label: 'Lưu khách hàng',
      endpointKey: 'sale.lead.create',
      icon: Icons.person_add_alt_1_rounded,
      notice: 'Backend kiểm tra trùng số điện thoại khi lưu. Nguồn Lead và lịch chăm sóc tự động chưa được tích hợp.',
      fields: [
        WorkspaceFormField(
          keyName: 'fullName',
          label: 'Họ và tên',
          required: true,
          section: 'Thông tin khách hàng',
        ),
        WorkspaceFormField(
          keyName: 'phone',
          label: 'Số điện thoại',
          required: true,
          keyboardType: TextInputType.phone,
          section: 'Thông tin khách hàng',
        ),
        WorkspaceFormField(
          keyName: 'age',
          label: 'Tuổi',
          required: true,
          keyboardType: TextInputType.number,
          section: 'Thông tin khách hàng',
        ),
        WorkspaceFormField(
          keyName: 'address',
          label: 'Địa chỉ công trình',
          required: true,
          section: 'Nhu cầu và công trình',
        ),
        WorkspaceFormField(
          keyName: 'objective',
          label: 'Nhu cầu và mục tiêu',
          required: true,
          multiline: true,
          section: 'Nhu cầu và công trình',
        ),
        WorkspaceFormField(
          keyName: 'initialPotential',
          label: 'Mức tiềm năng ban đầu',
          required: true,
          initialValue: 'UNKNOWN',
          section: 'Nhu cầu và công trình',
          options: [
            ('HOT', 'Rất tiềm năng'),
            ('WARM', 'Tiềm năng cao'),
            ('COOL', 'Đang cân nhắc'),
            ('COLD', 'Tiềm năng thấp'),
            ('UNKNOWN', 'Chưa đánh giá'),
            ('NOT_INTERESTED', 'Chưa quan tâm'),
          ],
        ),
      ],
    ),
  );
}

/// CRM detail theo leadId và có các lối vào Shared call/chat/analysis.
