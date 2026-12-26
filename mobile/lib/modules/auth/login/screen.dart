import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:metalift_mobile/core/config.dart';
import 'package:metalift_mobile/core/constants/app_colors.dart';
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
  final _formKey = GlobalKey<FormState>();
  final identifierController = TextEditingController();
  final passwordController = TextEditingController();
  final confirmation = TextEditingController();
  final _identifierFocus = FocusNode();
  final _passwordFocus = FocusNode();

  bool hidePassword = true;
  bool rememberLogin = false;
  bool isSubmitting = false;
  bool changing = false;
  String? _loginError;

  @override
  void dispose() {
    identifierController.dispose();
    passwordController.dispose();
    confirmation.dispose();
    _identifierFocus.dispose();
    _passwordFocus.dispose();
    super.dispose();
  }

  Future<void> handleLogin() async {
    if (isSubmitting) return;

    if (!changing && !(_formKey.currentState?.validate() ?? false)) {
      if (identifierController.text.trim().isEmpty) {
        _identifierFocus.requestFocus();
      } else {
        _passwordFocus.requestFocus();
      }
      return;
    }

    setState(() {
      isSubmitting = true;
      _loginError = null;
    });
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
      if (!mounted) return;

      TextInput.finishAutofillContext(shouldSave: true);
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
        _identifierFocus.unfocus();
        _passwordFocus.unfocus();
        setState(() {
          changing = true;
          _loginError = null;
          passwordController.clear();
        });
      }
    } catch (error) {
      if (!mounted) return;
      final message = error is AuthException
          ? error.message
          : 'Không thể đăng nhập. Vui lòng thử lại.';
      if (changing) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(message)));
      } else {
        setState(() => _loginError = message);
      }
    } finally {
      if (mounted) {
        setState(() => isSubmitting = false);
      }
    }
  }

  void _clearLoginError() {
    if (_loginError != null) {
      setState(() => _loginError = null);
    }
  }

  InputDecoration _fieldDecoration({
    required String label,
    required String hint,
    required IconData icon,
    Widget? suffixIcon,
  }) {
    final shape = OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: const BorderSide(color: MetaLiftDesignTokens.border),
    );
    return InputDecoration(
      labelText: label,
      hintText: hint,
      prefixIcon: Icon(icon, size: 21),
      suffixIcon: suffixIcon,
      filled: true,
      fillColor: MetaLiftDesignTokens.surfaceLow,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 17),
      border: shape,
      enabledBorder: shape,
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(
          color: MetaLiftDesignTokens.gold,
          width: 1.6,
        ),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: MetaLiftDesignTokens.error),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(
          color: MetaLiftDesignTokens.error,
          width: 1.5,
        ),
      ),
    );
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
      backgroundColor: MetaLiftDesignTokens.background,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final compact = constraints.maxHeight < 720;
            final horizontalPadding = constraints.maxWidth < 360 ? 16.0 : 24.0;
            return SingleChildScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: EdgeInsets.fromLTRB(
                horizontalPadding,
                compact ? 16 : 28,
                horizontalPadding,
                18,
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 440),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _BrandHeader(colors: colors),
                      SizedBox(height: compact ? 18 : 28),
                      Container(
                        padding: EdgeInsets.all(compact ? 20 : 24),
                        decoration: BoxDecoration(
                          color: MetaLiftDesignTokens.surface,
                          borderRadius: BorderRadius.circular(26),
                          border: Border.all(
                            color: MetaLiftDesignTokens.border,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: MetaLiftDesignTokens.obsidian.withValues(
                                alpha: 0.045,
                              ),
                              blurRadius: 28,
                              offset: const Offset(0, 12),
                            ),
                          ],
                        ),
                        child: AutofillGroup(
                          onDisposeAction: AutofillContextAction.cancel,
                          child: Form(
                            key: _formKey,
                            autovalidateMode:
                                AutovalidateMode.onUserInteraction,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                const _EyebrowLabel(
                                  label: 'CỔNG VẬN HÀNH META LIFT',
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  key: const ValueKey('login-title'),
                                  strings.login,
                                  style: const TextStyle(
                                    color: MetaLiftDesignTokens.text,
                                    fontSize: 29,
                                    height: 1.1,
                                    letterSpacing: -0.7,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                const Text(
                                  'Dùng thông tin tài khoản được cấp. Hệ thống sẽ mở đúng không gian làm việc của bạn.',
                                  style: TextStyle(
                                    color: MetaLiftDesignTokens.secondaryText,
                                    fontSize: 14,
                                    height: 1.5,
                                  ),
                                ),
                                if (widget.notice != null) ...[
                                  const SizedBox(height: 16),
                                  _NoticeCallout(
                                    message: widget.notice!,
                                    color: colors,
                                  ),
                                ],
                                if (_loginError != null) ...[
                                  const SizedBox(height: 16),
                                  _ErrorCallout(message: _loginError!),
                                ],
                                SizedBox(height: compact ? 20 : 24),
                                TextFormField(
                                  key: const ValueKey('login-identifier'),
                                  controller: identifierController,
                                  focusNode: _identifierFocus,
                                  keyboardType: TextInputType.text,
                                  textInputAction: TextInputAction.next,
                                  autofillHints: const [AutofillHints.username],
                                  autocorrect: false,
                                  enableSuggestions: false,
                                  onChanged: (_) => _clearLoginError(),
                                  onFieldSubmitted: (_) =>
                                      _passwordFocus.requestFocus(),
                                  validator: (value) =>
                                      value == null || value.trim().isEmpty
                                      ? 'Nhập số điện thoại hoặc tên đăng nhập.'
                                      : null,
                                  decoration: _fieldDecoration(
                                    label: strings.identifier,
                                    hint: strings.identifierHint,
                                    icon: Icons.person_outline_rounded,
                                  ),
                                ),
                                const SizedBox(height: 14),
                                TextFormField(
                                  key: const ValueKey('login-password'),
                                  controller: passwordController,
                                  focusNode: _passwordFocus,
                                  obscureText: hidePassword,
                                  textInputAction: TextInputAction.done,
                                  autofillHints: const [AutofillHints.password],
                                  enableSuggestions: false,
                                  onChanged: (_) => _clearLoginError(),
                                  onFieldSubmitted: (_) => handleLogin(),
                                  validator: (value) =>
                                      value == null || value.isEmpty
                                      ? 'Nhập mật khẩu.'
                                      : null,
                                  decoration: _fieldDecoration(
                                    label: strings.password,
                                    hint: strings.passwordHint,
                                    icon: Icons.lock_outline_rounded,
                                    suffixIcon: IconButton(
                                      key: const ValueKey(
                                        'login-password-toggle',
                                      ),
                                      tooltip: hidePassword
                                          ? 'Hiện mật khẩu'
                                          : 'Ẩn mật khẩu',
                                      onPressed: () => setState(
                                        () => hidePassword = !hidePassword,
                                      ),
                                      icon: Icon(
                                        hidePassword
                                            ? Icons.visibility_off_outlined
                                            : Icons.visibility_outlined,
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Material(
                                  color: Colors.transparent,
                                  child: CheckboxListTile(
                                    value: rememberLogin,
                                    onChanged: isSubmitting
                                        ? null
                                        : (value) => setState(
                                            () =>
                                                rememberLogin = value ?? false,
                                          ),
                                    title: Text(
                                      strings.remember,
                                      style: const TextStyle(
                                        color: MetaLiftDesignTokens.text,
                                        fontSize: 14,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                    activeColor: MetaLiftDesignTokens.obsidian,
                                    checkColor: MetaLiftDesignTokens.gold,
                                    controlAffinity:
                                        ListTileControlAffinity.leading,
                                    contentPadding: EdgeInsets.zero,
                                    dense: true,
                                    visualDensity: VisualDensity.standard,
                                  ),
                                ),
                                Padding(
                                  padding: const EdgeInsets.only(
                                    left: 4,
                                    right: 4,
                                    bottom: 8,
                                  ),
                                  child: Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      const Icon(
                                        Icons.help_outline_rounded,
                                        size: 18,
                                        color:
                                            MetaLiftDesignTokens.secondaryText,
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          '${strings.forgotPassword} Hiện chưa hỗ trợ tự đặt lại; hãy liên hệ người cấp tài khoản.',
                                          style: const TextStyle(
                                            color: MetaLiftDesignTokens
                                                .secondaryText,
                                            fontSize: 12,
                                            height: 1.4,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 10),
                                SizedBox(
                                  height: 54,
                                  child: FilledButton(
                                    key: const ValueKey('login-submit'),
                                    onPressed: isSubmitting
                                        ? null
                                        : handleLogin,
                                    style: FilledButton.styleFrom(
                                      backgroundColor:
                                          MetaLiftDesignTokens.obsidian,
                                      foregroundColor:
                                          MetaLiftDesignTokens.surface,
                                      disabledBackgroundColor: const Color(
                                        0xFF3A3A3C,
                                      ),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(18),
                                      ),
                                    ),
                                    child: AnimatedSwitcher(
                                      duration: const Duration(
                                        milliseconds: 160,
                                      ),
                                      child: isSubmitting
                                          ? const Row(
                                              key: ValueKey('login-busy'),
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                SizedBox.square(
                                                  dimension: 19,
                                                  child:
                                                      CircularProgressIndicator(
                                                        strokeWidth: 2,
                                                        color:
                                                            MetaLiftDesignTokens
                                                                .surface,
                                                      ),
                                                ),
                                                SizedBox(width: 10),
                                                Text('Đang xác thực...'),
                                              ],
                                            )
                                          : const Text(
                                              key: ValueKey('login-ready'),
                                              'Đăng nhập',
                                              textAlign: TextAlign.center,
                                              style: TextStyle(
                                                fontWeight: FontWeight.w700,
                                                fontSize: 16,
                                              ),
                                            ),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 16),
                                _NoticeCallout(
                                  message: strings.customerNotice,
                                  color: colors,
                                  compact: true,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Center(
                        child: TextButton.icon(
                          onPressed: () => context.push('/guest-chat'),
                          icon: const Icon(Icons.chat_bubble_outline_rounded),
                          label: const Text('Nhắn tin bằng mã mời'),
                          style: TextButton.styleFrom(
                            foregroundColor: MetaLiftDesignTokens.obsidian,
                            minimumSize: const Size(48, 48),
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        strings.footer,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: MetaLiftDesignTokens.secondaryText,
                          fontSize: 12,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _BrandHeader extends StatelessWidget {
  const _BrandHeader({required this.colors});

  final AppColors colors;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Container(
        width: 50,
        height: 50,
        decoration: BoxDecoration(
          color: MetaLiftDesignTokens.obsidian,
          borderRadius: BorderRadius.circular(15),
          border: Border.all(color: MetaLiftDesignTokens.gold, width: 1.2),
        ),
        padding: const EdgeInsets.all(6),
        child: Image.asset(
          'assets/logo.jpg',
          fit: BoxFit.contain,
          semanticLabel: 'Meta Lift',
        ),
      ),
      const SizedBox(width: 13),
      Expanded(
        child: Column(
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
            const SizedBox(height: 4),
            Text(
              'VẬN HÀNH THANG MÁY',
              style: TextStyle(
                color: colors.textSecondary,
                fontSize: 11,
                letterSpacing: 0.8,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    ],
  );
}

class _EyebrowLabel extends StatelessWidget {
  const _EyebrowLabel({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Container(
        width: 7,
        height: 7,
        decoration: const BoxDecoration(
          color: MetaLiftDesignTokens.gold,
          shape: BoxShape.circle,
        ),
      ),
      const SizedBox(width: 8),
      Flexible(
        child: Text(
          label,
          softWrap: true,
          style: const TextStyle(
            color: MetaLiftDesignTokens.secondaryText,
            fontSize: 10,
            letterSpacing: 1.2,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    ],
  );
}

class _NoticeCallout extends StatelessWidget {
  const _NoticeCallout({
    required this.message,
    required this.color,
    this.compact = false,
  });

  final String message;
  final AppColors color;
  final bool compact;

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: Container(
      width: double.infinity,
      padding: EdgeInsets.all(compact ? 12 : 14),
      decoration: BoxDecoration(
        color: MetaLiftDesignTokens.warningContainer,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: const Color(0xFFF1D49A)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            compact ? Icons.info_outline_rounded : Icons.info_rounded,
            color: color.blue,
            size: 19,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                color: Color(0xFF684500),
                fontSize: 12,
                height: 1.45,
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

class _ErrorCallout extends StatelessWidget {
  const _ErrorCallout({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: Container(
      width: double.infinity,
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: MetaLiftDesignTokens.errorContainer,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: const Color(0xFFE8A4A8)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.error_outline_rounded,
            color: MetaLiftDesignTokens.error,
            size: 20,
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                color: Color(0xFF8B000E),
                fontSize: 13,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    ),
  );
}
