import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:metalift_mobile/design_system/design_system.dart';
import 'package:metalift_mobile/modules/admin/contract_requests/controller.dart';
import 'package:metalift_mobile/modules/admin/shared/widgets.dart';

/// Hiển thị hàng chờ duyệt hợp đồng và ghi nhận quyết định của Admin.
class AdminContractRequestsScreen extends StatefulWidget {
  /// Tạo màn hàng chờ hợp đồng.
  const AdminContractRequestsScreen({required this.controller, super.key});

  final AdminContractRequestsController controller;

  @override
  State<AdminContractRequestsScreen> createState() =>
      _AdminContractRequestsScreenState();
}

class _AdminContractRequestsScreenState
    extends State<AdminContractRequestsScreen> {
  List<Map<String, Object?>> _requests = const [];
  String? _error;
  String? _busyRequestId;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final requests = await widget.controller.loadPendingRequests();
      if (mounted) setState(() => _requests = requests);
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<String?> _askReason(String title, {bool isDestructive = false}) async {
    final controller = TextEditingController();
    final reason = await showDialog<String>(
      context: context,
      builder: (context) => MlAlertDialog(
        title: title,
        content: MlTextField(
          controller: controller,
          label: 'Lý do *',
          hint: 'Nêu thông tin cần bổ sung hoặc lý do từ chối.',
          maxLines: 4,
          minLines: 2,
        ),
        actions: [
          MlButton(
            label: 'Hủy',
            variant: MlButtonVariant.ghost,
            onPressed: () => Navigator.pop(context),
          ),
          MlButton(
            label: 'Tiếp tục',
            variant: isDestructive
                ? MlButtonVariant.destructive
                : MlButtonVariant.primary,
            onPressed: () => Navigator.pop(context, controller.text.trim()),
          ),
        ],
      ),
    );
    controller.dispose();
    return reason;
  }

  Future<void> _decide(Map<String, Object?> request, String decision) async {
    final requestId = request['requestId']?.toString() ?? '';
    if (requestId.isEmpty || _busyRequestId != null) return;
    String? reason;
    if (decision == 'APPROVE') {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => MlAlertDialog(
          title: 'Duyệt yêu cầu hợp đồng?',
          message:
              'Yêu cầu của ${request['customerName'] ?? 'khách hàng'} sẽ được chuyển sang bước ký.',
          actions: [
            MlButton(
              label: 'Xem lại',
              variant: MlButtonVariant.ghost,
              onPressed: () => Navigator.pop(context, false),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Duyệt'),
            ),
          ],
        ),
      );
      if (confirmed != true) return;
    } else {
      reason = await _askReason(
        decision == 'REJECT' ? 'Từ chối yêu cầu' : 'Yêu cầu bổ sung hồ sơ',
        isDestructive: decision == 'REJECT',
      );
      if (reason == null) return;
      if (reason.isEmpty) {
        if (mounted) {
          showMlToast(
            context,
            'Nhập lý do trước khi tiếp tục.',
            kind: MlStatusKind.warning,
          );
        }
        return;
      }
    }
    setState(() {
      _busyRequestId = requestId;
      _error = null;
    });
    try {
      await widget.controller.decide(
        requestId: requestId,
        decision: decision,
        reason: reason,
      );
      if (mounted) {
        showMlToast(
          context,
          'Đã lưu quyết định hợp đồng.',
          kind: MlStatusKind.success,
        );
      }
      await _load();
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _busyRequestId = null);
    }
  }

  @override
  Widget build(BuildContext context) => MlPageScaffold(
    title: 'Duyệt hợp đồng',
    subtitle: 'Kiểm tra hồ sơ pháp lý và phê duyệt trước khi Sale lập lịch ký.',
    onBack: () => context.pop(),
    onRefresh: _load,
    actions: [
      MlIconChip(
        icon: Icons.refresh_rounded,
        tooltip: 'Tải lại',
        onPressed: _loading ? null : _load,
      ),
    ],
    children: [
      if (_error != null) ...[
        MlBanner(message: _error!, kind: MlStatusKind.error),
        const SizedBox(height: MlSpacing.md),
      ],
      if (_loading && _requests.isEmpty)
        const MlLoadingState(label: 'Đang tải yêu cầu hợp đồng…')
      else if (_requests.isEmpty)
        MlEmptyState(
          title: 'Hàng chờ trống',
          message: _error == null
              ? 'Không có yêu cầu hợp đồng nào đang chờ duyệt.'
              : 'Không tải được hàng chờ hợp đồng.',
          icon: Icons.description_outlined,
          actionLabel: _error == null ? null : 'Thử lại',
          onAction: _error == null ? null : _load,
        )
      else ...[
        MlSectionHeader(
          'Đang chờ quyết định',
          trailingText: '${_requests.length} hồ sơ',
        ),
        for (final request in _requests) ...[
          _ContractRequestCard(
            request: request,
            isBusy: _busyRequestId == request['requestId'],
            hasBusyRequest: _busyRequestId != null,
            onDecision: (decision) => _decide(request, decision),
          ),
          const SizedBox(height: MlSpacing.md),
        ],
      ],
    ],
  );
}

class _ContractRequestCard extends StatelessWidget {
  const _ContractRequestCard({
    required this.request,
    required this.isBusy,
    required this.hasBusyRequest,
    required this.onDecision,
  });

  final Map<String, Object?> request;
  final bool isBusy;
  final bool hasBusyRequest;
  final ValueChanged<String> onDecision;

  @override
  Widget build(BuildContext context) {
    final theme = context.ml;
    final colors = theme.colors;
    final sale = request['sale'] is Map
        ? (request['sale']! as Map).map(
            (key, value) => MapEntry(key.toString(), value),
          )
        : const <String, Object?>{};
    final submittedAt = request['submittedAt']?.toString();

    return MlCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  request['customerName']?.toString() ?? 'Khách hàng',
                  style: theme.typography.headline.copyWith(
                    color: colors.label,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              const MlStatusBadge(
                label: 'Chờ duyệt',
                kind: MlStatusKind.warning,
              ),
            ],
          ),
          const SizedBox(height: MlSpacing.md),
          MlInsetGroup(
            children: [
              MlKeyValueRow(
                label: 'Dịch vụ',
                value: _displayOrEmpty(request['serviceName']),
              ),
              MlKeyValueRow(
                label: 'Sale phụ trách',
                value: _displayOrEmpty(sale['displayName']),
              ),
              MlKeyValueRow(
                label: 'CCCD',
                value: _displayOrEmpty(request['nationalIdMasked']),
              ),
              MlKeyValueRow(
                label: 'Gửi lúc',
                value: submittedAt == null || submittedAt.isEmpty
                    ? 'Chưa có'
                    : adminFormatDate(submittedAt),
              ),
            ],
          ),
          const SizedBox(height: MlSpacing.md),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              FilledButton.icon(
                onPressed: hasBusyRequest ? null : () => onDecision('APPROVE'),
                icon: isBusy
                    ? SizedBox.square(
                        dimension: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: colors.onAccent,
                        ),
                      )
                    : const Icon(Icons.check_rounded, size: 18),
                label: const Text('Duyệt'),
              ),
              MlButton(
                label: 'Yêu cầu bổ sung',
                variant: MlButtonVariant.secondary,
                size: MlButtonSize.compact,
                onPressed: hasBusyRequest
                    ? null
                    : () => onDecision('REQUEST_CHANGES'),
              ),
              MlButton(
                label: 'Từ chối',
                variant: MlButtonVariant.destructive,
                size: MlButtonSize.compact,
                onPressed: hasBusyRequest ? null : () => onDecision('REJECT'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  String _displayOrEmpty(Object? value) =>
      value == null || value.toString().trim().isEmpty
      ? 'Chưa có'
      : value.toString();
}
