import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:metalift_mobile/core/config.dart';
import 'package:metalift_mobile/core/constants/meta_lift_design_tokens.dart';
import 'package:metalift_mobile/modules/auth/login/controller.dart';
import 'package:metalift_mobile/modules/auth/login/model.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({
    required this.setting,
    required this.controller,
    this.notice,
    this.onAuthenticated,
    super.key,
  });

  final Setting setting;
  final LoginController controller;
  final String? notice;
  final Future<void> Function(LoginResult result)? onAuthenticated;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final identifierController = TextEditingController();
  final passwordController = TextEditingController();
  bool hidePassword = true;
  bool rememberLogin = false;
  bool isSubmitting = false;
  bool changing = false;
  final confirmation = TextEditingController();

  @override
  void dispose() {
    identifierController.dispose();
    passwordController.dispose();
    confirmation.dispose();
    super.dispose();
  }

  Future<void> handleLogin() async {
    setState(() => isSubmitting = true);
    try {
      if (changing &&
          (passwordController.text.length < 12 ||
              passwordController.text != confirmation.text)) {
        throw const AuthException(
          'Mật khẩu cần ít nhất 12 ký tự và hai lần nhập phải khớp.',
        );
      }
      final input = LoginModel(
        identifier: identifierController.text.trim(),
        password: passwordController.text,
        rememberLogin: rememberLogin,
      );
      final result = changing
          ? await widget.controller.changePassword(input)
          : await widget.controller.login(input);
      if (!mounted) {
        return;
      }
      passwordController.clear();
      final onAuthenticated = widget.onAuthenticated;
      if (onAuthenticated != null) {
        await onAuthenticated(result);
        return;
      }
      final message = result.persistenceWarning
          ? 'Đăng nhập thành công nhưng không thể cập nhật phiên đã lưu trên thiết bị.'
          : 'Đăng nhập thành công, ${result.user.displayName}.';
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
    } on FirstLoginRequired {
      if (mounted) {
        setState(() {
          changing = true;
          passwordController.clear();
        });
      }
    } catch (error) {
      if (!mounted) {
        return;
      }
      final message = error is AuthException
          ? error.message
          : 'Không thể đăng nhập. Vui lòng thử lại.';
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
    } finally {
      if (mounted) {
        setState(() => isSubmitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = widget.setting.colors;
    final strings = widget.setting.strings;

    if (changing) {
      return Scaffold(
        appBar: AppBar(title: const Text('Đổi mật khẩu lần đầu')),
        body: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            const Text('Đặt mật khẩu mới gồm ít nhất 12 ký tự để tiếp tục.'),
            TextField(
              controller: passwordController,
              obscureText: true,
              decoration: const InputDecoration(labelText: 'Mật khẩu mới'),
            ),
            TextField(
              controller: confirmation,
              obscureText: true,
              decoration: const InputDecoration(labelText: 'Nhập lại mật khẩu'),
            ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: isSubmitting ? null : handleLogin,
              child: const Text('Đổi mật khẩu và đăng nhập'),
            ),
            TextButton(
              onPressed: isSubmitting
                  ? null
                  : () => setState(() {
                      changing = false;
                      passwordController.clear();
                      confirmation.clear();
                    }),
              child: const Text('Quay lại đăng nhập'),
            ),
          ],
        ),
      );
    }
    return Scaffold(
      backgroundColor: colors.background,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 400),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Row(
                      children: [
                        Container(
                          width: 58,
                          height: 58,
                          decoration: BoxDecoration(
                            color: MetaLiftDesignTokens.obsidian,
                            borderRadius: BorderRadius.circular(18),
                          ),
                          child: Center(
                            child: Image.asset(
                              'assets/logo.jpg',
                              width: 38,
                              height: 38,
                              fit: BoxFit.contain,
                              semanticLabel: 'Meta Lift',
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'META LIFT',
                              style: TextStyle(
                                color: MetaLiftDesignTokens.text,
                                fontSize: 15,
                                letterSpacing: 1.4,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              'VẬN HÀNH THANG MÁY',
                              style: TextStyle(
                                color: colors.textSecondary,
                                fontSize: 10,
                                letterSpacing: 0.8,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 20),

                  // ================= LOGIN CARD =================
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: colors.white,
                      borderRadius: BorderRadius.circular(22),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Tiêu đề Đăng nhập (căn lề trái)
                        Text(
                          strings.login,
                          style: TextStyle(
                            fontSize: 26,
                            fontWeight: FontWeight.bold,
                            color: colors.textPrimary,
                          ),
                        ),

                        const SizedBox(height: 8),

                        // Mô tả dưới tiêu đề (căn lề trái)
                        Text(
                          'Sử dụng số điện thoại hoặc tên đăng nhập được cấp để truy cập không gian Admin, Sale, Kỹ thuật hoặc Khách hàng.',
                          style: TextStyle(
                            fontSize: 12.5,
                            height: 1.45,
                            color: colors.textSecondary,
                          ),
                        ),

                        if (widget.notice != null) ...[
                          const SizedBox(height: 12),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFFF4DF),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: const Color(0xFFF1D49A),
                              ),
                            ),
                            child: Text(
                              widget.notice!,
                              style: const TextStyle(
                                color: Color(0xFF77520B),
                                fontSize: 12,
                                height: 1.4,
                              ),
                            ),
                          ),
                        ],

                        const SizedBox(height: 24),

                        // ================= PHONE =================
                        Text(
                          strings.identifier,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),

                        const SizedBox(height: 8),

                        TextField(
                          controller: identifierController,
                          keyboardType: TextInputType.text,
                          decoration: InputDecoration(
                            hintText: strings.identifierHint,
                            prefixIcon: const Icon(Icons.person_outline),
                            filled: true,
                            fillColor: colors.input,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide.none,
                            ),
                          ),
                        ),

                        const SizedBox(height: 18),

                        // ================= PASSWORD =================
                        Text(
                          strings.password,
                          style: const TextStyle(
                            fontSize: 12,

                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 8),
                        TextField(
                          controller: passwordController,
                          obscureText: hidePassword,
                          decoration: InputDecoration(
                            hintText: strings.passwordHint,
                            prefixIcon: const Icon(Icons.lock_outline),
                            suffixIcon: IconButton(
                              onPressed: () =>
                                  setState(() => hidePassword = !hidePassword),
                              icon: Icon(
                                hidePassword
                                    ? Icons.visibility_off_outlined
                                    : Icons.visibility_outlined,
                              ),
                            ),
                            filled: true,
                            fillColor: colors.input,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide.none,
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),
                        // ================= REMEMBER LOGIN =================
                        Row(
                          children: [
                            Checkbox(
                              value: rememberLogin,
                              activeColor: colors.gold,
                              onChanged: (value) => setState(
                                () => rememberLogin = value ?? false,
                              ),
                            ),
                            Expanded(
                              child: Text(
                                strings.remember,
                                style: const TextStyle(fontSize: 11),
                              ),
                            ),
                            TextButton(
                              onPressed: null,
                              style: TextButton.styleFrom(
                                disabledForegroundColor: colors.textSecondary,
                              ),
                              child: Text(
                                '${strings.forgotPassword} · chưa hỗ trợ',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: colors.blue,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        // ================= LOGIN BUTTON =================
                        SizedBox(
                          width: double.infinity,
                          height: 48,
                          child: ElevatedButton(
                            onPressed: isSubmitting ? null : handleLogin,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: colors.primary,
                              foregroundColor: colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(25),
                              ),
                            ),
                            child: isSubmitting
                                ? const SizedBox.square(
                                    dimension: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Text(
                                    'ĐĂNG NHẬP',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      letterSpacing: 1,
                                    ),
                                  ),
                          ),
                        ),
                        const SizedBox(height: 22),
                        // ================= CUSTOMER NOTICE =================
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: colors.notice,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(
                                Icons.info_outline,
                                color: colors.blue,
                                size: 20,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  strings.customerNotice,
                                  style: TextStyle(
                                    fontSize: 11,
                                    height: 1.5,
                                    color: colors.textSecondary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  TextButton(
                    onPressed: () => context.push('/guest-chat'),
                    child: const Text('Nhắn tin bằng mã mời'),
                  ),
                  // ================= FOOTER =================
                  Text(
                    strings.footer,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.white60, fontSize: 10),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
