import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:metalift_mobile/core/config.dart';
import 'package:metalift_mobile/design_system/design_system.dart';
import 'package:metalift_mobile/modules/auth/login/controller.dart';
import 'package:metalift_mobile/modules/auth/login/model.dart';

/// Màn đăng nhập và đổi mật khẩu lần đầu của Meta Lift theo chuẩn Apple Liquid Glass.
class LoginScreen extends StatefulWidget {
  /// Tạo màn đăng nhập với cấu hình và controller được inject từ composition root.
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
  bool hideConfirmation = true;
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
      showMlToast(
        context,
        message,
        kind: result.persistenceWarning
            ? MlStatusKind.warning
            : MlStatusKind.success,
      );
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
        showMlToast(context, message, kind: MlStatusKind.error);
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

  @override
  Widget build(BuildContext context) {
    final theme = context.ml;
    final colors = theme.colors;
    final strings = widget.setting.strings;

    if (changing) {
      return _buildFirstLoginChangePassword(context);
    }

    return Scaffold(
      backgroundColor: colors.ground,
      body: MlAmbientGround(
        child: SafeArea(
          bottom: false,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final compact = constraints.maxHeight < 700;
              final hPad = MlSpacing.pageHorizontalPadding(
                constraints.maxWidth,
              );
              final bottomSafe = MediaQuery.paddingOf(context).bottom;
              return SingleChildScrollView(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                padding: EdgeInsets.fromLTRB(
                  hPad,
                  compact ? 14 : 28,
                  hPad,
                  bottomSafe + 24,
                ),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 420),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            const MlBrandMark(size: 46),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Meta Lift',
                                    style: theme.typography.headline.copyWith(
                                      color: colors.label,
                                    ),
                                  ),
                                  Text(
                                    'Hệ thống vận hành thang máy',
                                    style: theme.typography.caption1.copyWith(
                                      color: colors.secondaryLabel,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: compact ? 18 : 26),
                        MlCard(
                          radius: MlShapes.radiusPanel,
                          padding: EdgeInsets.all(compact ? 18 : 22),
                          child: AutofillGroup(
                            onDisposeAction: AutofillContextAction.cancel,
                            child: Form(
                              key: _formKey,
                              autovalidateMode:
                                  AutovalidateMode.onUserInteraction,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Text(
                                    key: const ValueKey('login-title'),
                                    strings.login,
                                    style: theme.typography.title1Emphasized
                                        .copyWith(color: colors.label),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    'Dùng tài khoản được cấp để mở đúng không gian làm việc của bạn.',
                                    style: theme.typography.footnote.copyWith(
                                      color: colors.secondaryLabel,
                                    ),
                                  ),
                                  if (widget.notice != null) ...[
                                    const SizedBox(height: MlSpacing.md),
                                    MlBanner(
                                      message: widget.notice!,
                                      kind: MlStatusKind.warning,
                                    ),
                                  ],
                                  if (_loginError != null) ...[
                                    const SizedBox(height: MlSpacing.md),
                                    MlBanner(
                                      message: _loginError!,
                                      kind: MlStatusKind.error,
                                    ),
                                  ],
                                  SizedBox(height: compact ? 16 : 20),
                                  MlTextField(
                                    fieldKey: const ValueKey(
                                      'login-identifier',
                                    ),
                                    controller: identifierController,
                                    focusNode: _identifierFocus,
                                    label: 'Tài khoản hoặc SĐT',
                                    hint: strings.identifierHint,
                                    prefixIcon: Icons.person_outline_rounded,
                                    keyboardType: TextInputType.text,
                                    textInputAction: TextInputAction.next,
                                    autofillHints: const [
                                      AutofillHints.username,
                                    ],
                                    autocorrect: false,
                                    enableSuggestions: false,
                                    onChanged: (_) => _clearLoginError(),
                                    onFieldSubmitted: (_) =>
                                        _passwordFocus.requestFocus(),
                                    validator: (value) =>
                                        value == null || value.trim().isEmpty
                                        ? 'Nhập số điện thoại hoặc tên đăng nhập.'
                                        : null,
                                  ),
                                  const SizedBox(height: MlSpacing.md),
                                  MlTextField(
                                    fieldKey: const ValueKey('login-password'),
                                    controller: passwordController,
                                    focusNode: _passwordFocus,
                                    label: strings.password,
                                    hint: strings.passwordHint,
                                    prefixIcon: Icons.lock_outline_rounded,
                                    obscureText: hidePassword,
                                    textInputAction: TextInputAction.done,
                                    autofillHints: const [
                                      AutofillHints.password,
                                    ],
                                    enableSuggestions: false,
                                    onChanged: (_) => _clearLoginError(),
                                    onFieldSubmitted: (_) => handleLogin(),
                                    validator: (value) =>
                                        value == null || value.isEmpty
                                        ? 'Nhập mật khẩu.'
                                        : null,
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
                                        color: colors.secondaryLabel,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: MlSpacing.sm),
                                  MlPressable(
                                    onTap: isSubmitting
                                        ? null
                                        : () => setState(
                                            () =>
                                                rememberLogin = !rememberLogin,
                                          ),
                                    borderRadius: MlShapes.rowRadius,
                                    minTouchTarget: true,
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 4,
                                      ),
                                      child: Row(
                                        children: [
                                          SizedBox(
                                            width: 24,
                                            height: 24,
                                            child: Checkbox(
                                              value: rememberLogin,
                                              onChanged: isSubmitting
                                                  ? null
                                                  : (v) => setState(
                                                      () => rememberLogin =
                                                          v ?? false,
                                                    ),
                                            ),
                                          ),
                                          const SizedBox(width: 10),
                                          Expanded(
                                            child: Text(
                                              strings.remember,
                                              style: theme.typography.subhead
                                                  .copyWith(
                                                    color: colors.label,
                                                  ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Icon(
                                        Icons.help_outline_rounded,
                                        size: 16,
                                        color: colors.tertiaryLabel,
                                      ),
                                      const SizedBox(width: 7),
                                      Expanded(
                                        child: Text(
                                          '${strings.forgotPassword} Liên hệ quản trị viên hoặc Sale để cấp lại mật khẩu.',
                                          style: theme.typography.caption1
                                              .copyWith(
                                                color: colors.secondaryLabel,
                                              ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: MlSpacing.lg),
                                  SizedBox(
                                    height: 52,
                                    child: FilledButton(
                                      key: const ValueKey('login-submit'),
                                      onPressed: isSubmitting
                                          ? null
                                          : handleLogin,
                                      child: AnimatedSwitcher(
                                        duration: MlMotion.resolveDuration(
                                          context,
                                          MlMotion.fast,
                                        ),
                                        child: isSubmitting
                                            ? Row(
                                                key: const ValueKey(
                                                  'login-busy',
                                                ),
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  SizedBox.square(
                                                    dimension: 18,
                                                    child:
                                                        CircularProgressIndicator(
                                                          strokeWidth: 2,
                                                          color:
                                                              colors.onAccent,
                                                        ),
                                                  ),
                                                  const SizedBox(width: 10),
                                                  const Text(
                                                    'Đang xác thực...',
                                                  ),
                                                ],
                                              )
                                            : const Text(
                                                key: ValueKey('login-ready'),
                                                'Đăng nhập',
                                              ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: MlSpacing.md),
                                  MlBanner(
                                    message: strings.customerNotice,
                                    kind: MlStatusKind.info,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: MlSpacing.lg),
                        Center(
                          child: MlButton(
                            label: 'Nhắn tin bằng mã mời',
                            icon: Icons.chat_bubble_outline_rounded,
                            variant: MlButtonVariant.glass,
                            onPressed: () => context.push('/guest-chat'),
                          ),
                        ),
                        const SizedBox(height: MlSpacing.md),
                        Text(
                          strings.footer,
                          textAlign: TextAlign.center,
                          style: theme.typography.caption1.copyWith(
                            color: colors.tertiaryLabel,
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
      ),
    );
  }

  Widget _buildFirstLoginChangePassword(BuildContext context) {
    final colors = context.ml.colors;
    return MlPageScaffold(
      title: 'Đổi mật khẩu lần đầu',
      subtitle: 'Đặt mật khẩu mới gồm ít nhất 12 ký tự để tiếp tục.',
      maxWidth: 440,
      onBack: isSubmitting
          ? null
          : () => setState(() {
              changing = false;
              passwordController.clear();
              confirmation.clear();
            }),
      children: [
        MlCard(
          padding: const EdgeInsets.all(MlSpacing.xl),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              MlTextField(
                controller: passwordController,
                label: 'Mật khẩu mới',
                hint: 'Ít nhất 12 ký tự',
                prefixIcon: Icons.lock_outline_rounded,
                obscureText: hidePassword,
                suffixIcon: IconButton(
                  tooltip: hidePassword ? 'Hiện mật khẩu' : 'Ẩn mật khẩu',
                  onPressed: () => setState(() => hidePassword = !hidePassword),
                  icon: Icon(
                    hidePassword
                        ? Icons.visibility_off_outlined
                        : Icons.visibility_outlined,
                    color: colors.secondaryLabel,
                  ),
                ),
              ),
              const SizedBox(height: MlSpacing.md),
              MlTextField(
                controller: confirmation,
                label: 'Nhập lại mật khẩu',
                prefixIcon: Icons.verified_user_outlined,
                obscureText: hideConfirmation,
                suffixIcon: IconButton(
                  tooltip: hideConfirmation ? 'Hiện mật khẩu' : 'Ẩn mật khẩu',
                  onPressed: () =>
                      setState(() => hideConfirmation = !hideConfirmation),
                  icon: Icon(
                    hideConfirmation
                        ? Icons.visibility_off_outlined
                        : Icons.visibility_outlined,
                    color: colors.secondaryLabel,
                  ),
                ),
              ),
              const SizedBox(height: MlSpacing.xl),
              MlButton(
                label: 'Đổi mật khẩu và đăng nhập',
                icon: Icons.check_rounded,
                isBusy: isSubmitting,
                expand: true,
                onPressed: handleLogin,
              ),
              const SizedBox(height: MlSpacing.sm),
              MlButton(
                label: 'Quay lại đăng nhập',
                variant: MlButtonVariant.ghost,
                expand: true,
                onPressed: isSubmitting
                    ? null
                    : () => setState(() {
                        changing = false;
                        passwordController.clear();
                        confirmation.clear();
                      }),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
