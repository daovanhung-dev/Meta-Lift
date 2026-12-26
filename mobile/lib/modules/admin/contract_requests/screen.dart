import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:metalift_mobile/modules/admin/contract_requests/controller.dart';
import 'package:metalift_mobile/modules/admin/shared/widgets.dart';

/// Hiển thị hàng chờ hợp đồng và ghi nhận quyết định của Admin.
class AdminContractRequestsScreen extends StatefulWidget {
  /// Tạo màn hàng chờ hợp đồng.
  const AdminContractRequestsScreen({required this.controller, super.key});

  /// Controller đọc và gửi quyết định qua API Admin.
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
    _load();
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

  Future<String?> _askReason(String title) async {
    final controller = TextEditingController();
    final reason = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: TextField(
          controller: controller,
          autofocus: true,
          maxLines: 4,
          decoration: const InputDecoration(
            labelText: 'Lý do *',
            hintText: 'Nêu thông tin cần bổ sung hoặc lý do từ chối.',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Hủy'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, controller.text.trim()),
            child: const Text('Tiếp tục'),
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
        builder: (context) => AlertDialog(
          title: const Text('Duyệt yêu cầu hợp đồng?'),
          content: Text(
            'Yêu cầu của ${request['customerName'] ?? 'khách hàng'} sẽ được chuyển sang bước ký.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Xem lại'),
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
      );
      if (reason == null) return;
      if (reason.isEmpty) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Nhập lý do trước khi tiếp tục.')),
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
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Đã lưu quyết định hợp đồng.')),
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
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AdminDesignColors.background,
    body: AdminPageContainer(
      children: [
        AdminDetailHeader(
          onBack: () => context.pop(),
          trailing: IconButton(
            tooltip: 'Tải lại',
            onPressed: _loading ? null : _load,
            icon: const Icon(Icons.refresh),
          ),
        ),
        const SizedBox(height: 18),
        const Text(
          'Duyệt hợp đồng',
          style: TextStyle(
            color: AdminDesignColors.text,
            fontSize: 28,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 6),
        const Text(
          'Kiểm tra hồ sơ và quyết định trước khi Sale lập lịch ký.',
          style: TextStyle(color: AdminDesignColors.secondaryText, height: 1.4),
        ),
        if (_error != null) ...[
          const SizedBox(height: 14),
          AdminCard(
            child: Text(
              _error!,
              style: const TextStyle(color: AdminDesignColors.danger),
            ),
          ),
        ],
        if (_loading && _requests.isEmpty)
          const AdminStateMessage(
            message: 'Đang tải yêu cầu hợp đồng…',
            isLoading: true,
          )
        else if (_requests.isEmpty)
          AdminStateMessage(
            message: _error == null
                ? 'Không có yêu cầu hợp đồng đang chờ.'
                : 'Không tải được hàng chờ hợp đồng.',
            onRetry: _error == null ? null : _load,
          )
        else ...[
          const SizedBox(height: 20),
          AdminSectionHeader(
            title: 'Đang chờ quyết định',
            trailing: '${_requests.length} hồ sơ',
          ),
          const SizedBox(height: 10),
          for (final request in _requests) ...[
            _ContractRequestCard(
              request: request,
              isBusy: _busyRequestId == request['requestId'],
              hasBusyRequest: _busyRequestId != null,
              onDecision: (decision) => _decide(request, decision),
            ),
            const SizedBox(height: 10),
          ],
        ],
      ],
    ),
  );
}

/// Card hiển thị thông tin đã che CCCD và các quyết định có phân quyền.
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
    final sale = request['sale'] is Map
        ? (request['sale']! as Map).map(
            (key, value) => MapEntry(key.toString(), value),
          )
        : const <String, Object?>{};
    return AdminCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  request['customerName']?.toString() ?? 'Khách hàng',
                  style: const TextStyle(
                    color: AdminDesignColors.text,
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const AdminStatusBadge(
                label: 'Chờ duyệt',
                kind: AdminStatusKind.warning,
              ),
            ],
          ),
          const SizedBox(height: 10),
          _RequestDetail(label: 'Dịch vụ', value: request['serviceName']),
          _RequestDetail(label: 'Sale', value: sale['displayName']),
          _RequestDetail(label: 'CCCD', value: request['nationalIdMasked']),
          _RequestDetail(label: 'Gửi lúc', value: request['submittedAt']),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              FilledButton.icon(
                onPressed: hasBusyRequest ? null : () => onDecision('APPROVE'),
                icon: isBusy
                    ? const SizedBox.square(
                        dimension: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.check_rounded),
                label: const Text('Duyệt'),
              ),
              OutlinedButton(
                onPressed: hasBusyRequest
                    ? null
                    : () => onDecision('REQUEST_CHANGES'),
                child: const Text('Yêu cầu bổ sung'),
              ),
              OutlinedButton(
                onPressed: hasBusyRequest ? null : () => onDecision('REJECT'),
                child: const Text('Từ chối'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Một hàng thông tin hợp đồng với dữ liệu rỗng được diễn đạt rõ.
class _RequestDetail extends StatelessWidget {
  const _RequestDetail({required this.label, required this.value});

  final String label;
  final Object? value;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: Text(
      '$label: ${value == null || value.toString().isEmpty ? 'Chưa có' : value}',
      style: const TextStyle(color: AdminDesignColors.secondaryText),
    ),
  );
}
