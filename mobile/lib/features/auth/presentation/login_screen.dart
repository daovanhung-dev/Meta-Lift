import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:metalift_mobile/app/router/app_router.dart';
import 'package:metalift_mobile/core/config/app_config.dart';
import 'package:metalift_mobile/core/network/api_exception.dart';
import 'package:metalift_mobile/features/auth/presentation/login_controller.dart';
import 'package:metalift_mobile/features/health/data/health_repository.dart';
import 'package:metalift_mobile/shared/widgets/status_badge.dart';

/// Primary sign-in screen for Meta Lift mobile roles.
class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _identifierController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final FocusNode _passwordFocusNode = FocusNode();

  bool _checkingServer = false;
  HealthCheckResult? _serverStatus;
  String? _serverError;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(_checkBackendLiveness());
    });
  }

  @override
  void dispose() {
    _identifierController.dispose();
    _passwordController.dispose();
    _passwordFocusNode.dispose();
    super.dispose();
  }

  Future<void> _checkBackendLiveness() async {
    if (_checkingServer) {
      return;
    }
    setState(() {
      _checkingServer = true;
      _serverError = null;
    });
    try {
      final result = await ref.read(healthRepositoryProvider).checkLiveness();
      if (!mounted) {
        return;
      }
      setState(() {
        _serverStatus = result;
      });
    } on ApiException catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _serverStatus = null;
        _serverError = error.message;
      });
    } finally {
      if (mounted) {
        setState(() {
          _checkingServer = false;
        });
      }
    }
  }

  Future<void> _handleSubmit() async {
    FocusScope.of(context).unfocus();
    final isValid = _formKey.currentState?.validate() ?? false;
    if (!isValid) {
      return;
    }
    await ref
        .read(loginControllerProvider.notifier)
        .submit(
          identifier: _identifierController.text,
          password: _passwordController.text,
        );
  }

  void _showInfoDialog({required String title, required String message}) {
    unawaited(
      showDialog<void>(
        context: context,
        builder: (BuildContext dialogContext) {
          return AlertDialog(
            title: Text(title),
            content: Text(message),
            actions: <Widget>[
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(),
                child: const Text('Đóng'),
              ),
            ],
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final loginState = ref.watch(loginControllerProvider);
    final config = ref.watch(appConfigProvider);
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return GestureDetector(
      onTap: () => FocusScope.of(context).unfocus(),
      child: Scaffold(
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    _LoginHeader(config: config),
                    const SizedBox(height: 24),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Form(
                          key: _formKey,
                          child: AutofillGroup(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: <Widget>[
                                Text(
                                  'Đăng nhập hệ thống',
                                  style: theme.textTheme.titleLarge?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Dành cho Sale, Kỹ thuật, Khách hàng và Quản trị viên.',
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    color: colorScheme.onSurfaceVariant,
                                  ),
                                ),
                                const SizedBox(height: 20),
                                TextFormField(
                                  controller: _identifierController,
                                  enabled: !loginState.isSubmitting,
                                  textInputAction: TextInputAction.next,
                                  autofillHints: const <String>[
                                    AutofillHints.username,
                                  ],
                                  decoration: const InputDecoration(
                                    labelText: 'Số điện thoại hoặc tài khoản',
                                    hintText: 'Ví dụ: 0901234567',
                                    prefixIcon: Icon(Icons.person_outline),
                                  ),
                                  onChanged: (_) => ref
                                      .read(loginControllerProvider.notifier)
                                      .clearFeedback(),
                                  onFieldSubmitted: (_) =>
                                      _passwordFocusNode.requestFocus(),
                                  validator: (String? value) {
                                    final trimmed = value?.trim() ?? '';
                                    if (trimmed.isEmpty) {
                                      return 'Vui lòng nhập số điện thoại hoặc tài khoản.';
                                    }
                                    return null;
                                  },
                                ),
                                const SizedBox(height: 16),
                                TextFormField(
                                  controller: _passwordController,
                                  focusNode: _passwordFocusNode,
                                  enabled: !loginState.isSubmitting,
                                  obscureText: loginState.obscurePassword,
                                  textInputAction: TextInputAction.done,
                                  autofillHints: const <String>[
                                    AutofillHints.password,
                                  ],
                                  decoration: InputDecoration(
                                    labelText: 'Mật khẩu',
                                    prefixIcon: const Icon(Icons.lock_outline),
                                    suffixIcon: IconButton(
                                      tooltip: loginState.obscurePassword
                                          ? 'Hiện mật khẩu'
                                          : 'Ẩn mật khẩu',
                                      onPressed: () => ref
                                          .read(
                                            loginControllerProvider.notifier,
                                          )
                                          .togglePasswordVisibility(),
                                      icon: Icon(
                                        loginState.obscurePassword
                                            ? Icons.visibility_outlined
                                            : Icons.visibility_off_outlined,
                                      ),
                                    ),
                                  ),
                                  onChanged: (_) => ref
                                      .read(loginControllerProvider.notifier)
                                      .clearFeedback(),
                                  onFieldSubmitted: (_) =>
                                      unawaited(_handleSubmit()),
                                  validator: (String? value) {
                                    final raw = value ?? '';
                                    if (raw.isEmpty) {
                                      return 'Vui lòng nhập mật khẩu.';
                                    }
                                    if (raw.length < 6) {
                                      return 'Mật khẩu phải có ít nhất 6 ký tự.';
                                    }
                                    return null;
                                  },
                                ),
                                const SizedBox(height: 8),
                                Align(
                                  alignment: Alignment.centerRight,
                                  child: TextButton(
                                    onPressed: loginState.isSubmitting
                                        ? null
                                        : () => _showInfoDialog(
                                            title: 'Quên mật khẩu',
                                            message: 'Vui lòng liên hệ Quản trị viên Meta Lift để cấp lại thông tin đăng nhập.',
                                          ),
                                    child: const Text('Quên mật khẩu?'),
                                  ),
                                ),
                                if (loginState.feedbackMessage !=
                                    null) ...<Widget>[
                                  const SizedBox(height: 8),
                                  _FeedbackBanner(
                                    message: loginState.feedbackMessage!,
                                    isError: loginState.isError,
                                    traceId: loginState.traceId,
                                  ),
                                ],
                                const SizedBox(height: 16),
                                SizedBox(
                                  height: 48,
                                  child: FilledButton(
                                    onPressed: loginState.isSubmitting
                                        ? null
                                        : () => unawaited(_handleSubmit()),
                                    child: loginState.isSubmitting
                                        ? const SizedBox(
                                            width: 20,
                                            height: 20,
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2,
                                            ),
                                          )
                                        : const Text('Đăng nhập'),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Wrap(
                      alignment: WrapAlignment.center,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 4,
                      children: <Widget>[
                        Text(
                          'Khách hàng mới?',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                        TextButton(
                          onPressed: () => _showInfoDialog(
                            title: 'Đăng ký tài khoản Khách hàng',
                            message: 'Luồng xác minh OTP cho Khách hàng (POST /api/v1/guest/registrations) đang chờ triển khai trên Backend.',
                          ),
                          child: const Text('Đăng ký theo dõi dự án'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    _ServerStatusStrip(
                      isChecking: _checkingServer,
                      status: _serverStatus,
                      errorMessage: _serverError,
                      onRetry: () => unawaited(_checkBackendLiveness()),
                      onOpenDiagnostics: () =>
                          unawaited(context.push(AppRoutes.health)),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _LoginHeader extends StatelessWidget {
  const _LoginHeader({required this.config});

  final AppConfig config;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    return Column(
      children: <Widget>[
        Container(
          width: 60,
          height: 60,
          decoration: BoxDecoration(
            color: colorScheme.primary,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Icon(
            Icons.elevator_outlined,
            size: 32,
            color: colorScheme.onPrimary,
          ),
        ),
        const SizedBox(height: 12),
        Text(
          'Meta Lift',
          style: theme.textTheme.headlineMedium?.copyWith(
            fontWeight: FontWeight.w800,
            letterSpacing: -0.5,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Quản lý tư vấn, khảo sát & bảo trì thang máy',
          textAlign: TextAlign.center,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: colorScheme.onSurfaceVariant,
          ),
        ),
        if (!config.isProduction) ...<Widget>[
          const SizedBox(height: 10),
          StatusBadge(
            label: config.environment.name.toUpperCase(),
            backgroundColor: colorScheme.primaryContainer,
            foregroundColor: colorScheme.onPrimaryContainer,
          ),
        ],
      ],
    );
  }
}

class _FeedbackBanner extends StatelessWidget {
  const _FeedbackBanner({
    required this.message,
    required this.isError,
    this.traceId,
  });

  final String message;
  final bool isError;
  final String? traceId;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final background = isError
        ? colorScheme.errorContainer
        : colorScheme.secondaryContainer;
    final foreground = isError
        ? colorScheme.onErrorContainer
        : colorScheme.onSecondaryContainer;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(
            isError ? Icons.error_outline : Icons.info_outline,
            size: 20,
            color: foreground,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  message,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: foreground,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                if (traceId != null && traceId!.isNotEmpty) ...<Widget>[
                  const SizedBox(height: 4),
                  Text(
                    'Trace ID: $traceId',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: foreground,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ServerStatusStrip extends StatelessWidget {
  const _ServerStatusStrip({
    required this.isChecking,
    required this.status,
    required this.errorMessage,
    required this.onRetry,
    required this.onOpenDiagnostics,
  });

  final bool isChecking;
  final HealthCheckResult? status;
  final String? errorMessage;
  final VoidCallback onRetry;
  final VoidCallback onOpenDiagnostics;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final String summaryText;
    final Color dotColor;
    if (isChecking) {
      summaryText = 'Đang kiểm tra kết nối máy chủ...';
      dotColor = colorScheme.outline;
    } else if (status != null) {
      summaryText = 'Máy chủ: ${status!.status} (${status!.businessCode})';
      dotColor = Colors.green.shade600;
    } else if (errorMessage != null) {
      summaryText = 'Máy chủ chưa kết nối được';
      dotColor = colorScheme.error;
    } else {
      summaryText = 'Chưa kiểm tra trạng thái máy chủ';
      dotColor = colorScheme.outline;
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: Row(
          children: <Widget>[
            Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(
                color: dotColor,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(summaryText, style: theme.textTheme.bodySmall),
            ),
            IconButton(
              tooltip: 'Kiểm tra lại',
              onPressed: isChecking ? null : onRetry,
              icon: const Icon(Icons.refresh, size: 18),
            ),
            TextButton(
              onPressed: onOpenDiagnostics,
              child: const Text('Chi tiết'),
            ),
          ],
        ),
      ),
    );
  }
}
