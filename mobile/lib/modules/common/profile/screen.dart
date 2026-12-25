import 'package:flutter/material.dart';
import 'package:metalift_mobile/modules/common/profile/controller.dart';
import 'package:metalift_mobile/modules/shared/workspace_feature_screen.dart';

class CommonProfileScreen extends StatelessWidget {
  const CommonProfileScreen({
    required this.controller,
    required this.endpointKey,
    required this.onLogout,
    super.key,
  });
  final CommonProfileController controller;
  final String endpointKey;
  final VoidCallback onLogout;

  @override
  Widget build(BuildContext context) => RoleFeatureScreen(
    controller: controller,
    title: 'Hồ sơ cá nhân',
    subtitle: 'Thông tin phiên đã được backend xác thực.',
    screenId: 'C03',
    endpointKey: endpointKey,
    unavailableMessage: 'API hiện chưa hỗ trợ cập nhật hồ sơ, đổi mật khẩu hoặc tùy chỉnh thông báo.',
    onLogout: onLogout,
  );
}

/// C02 gửi mã kích hoạt OTP và xác minh qua Guest registration API.
