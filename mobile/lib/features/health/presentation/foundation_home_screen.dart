import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:metalift_mobile/core/config/app_config.dart';
import 'package:metalift_mobile/core/network/api_exception.dart';
<<<<<<< HEAD
import 'package:metalift_mobile/features/health/data/health_model.dart';
import 'package:metalift_mobile/features/health/presentation/health_view_model.dart';
import 'package:metalift_mobile/shared/widgets/status_badge.dart';

/// Màn hình hiển thị cấu hình ứng dụng và kết quả kiểm tra backend.
class FoundationHomeScreen extends ConsumerWidget {
  const FoundationHomeScreen({super.key});

  /// Đọc state từ ViewModel và hiển thị kết quả tương ứng.
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final config = ref.watch(appConfigProvider);
    final healthState = ref.watch(healthViewModelProvider);
    final healthViewModel = ref.read(healthViewModelProvider.notifier);
=======
import 'package:metalift_mobile/features/health/data/health_repository.dart';
import 'package:metalift_mobile/shared/widgets/status_badge.dart';

/// Minimal foundation screen displaying runtime config and backend health diagnostics.
class FoundationHomeScreen extends ConsumerStatefulWidget {
  const FoundationHomeScreen({super.key});

  @override
  ConsumerState<FoundationHomeScreen> createState() =>
      _FoundationHomeScreenState();
}

class _FoundationHomeScreenState extends ConsumerState<FoundationHomeScreen> {
  bool _isChecking = false;
  HealthCheckResult? _lastResult;
  ApiException? _lastError;

  Future<void> _runHealthCheck({required bool readiness}) async {
    setState(() {
      _isChecking = true;
      _lastError = null;
    });

    try {
      final repo = ref.read(healthRepositoryProvider);
      final result = readiness
          ? await repo.checkReadiness()
          : await repo.checkLiveness();
      if (!mounted) {
        return;
      }
      setState(() {
        _lastResult = result;
      });
    } on ApiException catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _lastResult = null;
        _lastError = error;
      });
    } finally {
      if (mounted) {
        setState(() {
          _isChecking = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final config = ref.watch(appConfigProvider);
>>>>>>> 44f67b6 (feat(mobile): build app codebase)
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Meta Lift Mobile')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: <Widget>[
<<<<<<< HEAD
          // Thông tin cấu hình dùng để kiểm tra app đang kết nối domain nào.
=======
>>>>>>> 44f67b6 (feat(mobile): build app codebase)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: <Widget>[
                      Text(
                        'Cấu hình nền tảng',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      StatusBadge(
                        label: config.environment.name.toUpperCase(),
                        backgroundColor: colorScheme.primaryContainer,
                        foregroundColor: colorScheme.onPrimaryContainer,
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text('API Base URL: ${config.apiBaseUrl}'),
                  const SizedBox(height: 4),
                  Text('Connect timeout: ${config.connectTimeoutMs} ms'),
                  const SizedBox(height: 4),
                  Text('Receive timeout: ${config.receiveTimeoutMs} ms'),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
<<<<<<< HEAD
          // Người dùng chọn kiểm tra tiến trình server hoặc kết nối database.
=======
>>>>>>> 44f67b6 (feat(mobile): build app codebase)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    'Kiểm tra kết nối Backend',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 12,
                    runSpacing: 8,
                    children: <Widget>[
                      FilledButton(
<<<<<<< HEAD
                        onPressed: healthState.isChecking
                            ? null
                            : () => healthViewModel.check(),
                        child: const Text('Kiểm tra /health/live'),
                      ),
                      OutlinedButton(
                        onPressed: healthState.isChecking
                            ? null
                            : () => healthViewModel.check(readiness: true),
=======
                        onPressed: _isChecking
                            ? null
                            : () => _runHealthCheck(readiness: false),
                        child: const Text('Kiểm tra /health/live'),
                      ),
                      OutlinedButton(
                        onPressed: _isChecking
                            ? null
                            : () => _runHealthCheck(readiness: true),
>>>>>>> 44f67b6 (feat(mobile): build app codebase)
                        child: const Text('Kiểm tra /health/ready'),
                      ),
                    ],
                  ),
<<<<<<< HEAD
                  // View tự hiển thị loading, kết quả và lỗi theo state nhận được.
                  if (healthState.isChecking) ...<Widget>[
                    const SizedBox(height: 16),
                    const LinearProgressIndicator(),
                  ],
                  if (healthState.result != null) ...<Widget>[
                    const SizedBox(height: 16),
                    _ResultDetails(result: healthState.result!),
                  ],
                  if (healthState.error != null) ...<Widget>[
                    const SizedBox(height: 16),
                    _ErrorDetails(error: healthState.error!),
=======
                  if (_isChecking) ...<Widget>[
                    const SizedBox(height: 16),
                    const LinearProgressIndicator(),
                  ],
                  if (_lastResult != null) ...<Widget>[
                    const SizedBox(height: 16),
                    _ResultDetails(result: _lastResult!),
                  ],
                  if (_lastError != null) ...<Widget>[
                    const SizedBox(height: 16),
                    _ErrorDetails(error: _lastError!),
>>>>>>> 44f67b6 (feat(mobile): build app codebase)
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ResultDetails extends StatelessWidget {
  const _ResultDetails({required this.result});

  final HealthCheckResult result;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        StatusBadge(
          label: '${result.businessCode} • ${result.status}',
          backgroundColor: colorScheme.secondaryContainer,
          foregroundColor: colorScheme.onSecondaryContainer,
        ),
        const SizedBox(height: 8),
        Text('Endpoint: ${result.endpoint}'),
        Text('Thông báo: ${result.message}'),
        Text('Trace ID: ${result.traceId}'),
      ],
    );
  }
}

class _ErrorDetails extends StatelessWidget {
  const _ErrorDetails({required this.error});

  final ApiException error;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        StatusBadge(
          label: error.businessCode,
          backgroundColor: colorScheme.errorContainer,
          foregroundColor: colorScheme.onErrorContainer,
        ),
        const SizedBox(height: 8),
        Text('Lỗi: ${error.message}'),
        if (error.traceId != null) Text('Trace ID: ${error.traceId}'),
      ],
    );
  }
}
