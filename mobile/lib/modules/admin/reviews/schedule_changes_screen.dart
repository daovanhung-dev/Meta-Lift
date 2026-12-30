import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:metalift_mobile/design_system/design_system.dart';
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
    unawaited(_load());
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
    final decided = await showMlGlassSheet<bool>(
      context: context,
      title: 'Chi tiết yêu cầu đổi / hủy lịch',
      subtitle: 'Duyệt đổi lịch sẽ tự động thay lịch cũ và cập nhật nhắc lịch.',
      builder: (_) => _ScheduleChangeDetailSheet(
        controller: widget.controller,
        requestId: requestId,
      ),
    );
    if (decided == true && mounted) {
      showMlToast(
        context,
        'Đã xử lý yêu cầu đổi/hủy lịch.',
        kind: MlStatusKind.success,
      );
      await _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    return MlPageScaffold(
      title: 'Yêu cầu đổi / hủy lịch',
      subtitle:
          'Duyệt đổi lịch sẽ tự động thay lịch cũ và hủy chuỗi nhắc lịch cũ.',
      onBack: () => context.pop(),
      onRefresh: _load,
      actions: [
        MlIconChip(
          icon: Icons.refresh_rounded,
          tooltip: 'Làm mới',
          onPressed: _loading ? null : _load,
        ),
      ],
      children: [
        MlSegmentedControl<String>(
          options: const [
            MlSegmentOption(value: 'PENDING', label: 'Chờ duyệt'),
            MlSegmentOption(value: 'ALL', label: 'Tất cả'),
          ],
          selected: _filter,
          onChanged: (value) {
            setState(() => _filter = value);
            unawaited(_load());
          },
        ),
        const SizedBox(height: MlSpacing.lg),
        if (_loading && _items.isEmpty)
          const MlLoadingState(label: 'Đang tải danh sách yêu cầu đổi lịch…')
        else if (_error != null && _items.isEmpty)
          MlErrorState(message: _error!, onRetry: _load)
        else if (_items.isEmpty)
          const MlEmptyState(
            title: 'Không có yêu cầu đổi lịch',
            message: 'Các yêu cầu đổi hoặc hủy lịch từ kỹ thuật sẽ xuất hiện tại đây.',
            icon: Icons.event_busy_outlined,
          )
        else
          for (final item in _items) ...[
            _ScheduleChangeCard(
              item: item,
              onTap: () => _openDetail((item['requestId'] ?? '').toString()),
            ),
            const SizedBox(height: MlSpacing.sm),
          ],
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
    final theme = context.ml;
    final colors = theme.colors;
    final requester = item['requester'] is Map
        ? adminJsonMap(item['requester'])
        : const <String, Object?>{};
    final requesterName =
        adminOptionalString(requester['displayName']) ?? 'Kỹ thuật';
    final action = (item['requestedAction'] ?? '').toString();
    final status = (item['status'] ?? '').toString();
    final requestedAt = adminOptionalString(item['requestedAt']);

    return MlCard(
      onTap: onTap,
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: action == 'CANCEL' ? colors.errorSoft : colors.warningSoft,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              action == 'CANCEL'
                  ? Icons.event_busy_outlined
                  : Icons.event_repeat_outlined,
              size: 20,
              color: action == 'CANCEL' ? colors.error : colors.warning,
            ),
          ),
          const SizedBox(width: MlSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${action == 'CANCEL' ? 'Hủy lịch' : 'Đổi lịch'} • $requesterName',
                  style: theme.typography.subheadEmphasized.copyWith(
                    color: colors.label,
                  ),
                ),
                if (requestedAt != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    'Gửi lúc: ${adminFormatDate(requestedAt)}',
                    style: theme.typography.caption1.tabular.copyWith(
                      color: colors.secondaryLabel,
                    ),
                  ),
                ],
              ],
            ),
          ),
          MlStatusBadge(
            label: _statusLabel(status),
            kind: status == 'PENDING'
                ? MlStatusKind.warning
                : status == 'APPROVED'
                ? MlStatusKind.success
                : MlStatusKind.error,
          ),
        ],
      ),
    );
  }
}

class _ScheduleChangeDetailSheet extends StatefulWidget {
  const _ScheduleChangeDetailSheet({
    required this.controller,
    required this.requestId,
  });

  final AdminReviewsController controller;
  final String requestId;

  @override
  State<_ScheduleChangeDetailSheet> createState() =>
      _ScheduleChangeDetailSheetState();
}

class _ScheduleChangeDetailSheetState
    extends State<_ScheduleChangeDetailSheet> {
  final _reasonController = TextEditingController();
  AdminJson? _detail;
  bool _loading = true;
  bool _submitting = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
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

    if (_loading) {
      return const MlLoadingState(label: 'Đang tải chi tiết yêu cầu…');
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (detail != null) ...[
          MlInsetGroup(
            children: [
              MlKeyValueRow(
                label: 'Loại yêu cầu',
                value: action == 'CANCEL' ? 'Hủy lịch' : 'Đổi lịch',
              ),
              MlKeyValueRow(
                label: 'Lịch cũ',
                value:
                    '${adminFormatDate(adminOptionalString(original['scheduledAt']))} (${original['purpose'] ?? '—'})',
              ),
              if (detail['requestedDateTime'] != null)
                MlKeyValueRow(
                  label: 'Lịch đề nghị mới',
                  value: adminFormatDate(
                    adminOptionalString(detail['requestedDateTime']),
                  ),
                ),
              MlKeyValueRow(
                label: 'Trạng thái',
                value: _statusLabel(status),
              ),
            ],
          ),
          const SizedBox(height: MlSpacing.md),
          MlBanner(
            title: 'Lý do kỹ thuật',
            message: '${detail['reason'] ?? '—'}',
            kind: MlStatusKind.info,
          ),
          if (isPending) ...[
            const SizedBox(height: MlSpacing.md),
            MlTextField(
              controller: _reasonController,
              label: 'Ghi chú quyết định (tùy chọn)',
              minLines: 2,
              maxLines: 3,
            ),
          ],
        ],
        if (_error != null) ...[
          const SizedBox(height: MlSpacing.md),
          MlBanner(message: _error!, kind: MlStatusKind.error),
        ],
        const SizedBox(height: MlSpacing.lg),
        if (isPending)
          Row(
            children: [
              Expanded(
                child: MlButton(
                  label: 'Từ chối',
                  variant: MlButtonVariant.destructive,
                  onPressed: _submitting ? null : () => _decide('REJECT'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                flex: 2,
                child: MlButton(
                  label: 'Duyệt yêu cầu',
                  icon: Icons.check_rounded,
                  isBusy: _submitting,
                  onPressed: () => _decide('APPROVE'),
                ),
              ),
            ],
          )
        else
          MlButton(
            label: 'Đóng',
            variant: MlButtonVariant.secondary,
            expand: true,
            onPressed: () => Navigator.pop(context, false),
          ),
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
