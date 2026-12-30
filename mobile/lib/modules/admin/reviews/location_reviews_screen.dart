import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:metalift_mobile/modules/admin/reviews/controller.dart';
import 'package:metalift_mobile/modules/admin/shared/model.dart';
import 'package:metalift_mobile/modules/admin/shared/widgets.dart';

/// Màn Admin rà soát và duyệt ngoại lệ vị trí GPS của kỹ thuật viên.
class AdminLocationReviewsScreen extends StatefulWidget {
  /// Tạo màn rà soát vị trí GPS.
  const AdminLocationReviewsScreen({required this.controller, super.key});

  final AdminReviewsController controller;

  @override
  State<AdminLocationReviewsScreen> createState() =>
      _AdminLocationReviewsScreenState();
}

class _AdminLocationReviewsScreenState
    extends State<AdminLocationReviewsScreen> {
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
      final rows = await widget.controller.loadLocationReviews(
        reviewStatus: _filter == 'ALL' ? null : _filter,
      );
      if (mounted) setState(() => _items = rows);
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _openDetail(String siteVisitId) async {
    final decided = await showDialog<bool>(
      context: context,
      builder: (_) => _LocationReviewDetailDialog(
        controller: widget.controller,
        siteVisitId: siteVisitId,
      ),
    );
    if (decided == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Đã lưu quyết định rà soát vị trí GPS.')),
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
          'Rà soát vị trí GPS',
          style: TextStyle(
            color: AdminDesignColors.text,
            fontSize: 25,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 6),
        const Text(
          'Duyệt hoặc từ chối các lượt check-in thiếu GPS hoặc sai lệch khoảng cách.',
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
            message: 'Đang tải danh sách rà soát vị trí…',
            isLoading: true,
          )
        else if (_error != null && _items.isEmpty)
          AdminStateMessage(message: _error!, onRetry: _load)
        else if (_items.isEmpty)
          const AdminStateMessage(
            message: 'Không có yêu cầu rà soát vị trí GPS nào.',
          )
        else
          for (final item in _items) ...[
            _LocationReviewCard(
              item: item,
              onTap: () => _openDetail((item['siteVisitId'] ?? '').toString()),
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

class _LocationReviewCard extends StatelessWidget {
  const _LocationReviewCard({required this.item, required this.onTap});

  final AdminJson item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final technician = item['technician'] is Map
        ? adminJsonMap(item['technician'])
        : const <String, Object?>{};
    final techName =
        adminOptionalString(technician['displayName']) ?? 'Kỹ thuật';
    final gpsStatus = (item['gpsStatus'] ?? '').toString();
    final reviewStatus = (item['reviewStatus'] ?? '').toString();
    final distance = item['distanceMeters'];
    final visitedAt = adminOptionalString(item['visitedAt']);
    return AdminCard(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  techName,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                  ),
                ),
              ),
              AdminStatusBadge(
                label: _reviewStatusLabel(reviewStatus),
                kind: reviewStatus == 'PENDING'
                    ? AdminStatusKind.warning
                    : reviewStatus == 'APPROVED' || reviewStatus == 'OVERRIDDEN'
                    ? AdminStatusKind.success
                    : AdminStatusKind.danger,
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'GPS: $gpsStatus${distance != null ? ' • Khoảng cách: $distance m' : ''}',
            style: const TextStyle(
              color: AdminDesignColors.secondaryText,
              fontSize: 12,
            ),
          ),
          if (visitedAt != null) ...[
            const SizedBox(height: 4),
            Text(
              'Thời điểm đến: ${adminFormatDate(visitedAt)}',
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

class _LocationReviewDetailDialog extends StatefulWidget {
  const _LocationReviewDetailDialog({
    required this.controller,
    required this.siteVisitId,
  });

  final AdminReviewsController controller;
  final String siteVisitId;

  @override
  State<_LocationReviewDetailDialog> createState() =>
      _LocationReviewDetailDialogState();
}

class _LocationReviewDetailDialogState
    extends State<_LocationReviewDetailDialog> {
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
      final data = await widget.controller.loadLocationReviewDetail(
        widget.siteVisitId,
      );
      if (mounted) setState(() => _detail = data);
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _decide(String decision) async {
    final reason = _reasonController.text.trim();
    if ((decision == 'REJECT' || decision == 'OVERRIDE') && reason.isEmpty) {
      setState(
        () => _error = 'Vui lòng nhập lý do khi ghi đè hoặc từ chối vị trí.',
      );
      return;
    }
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      await widget.controller.decideLocationReview(
        siteVisitId: widget.siteVisitId,
        decision: decision,
        reason: reason.isEmpty ? 'Admin đã xác minh ngoại lệ GPS.' : reason,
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
    final reviewStatus = (detail?['reviewStatus'] ?? '').toString();
    final isPending = reviewStatus == 'PENDING';
    final site = detail?['site'] is Map
        ? adminJsonMap(detail!['site'])
        : const <String, Object?>{};
    final checks = detail?['locationChecks'] is List
        ? adminJsonList(detail!['locationChecks'])
        : const <AdminJson>[];
    final latest = checks.isNotEmpty ? checks.last : const <String, Object?>{};
    return AlertDialog(
      title: const Text('Chi tiết ngoại lệ vị trí GPS'),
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
                      Text('Công trình: ${site['address'] ?? '—'}'),
                      const SizedBox(height: 4),
                      Text('Trạng thái GPS: ${detail['gpsStatus'] ?? '—'}'),
                      if (detail['distanceMeters'] != null)
                        Text('Khoảng cách: ${detail['distanceMeters']} m'),
                      if (latest['unavailableReason'] != null) ...[
                        const SizedBox(height: 6),
                        Text(
                          'Lý do kỹ thuật báo: ${latest['unavailableReason']}',
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ],
                      if (latest['accuracyMeters'] != null)
                        Text('Độ chính xác GPS: ${latest['accuracyMeters']} m'),
                      const SizedBox(height: 8),
                      Text(
                        'Trạng thái duyệt: ${_reviewStatusLabel(reviewStatus)}',
                      ),
                      if (isPending) ...[
                        const SizedBox(height: 12),
                        TextField(
                          controller: _reasonController,
                          minLines: 2,
                          maxLines: 3,
                          decoration: const InputDecoration(
                            labelText: 'Ghi chú / Lý do quyết định',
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
          OutlinedButton(
            onPressed: _submitting ? null : () => _decide('OVERRIDE'),
            child: const Text('Ghi đè'),
          ),
          FilledButton(
            onPressed: _submitting ? null : () => _decide('APPROVE'),
            child: Text(_submitting ? 'Đang gửi…' : 'Duyệt ngoại lệ'),
          ),
        ],
      ],
    );
  }
}

String _reviewStatusLabel(String status) => switch (status.toUpperCase()) {
  'PENDING' => 'Chờ duyệt',
  'APPROVED' => 'Đã duyệt',
  'OVERRIDDEN' => 'Đã ghi đè',
  'REJECTED' => 'Từ chối',
  _ => status.isEmpty ? 'Không rõ' : status,
};
