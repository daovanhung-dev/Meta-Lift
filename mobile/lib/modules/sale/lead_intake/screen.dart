import 'package:flutter/material.dart';
import 'package:metalift_mobile/modules/sale/lead_intake/controller.dart';
import 'package:metalift_mobile/modules/shared/workspace_feature_screen.dart';

/// Form tiếp nhận khách hàng tiềm năng mới theo chuẩn Apple Liquid Glass.
class SaleCreateLeadScreen extends StatelessWidget {
  /// Tạo màn hình tiếp nhận khách hàng mới.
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
    subtitle: 'Hồ sơ sẽ được gắn trực tiếp cho tài khoản Sale đang đăng nhập.',
    screenId: 'S07',
    stickyAction: true,
    onActionCompleted: onCreated,
    action: const WorkspaceFormAction(
      label: 'Lưu khách hàng',
      endpointKey: 'sale.lead.create',
      icon: Icons.person_add_alt_1_rounded,
      notice: 'Hệ thống tự động kiểm tra trùng số điện thoại khi lưu hồ sơ.',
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
