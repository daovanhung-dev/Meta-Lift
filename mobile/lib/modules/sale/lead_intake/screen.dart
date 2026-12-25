import 'package:flutter/material.dart';
import 'package:metalift_mobile/modules/sale/lead_intake/controller.dart';
import 'package:metalift_mobile/modules/shared/workspace_feature_screen.dart';

/// Form tạo Lead theo đúng body POST /sale/leads.
class SaleCreateLeadScreen extends StatelessWidget {
  const SaleCreateLeadScreen({required this.controller, super.key});
  final SaleLeadIntakeController controller;

  @override
  Widget build(BuildContext context) => RoleFeatureScreen(
    controller: controller,
    title: 'Tiếp nhận khách mới',
    subtitle: 'Hồ sơ sẽ được gắn với tài khoản Sale đang đăng nhập.',
    screenId: 'S07',
    unavailableMessage: 'Lead API chưa nhận nguồn data, lịch chăm sóc hoặc endpoint kiểm tra trùng. Backend tự kiểm tra trùng số điện thoại khi lưu.',
    action: const WorkspaceFormAction(
      label: 'Lưu khách hàng',
      endpointKey: 'sale.lead.create',
      icon: Icons.person_add_alt_1_rounded,
      fields: [
        WorkspaceFormField(
          keyName: 'fullName',
          label: 'Họ và tên',
          required: true,
        ),
        WorkspaceFormField(
          keyName: 'phone',
          label: 'Số điện thoại',
          required: true,
          keyboardType: TextInputType.phone,
        ),
        WorkspaceFormField(
          keyName: 'age',
          label: 'Tuổi',
          keyboardType: TextInputType.number,
        ),
        WorkspaceFormField(keyName: 'address', label: 'Địa chỉ công trình'),
        WorkspaceFormField(
          keyName: 'objective',
          label: 'Nhu cầu và mục tiêu',
          required: true,
          multiline: true,
        ),
        WorkspaceFormField(
          keyName: 'initialPotential',
          label: 'Tiềm năng ban đầu',
          required: true,
          initialValue: 'UNKNOWN',
        ),
      ],
    ),
  );
}

/// CRM detail theo leadId và có các lối vào Shared call/chat/analysis.
