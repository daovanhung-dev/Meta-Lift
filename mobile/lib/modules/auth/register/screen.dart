import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:metalift_mobile/design_system/design_system.dart';
import 'package:metalift_mobile/modules/auth/login/controller.dart';
import 'package:metalift_mobile/modules/auth/register/controller.dart';
import 'package:metalift_mobile/modules/auth/register/model.dart';

/// Màn khách hàng tự đăng ký tài khoản chờ Admin duyệt và phân công Sale.
class CustomerRegisterScreen extends StatefulWidget {
  /// Tạo màn đăng ký với controller inject từ composition root.
  const CustomerRegisterScreen({required this.controller, super.key});

  final CustomerRegistrationController controller;

  @override
  State<CustomerRegisterScreen> createState() => _CustomerRegisterScreenState();
}

class _CustomerRegisterScreenState extends State<CustomerRegisterScreen> {
  final _fullName = TextEditingController();
  final _birthYear = TextEditingController();
  final _phone = TextEditingController();
  final _username = TextEditingController();
  final _password = TextEditingController();
  final _confirmPassword = TextEditingController();

  bool _hidePassword = true;
  bool _hideConfirm = true;
  bool _submitting = false;
  String? _error;
  CustomerRegistrationResult? _result;

  @override
  void dispose() {
    _fullName.dispose();
    _birthYear.dispose();
    _phone.dispose();
    _username.dispose();
    _password.dispose();
    _confirmPassword.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_submitting) return;
    final validationError = widget.controller.validateInput(
      fullName: _fullName.text,
      birthYearText: _birthYear.text,
      phone: _phone.text,
      username: _username.text,
      password: _password.text,
      confirmPassword: _confirmPassword.text,
    );
    if (validationError != null) {
      setState(() => _error = validationError);
      return;
    }

    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      final result = await widget.controller.submit(
        CustomerRegistrationInput(
          fullName: _fullName.text.trim(),
          birthYear: int.parse(_birthYear.text.trim()),
          phone: _phone.text.trim(),
          username: _username.text.trim().toLowerCase(),
          password: _password.text,
        ),
      );
      if (!mounted) return;
      _password.clear();
      _confirmPassword.clear();
      setState(() {
        _result = result;
        _submitting = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _error = error is AuthException
            ? error.message
            : 'Không thể gửi yêu cầu đăng ký. Vui lòng thử lại.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.ml;
    final colors = theme.colors;
    final result = _result;

    return MlPageScaffold(
      title: 'Đăng ký tài khoản',
      subtitle:
          'Điền thông tin cơ bản để Admin duyệt tài khoản và phân công tư vấn.',
      maxWidth: 480,
      onBack: _submitting ? null : () => context.pop(),
      children: [
        if (result != null)
          MlCard(
            padding: const EdgeInsets.all(MlSpacing.xl),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Icon(
                  Icons.check_circle_outline_rounded,
                  size: 48,
                  color: colors.success,
                ),
                const SizedBox(height: MlSpacing.md),
                Text(
                  'Đã gửi yêu cầu đăng ký',
                  textAlign: TextAlign.center,
                  style: theme.typography.title3.copyWith(color: colors.label),
                ),
                const SizedBox(height: MlSpacing.sm),
                Text(
                  result.message,
                  textAlign: TextAlign.center,
                  style: theme.typography.body.copyWith(
                    color: colors.secondaryLabel,
                  ),
                ),
                const SizedBox(height: MlSpacing.lg),
                MlInsetGroup(
                  children: [
                    MlKeyValueRow(label: 'Tài khoản', value: result.username),
                    MlKeyValueRow(label: 'Số điện thoại', value: result.phone),
                  ],
                ),
                const SizedBox(height: MlSpacing.xl),
                MlButton(
                  label: 'Quay lại đăng nhập',
                  icon: Icons.login_rounded,
                  expand: true,
                  onPressed: () => context.go('/login'),
                ),
              ],
            ),
          )
        else
          MlCard(
            padding: const EdgeInsets.all(MlSpacing.xl),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (_error != null) ...[
                  MlBanner(message: _error!, kind: MlStatusKind.error),
                  const SizedBox(height: MlSpacing.md),
                ],
                MlTextField(
                  controller: _fullName,
                  label: 'Họ và tên *',
                  hint: 'Ví dụ: Nguyễn Văn An',
                  prefixIcon: Icons.person_outline_rounded,
                ),
                const SizedBox(height: MlSpacing.md),
                MlTextField(
                  controller: _birthYear,
                  label: 'Năm sinh *',
                  hint: 'Ví dụ: 1988',
                  prefixIcon: Icons.cake_outlined,
                  keyboardType: TextInputType.number,
                ),
                const SizedBox(height: MlSpacing.md),
                MlTextField(
                  controller: _phone,
                  label: 'Số điện thoại *',
                  hint: 'Ví dụ: 0912345678',
                  prefixIcon: Icons.phone_outlined,
                  keyboardType: TextInputType.phone,
                ),
                const SizedBox(height: MlSpacing.md),
                MlTextField(
                  controller: _username,
                  label: 'Tên tài khoản *',
                  hint: 'Ví dụ: nguyenvanan',
                  prefixIcon: Icons.account_circle_outlined,
                ),
                const SizedBox(height: MlSpacing.md),
                MlTextField(
                  controller: _password,
                  label: 'Mật khẩu *',
                  hint: 'Tối thiểu 12 ký tự',
                  prefixIcon: Icons.lock_outline_rounded,
                  obscureText: _hidePassword,
                  suffixIcon: IconButton(
                    tooltip: _hidePassword ? 'Hiện mật khẩu' : 'Ẩn mật khẩu',
                    onPressed: () =>
                        setState(() => _hidePassword = !_hidePassword),
                    icon: Icon(
                      _hidePassword
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined,
                      color: colors.secondaryLabel,
                    ),
                  ),
                ),
                const SizedBox(height: MlSpacing.md),
                MlTextField(
                  controller: _confirmPassword,
                  label: 'Nhập lại mật khẩu *',
                  prefixIcon: Icons.verified_user_outlined,
                  obscureText: _hideConfirm,
                  suffixIcon: IconButton(
                    tooltip: _hideConfirm ? 'Hiện mật khẩu' : 'Ẩn mật khẩu',
                    onPressed: () =>
                        setState(() => _hideConfirm = !_hideConfirm),
                    icon: Icon(
                      _hideConfirm
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined,
                      color: colors.secondaryLabel,
                    ),
                  ),
                ),
                const SizedBox(height: MlSpacing.sm),
                Text(
                  'Sau khi Admin duyệt, tài khoản sẽ kích hoạt và nhân viên kinh doanh Meta Lift sẽ liên hệ tư vấn cho bạn.',
                  style: theme.typography.footnote.copyWith(
                    color: colors.secondaryLabel,
                  ),
                ),
                const SizedBox(height: MlSpacing.xl),
                MlButton(
                  label: 'Gửi yêu cầu đăng ký',
                  icon: Icons.how_to_reg_rounded,
                  isBusy: _submitting,
                  expand: true,
                  onPressed: _submit,
                ),
                const SizedBox(height: MlSpacing.sm),
                MlButton(
                  label: 'Đã có tài khoản? Đăng nhập',
                  variant: MlButtonVariant.ghost,
                  expand: true,
                  onPressed: _submitting ? null : () => context.pop(),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
