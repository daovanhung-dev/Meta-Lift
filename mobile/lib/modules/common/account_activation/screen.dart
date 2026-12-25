import 'dart:async';

import 'package:flutter/material.dart';
import 'package:metalift_mobile/modules/common/account_activation/controller.dart';
import 'package:metalift_mobile/modules/shared/meta_lift_components.dart';
import 'package:metalift_mobile/modules/shared/role_workspace_controller.dart';
import 'package:metalift_mobile/modules/shared/workspace_data.dart';
import 'package:metalift_mobile/modules/shared/workspace_feature_screen.dart';

/// C02 gửi mã kích hoạt OTP và xác minh qua Guest registration API.
class AccountActivationScreen extends StatefulWidget {
  const AccountActivationScreen({
    required this.controller,
    required this.onActivated,
    super.key,
  });
  final CommonAccountActivationController controller;
  final VoidCallback onActivated;

  @override
  State<AccountActivationScreen> createState() =>
      _AccountActivationScreenState();
}

class _AccountActivationScreenState extends State<AccountActivationScreen> {
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _password = TextEditingController();
  final _code = TextEditingController();
  String? _registrationId;
  String? _message;
  bool _busy = false;

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _password.dispose();
    _code.dispose();
    super.dispose();
  }

  Future<void> _start() async {
    if (_name.text.trim().isEmpty ||
        _phone.text.trim().isEmpty ||
        _password.text.isEmpty) {
      setState(() => _message = 'Nhập họ tên, số điện thoại và mật khẩu.');
      return;
    }
    setState(() => _busy = true);
    try {
      final result = await widget.controller.submit(
        'guest.registration.create',
        data: {
          'fullName': _name.text.trim(),
          'phone': _phone.text.trim(),
          'password': _password.text,
        },
      );
      final map = WorkspaceData.asMap(result);
      final id = WorkspaceData.firstValue(map, const ['registrationId']);
      if (id.isEmpty) {
        throw const WorkspaceApiException('Thiếu registrationId.');
      }
      if (mounted) {
        setState(() {
          _registrationId = id;
          _message = 'Yêu cầu OTP đã được ghi vào SMS outbox. Chưa xác nhận SMS đã gửi.';
        });
      }
    } catch (error) {
      if (mounted) setState(() => _message = error.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _verify() async {
    final id = _registrationId;
    if (id == null || _code.text.trim().isEmpty) {
      setState(() => _message = 'Nhập mã OTP đã nhận.');
      return;
    }
    setState(() => _busy = true);
    try {
      await widget.controller.submit(
        'guest.registration.verify',
        pathParameters: {'registrationId': id},
        data: {'code': _code.text.trim()},
      );
      if (mounted) {
        setState(
          () => _message = 'Số điện thoại đã xác minh. Hãy đăng nhập bằng thông tin vừa tạo.',
        );
        widget.onActivated();
      }
    } catch (error) {
      if (mounted) setState(() => _message = error.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => MetaLiftPage(
    title: 'Kích hoạt tài khoản',
    subtitle: 'Tạo tài khoản Khách hàng và xác minh số điện thoại.',
    children: [
      const WorkspaceHeroCard(
        eyebrow: 'Đăng ký khách hàng',
        title: 'Liên kết với dự án',
        message: 'Tạo tài khoản và xác minh số điện thoại để bắt đầu sử dụng Meta Lift.',
      ),
      const SizedBox(height: 16),
      const MetaLiftSectionTitle('Thông tin tài khoản'),
      const SizedBox(height: 8),
      MetaLiftTextField(controller: _name, label: 'Họ và tên'),
      const SizedBox(height: 10),
      MetaLiftTextField(
        controller: _phone,
        label: 'Số điện thoại',
        keyboardType: TextInputType.phone,
      ),
      const SizedBox(height: 10),
      MetaLiftTextField(
        controller: _password,
        label: 'Thiết lập mật khẩu',
        keyboardType: TextInputType.visiblePassword,
        obscureText: true,
      ),
      const SizedBox(height: 14),
      const MetaLiftSectionTitle('Mã dự án'),
      const SizedBox(height: 8),
      TextField(
        enabled: false,
        decoration: InputDecoration(
          labelText: 'Nhập mã dự án',
          hintText: 'Chưa được hỗ trợ',
          suffixIcon: const Icon(Icons.lock_outline_rounded),
          filled: true,
          fillColor: const Color(0xFFF0F0F2),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: Color(0xFFE2E2E5)),
          ),
        ),
      ),
      const SizedBox(height: 6),
      const Text(
        'Backend chưa có API nhập mã hoặc liên kết dự án. Sale có thể tạo liên kết sau khi tài khoản được xác minh.',
        style: TextStyle(color: Color(0xFF68686D), fontSize: 12, height: 1.4),
      ),
      const SizedBox(height: 14),
      const MetaLiftSectionTitle('Xác minh số điện thoại'),
      const SizedBox(height: 8),
      const SizedBox(height: 12),
      MetaLiftPrimaryButton(
        label: 'Gửi mã xác minh',
        icon: Icons.sms_outlined,
        isBusy: _busy,
        onPressed: _start,
      ),
      if (_registrationId != null) ...[
        const SizedBox(height: 16),
        MetaLiftTextField(controller: _code, label: 'Mã OTP'),
        const SizedBox(height: 10),
        OutlinedButton.icon(
          onPressed: _busy
              ? null
              : () async {
                  try {
                    await widget.controller.submit(
                      'guest.registration.resend',
                      pathParameters: {'registrationId': _registrationId!},
                    );
                    if (mounted) {
                      setState(
                        () =>
                            _message = 'Yêu cầu mã mới đã được ghi vào outbox.',
                      );
                    }
                  } catch (error) {
                    if (mounted) setState(() => _message = error.toString());
                  }
                },
          icon: const Icon(Icons.refresh_rounded),
          label: const Text('Gửi lại mã'),
        ),
        const SizedBox(height: 8),
        MetaLiftPrimaryButton(
          label: 'Xác minh số điện thoại',
          icon: Icons.verified_user_outlined,
          isBusy: _busy,
          onPressed: _verify,
        ),
      ],
      if (_message != null) ...[
        const SizedBox(height: 12),
        MetaLiftNotice(title: 'Trạng thái', message: _message!),
      ],
    ],
  );
}
