import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:metalift_mobile/core/config.dart';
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

  @override
  void dispose() {
    identifierController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  Future<void> handleLogin() async {
    setState(() => isSubmitting = true);
    try {
      final result = await widget.controller.login(
        LoginModel(
          identifier: identifierController.text.trim(),
          password: passwordController.text,
          rememberLogin: rememberLogin,
        ),
      );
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
                  // ================= BRAND BANNER CARD =================
                  Container(
                    width: 260,
                    height: 145,
                    decoration: BoxDecoration(
                      color: const Color(0xFF0A0A0A),
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.4),
                          blurRadius: 12,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(20),
                      child: Stack(
                        children: [
                          // Dải sóng vàng ở góc trên trái và dưới phải
                          Positioned.fill(
                            child: CustomPaint(painter: _GoldWavePainter()),
                          ),
                          // Nội dung Logo ở giữa thẻ
                          Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                // Biểu tượng khung thang máy màu vàng
                                Container(
                                  width: 34,
                                  height: 38,
                                  padding: const EdgeInsets.all(3),
                                  decoration: BoxDecoration(
                                    border: Border.all(
                                      color: colors.gold,
                                      width: 2.5,
                                    ),
                                    borderRadius: BorderRadius.circular(3),
                                  ),
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: Container(color: colors.gold),
                                      ),
                                      const SizedBox(width: 2),
                                      Expanded(
                                        child: Container(color: colors.gold),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 6),
                                const Text(
                                  'Cùng bạn vươn tới tầm cao',
                                  style: TextStyle(
                                    color: Colors.white70,
                                    fontSize: 8.5,
                                    letterSpacing: 0.5,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'META',
                                  style: TextStyle(
                                    color: colors.white,
                                    fontSize: 18,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 3.5,
                                    height: 1.1,
                                  ),
                                ),
                                Text(
                                  'LIFT',
                                  style: TextStyle(
                                    color: colors.white,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w500,
                                    letterSpacing: 5,
                                    height: 1.1,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 16),

                  // ================= OPERATIONS BADGE =================
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFF262626),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.08),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.circle, size: 8, color: colors.gold),
                        const SizedBox(width: 8),
                        const Text(
                          'META LIFT OPERATIONS',
                          style: TextStyle(
                            color: Colors.white70,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 1.5,
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 26),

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
                              onPressed: () {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                      'Backend hiện chưa có API khôi phục hoặc đặt lại mật khẩu.',
                                    ),
                                  ),
                                );
                              },
                              child: Text(
                                strings.forgotPassword,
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
                        const SizedBox(height: 8),
                        Align(
                          alignment: Alignment.center,
                          child: TextButton.icon(
                            onPressed: () => context.push('/common/activate'),
                            icon: const Icon(Icons.person_add_alt_1_rounded),
                            label: const Text('Đăng ký tài khoản Khách hàng'),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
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

// Class vẽ dải sóng vàng trang trí cho thẻ banner logo
class _GoldWavePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final goldGradient = const LinearGradient(
      colors: [Color(0xFFD98A00), Color(0xFFF5B800)],
    ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));
    final paint = Paint()
      ..shader = goldGradient
      ..style = PaintingStyle.fill;
    // Dải sóng góc trên bên trái
    final topWave = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width * 0.45, 0)
      ..quadraticBezierTo(
        size.width * 0.25,
        size.height * 0.28,
        0,
        size.height * 0.35,
      )
      ..close();
    canvas.drawPath(topWave, paint);
    // Dải sóng góc dưới bên phải
    final bottomWave = Path()
      ..moveTo(size.width, size.height)
      ..lineTo(size.width * 0.45, size.height)
      ..quadraticBezierTo(
        size.width * 0.72,
        size.height * 0.75,
        size.width,
        size.height * 0.58,
      )
      ..close();
    canvas.drawPath(bottomWave, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
