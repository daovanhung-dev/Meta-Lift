import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:metalift_mobile/modules/admin/reviews/controller.dart';
import 'package:metalift_mobile/modules/admin/shared/model.dart';
import 'package:metalift_mobile/modules/admin/shared/widgets.dart';

/// Màn Admin xét duyệt yêu cầu đổi hoặc hủy lịch khảo sát của kỹ thuật viên.
class AdminScheduleChangeRequestsScreen extends StatefulWidget {
  /// Tạo màn duyệt yêu cầu đổi/hủy lịch.
  const AdminScheduleChangeRequestsScreen({
    required this.controller,
    super.key,
  });

  final AdminReviewsController controller;

  @override
  State<AdminScheduleChangeRequestsScreen> createState() =>
      _AdminScheduleChangeRequestsScreenState();
}

class _AdminScheduleChangeRequestsScreenState
    extends State<AdminScheduleChangeRequestsScreen> {
  List<AdminJson> _items = const [];
  String _filter = 'PENDING';
  bool _loading = true;
  String? _error;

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
      final rows = await widget.controller.loadScheduleChangeRequests(
        status: _filter == 'ALL' ? null : _filter,
      );
      if (mounted) setState(() => _items = rows);
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _openDetail(String requestId) async {
    final decided = await showDialog<bool>(
      context: context,
      builder: (_) => _ScheduleChangeDetailDialog(
        controller: widget.controller,
        requestId: requestId,
      ),
    );
    if (decided == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Đã xử lý yêu cầu đổi/hủy lịch.')),
      );
      await _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    return AdminPageContainer(
      children: [
        AdminDetailHeader(onBack: () => context.pop()),
        const SizedBox(height: 12),
        const Text(
          'Yêu cầu đổi / hủy lịch',
          style: TextStyle(
            color: AdminDesignColors.text,
            fontSize: 25,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 6),
        const Text(
          'Duyệt đổi lịch sẽ tự động thay lịch cũ và hủy chuỗi nhắc lịch cũ.',
          style: TextStyle(
            color: AdminDesignColors.secondaryText,
            fontSize: 12,
          ),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          children: [
            ChoiceChip(
              label: const Text('Chờ duyệt'),
              selected: _filter == 'PENDING',
              onSelected: (_) {
                setState(() => _filter = 'PENDING');
                _load();
              },
            ),
            ChoiceChip(
              label: const Text('Tất cả'),
              selected: _filter == 'ALL',
              onSelected: (_) {
                setState(() => _filter = 'ALL');
                _load();
              },
            ),
          ],
        ),
        const SizedBox(height: 14),
        if (_loading && _items.isEmpty)
          const AdminStateMessage(
            message: 'Đang tải danh sách yêu cầu đổi lịch…',
            isLoading: true,
          )
        else if (_error != null && _items.isEmpty)
          AdminStateMessage(message: _error!, onRetry: _load)
        else if (_items.isEmpty)
          const AdminStateMessage(
            message: 'Không có yêu cầu đổi hoặc hủy lịch nào.',
          )
        else
          for (final item in _items) ...[
            _ScheduleChangeCard(
              item: item,
              onTap: () => _openDetail((item['requestId'] ?? '').toString()),
            ),
            const SizedBox(height: 10),
          ],
        Align(
          alignment: Alignment.centerRight,
          child: TextButton.icon(
            onPressed: _load,
            icon: const Icon(Icons.refresh, size: 18),
            label: const Text('Làm mới'),
          ),
        ),
      ],
    );
  }
}

class _ScheduleChangeCard extends StatelessWidget {
  const _ScheduleChangeCard({required this.item, required this.onTap});

  final AdminJson item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final requester = item['requester'] is Map
        ? adminJsonMap(item['requester'])
        : const <String, Object?>{};
    final requesterName =
        adminOptionalString(requester['displayName']) ?? 'Kỹ thuật';
    final action = (item['requestedAction'] ?? '').toString();
    final status = (item['status'] ?? '').toString();
    final requestedAt = adminOptionalString(item['requestedAt']);
    return AdminCard(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '${action == 'CANCEL' ? 'Hủy lịch' : 'Đổi lịch'} • $requesterName',
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                  ),
                ),
              ),
              AdminStatusBadge(
                label: _statusLabel(status),
                kind: status == 'PENDING'
                    ? AdminStatusKind.warning
                    : status == 'APPROVED'
                    ? AdminStatusKind.success
                    : AdminStatusKind.danger,
              ),
            ],
          ),
          if (requestedAt != null) ...[
            const SizedBox(height: 5),
            Text(
              'Gửi lúc: ${adminFormatDate(requestedAt)}',
              style: const TextStyle(
                color: AdminDesignColors.secondaryText,
                fontSize: 11,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ScheduleChangeDetailDialog extends StatefulWidget {
  const _ScheduleChangeDetailDialog({
    required this.controller,
    required this.requestId,
  });

  final AdminReviewsController controller;
  final String requestId;

  @override
  State<_ScheduleChangeDetailDialog> createState() =>
      _ScheduleChangeDetailDialogState();
}

class _ScheduleChangeDetailDialogState
    extends State<_ScheduleChangeDetailDialog> {
  final _reasonController = TextEditingController();
  AdminJson? _detail;
  bool _loading = true;
  bool _submitting = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _reasonController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final data = await widget.controller.loadScheduleChangeRequestDetail(
        widget.requestId,
      );
      if (mounted) setState(() => _detail = data);
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _decide(String decision) async {
    final detail = _detail;
    if (detail == null) return;
    final action = (detail['requestedAction'] ?? '').toString();
    final original = detail['originalSchedule'] is Map
        ? adminJsonMap(detail['originalSchedule'])
        : const <String, Object?>{};
    final requestedDateTime = adminOptionalString(detail['requestedDateTime']);
    final purpose = adminOptionalString(original['purpose']);
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      await widget.controller.decideScheduleChange(
        requestId: widget.requestId,
        decision: decision,
        reason: _reasonController.text.trim().isEmpty
            ? (decision == 'APPROVE' ? 'Admin duyệt yêu cầu.' : 'Admin từ chối.')
            : _reasonController.text.trim(),
        replacementScheduledAt: decision == 'APPROVE' && action == 'RESCHEDULE'
            ? requestedDateTime
            : null,
        replacementPurpose: decision == 'APPROVE' && action == 'RESCHEDULE'
            ? (purpose ?? 'CONSTRUCTION_CHECK')
            : null,
      );
      if (mounted) Navigator.pop(context, true);
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final detail = _detail;
    final status = (detail?['status'] ?? '').toString();
    final isPending = status == 'PENDING';
    final action = (detail?['requestedAction'] ?? '').toString();
    final original = detail?['originalSchedule'] is Map
        ? adminJsonMap(detail!['originalSchedule'])
        : const <String, Object?>{};
    return AlertDialog(
      title: const Text('Chi tiết yêu cầu đổi / hủy lịch'),
      content: SizedBox(
        width: 440,
        child: _loading
            ? const SizedBox(
                height: 80,
                child: Center(child: CircularProgressIndicator()),
              )
            : SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (detail != null) ...[
                      Text(
                        'Loại yêu cầu: ${action == 'CANCEL' ? 'Hủy lịch' : 'Đổi lịch'}',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Lịch cũ: ${adminFormatDate(adminOptionalString(original['scheduledAt']))} (${original['purpose'] ?? '—'})',
                      ),
                      if (detail['requestedDateTime'] != null) ...[
                        const SizedBox(height: 4),
                        Text(
                          'Lịch đề nghị mới: ${adminFormatDate(adminOptionalString(detail['requestedDateTime']))}',
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ],
                      const SizedBox(height: 6),
                      Text('Lý do kỹ thuật: ${detail['reason'] ?? '—'}'),
                      const SizedBox(height: 6),
                      Text('Trạng thái: ${_statusLabel(status)}'),
                      if (isPending) ...[
                        const SizedBox(height: 12),
                        TextField(
                          controller: _reasonController,
                          minLines: 2,
                          maxLines: 3,
                          decoration: const InputDecoration(
                            labelText: 'Ghi chú quyết định (tùy chọn)',
                            border: OutlineInputBorder(),
                          ),
                        ),
                      ],
                    ],
                    if (_error != null) ...[
                      const SizedBox(height: 8),
                      Text(
                        _error!,
                        style: const TextStyle(color: AdminDesignColors.danger),
                      ),
                    ],
                  ],
                ),
              ),
      ),
      actions: [
        TextButton(
          onPressed: _submitting ? null : () => Navigator.pop(context, false),
          child: const Text('Đóng'),
        ),
        if (!_loading && isPending) ...[
          TextButton(
            onPressed: _submitting ? null : () => _decide('REJECT'),
            child: const Text(
              'Từ chối',
              style: TextStyle(color: AdminDesignColors.danger),
            ),
          ),
          FilledButton(
            onPressed: _submitting ? null : () => _decide('APPROVE'),
            child: Text(_submitting ? 'Đang gửi…' : 'Duyệt yêu cầu'),
          ),
        ],
      ],
    );
  }
}

String _statusLabel(String status) => switch (status.toUpperCase()) {
  'PENDING' => 'Chờ duyệt',
  'APPROVED' => 'Đã duyệt',
  'REJECTED' => 'Từ chối',
  _ => status.isEmpty ? 'Không rõ' : status,
};
