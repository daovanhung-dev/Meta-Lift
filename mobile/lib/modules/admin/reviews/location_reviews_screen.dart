import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:metalift_mobile/design_system/design_system.dart';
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
    unawaited(_load());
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
    final decided = await showMlGlassSheet<bool>(
      context: context,
      title: 'Chi tiết ngoại lệ vị trí GPS',
      subtitle: 'Kiểm tra khoảng cách thực tế và lý do kỹ thuật gửi lên.',
      builder: (_) => _LocationReviewDetailSheet(
        controller: widget.controller,
        siteVisitId: siteVisitId,
      ),
    );
    if (decided == true && mounted) {
      showMlToast(
        context,
        'Đã lưu quyết định rà soát vị trí GPS.',
        kind: MlStatusKind.success,
      );
      await _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    return MlPageScaffold(
      title: 'Rà soát vị trí GPS',
      subtitle:
          'Duyệt hoặc từ chối các lượt check-in thiếu GPS hoặc sai lệch khoảng cách.',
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
          const MlLoadingState(label: 'Đang tải danh sách rà soát vị trí…')
        else if (_error != null && _items.isEmpty)
          MlErrorState(message: _error!, onRetry: _load)
        else if (_items.isEmpty)
          const MlEmptyState(
            title: 'Không có ngoại lệ GPS',
            message: 'Chưa có lượt check-in nào cần rà soát vị trí.',
            icon: Icons.location_on_outlined,
          )
        else
          for (final item in _items) ...[
            _LocationReviewCard(
              item: item,
              onTap: () => _openDetail((item['siteVisitId'] ?? '').toString()),
            ),
            const SizedBox(height: MlSpacing.sm),
          ],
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
    final theme = context.ml;
    final colors = theme.colors;
    final technician = item['technician'] is Map
        ? adminJsonMap(item['technician'])
        : const <String, Object?>{};
    final techName =
        adminOptionalString(technician['displayName']) ?? 'Kỹ thuật';
    final gpsStatus = (item['gpsStatus'] ?? '').toString();
    final reviewStatus = (item['reviewStatus'] ?? '').toString();
    final distance = item['distanceMeters'];
    final visitedAt = adminOptionalString(item['visitedAt']);

    return MlCard(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              MlAvatar(initials: MlAvatar.initialsFrom(techName), size: 38),
              const SizedBox(width: MlSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      techName,
                      style: theme.typography.subheadEmphasized.copyWith(
                        color: colors.label,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'GPS: $gpsStatus${distance != null ? ' • $distance m' : ''}',
                      style: theme.typography.caption1.tabular.copyWith(
                        color: colors.secondaryLabel,
                      ),
                    ),
                  ],
                ),
              ),
              MlStatusBadge(
                label: _reviewStatusLabel(reviewStatus),
                kind: reviewStatus == 'PENDING'
                    ? MlStatusKind.warning
                    : reviewStatus == 'APPROVED' || reviewStatus == 'OVERRIDDEN'
                    ? MlStatusKind.success
                    : MlStatusKind.error,
              ),
            ],
          ),
          if (visitedAt != null) ...[
            const SizedBox(height: 8),
            Text(
              'Thời điểm đến: ${adminFormatDate(visitedAt)}',
              style: theme.typography.caption1.tabular.copyWith(
                color: colors.tertiaryLabel,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _LocationReviewDetailSheet extends StatefulWidget {
  const _LocationReviewDetailSheet({
    required this.controller,
    required this.siteVisitId,
  });

  final AdminReviewsController controller;
  final String siteVisitId;

  @override
  State<_LocationReviewDetailSheet> createState() =>
      _LocationReviewDetailSheetState();
}

class _LocationReviewDetailSheetState
    extends State<_LocationReviewDetailSheet> {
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

    if (_loading) {
      return const MlLoadingState(label: 'Đang tải chi tiết GPS…');
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (detail != null) ...[
          MlInsetGroup(
            children: [
              MlKeyValueRow(
                label: 'Công trình',
                value: '${site['address'] ?? '—'}',
              ),
              MlKeyValueRow(
                label: 'Trạng thái GPS',
                value: '${detail['gpsStatus'] ?? '—'}',
              ),
              if (detail['distanceMeters'] != null)
                MlKeyValueRow(
                  label: 'Khoảng cách',
                  value: '${detail['distanceMeters']} m',
                ),
              if (latest['accuracyMeters'] != null)
                MlKeyValueRow(
                  label: 'Độ chính xác GPS',
                  value: '${latest['accuracyMeters']} m',
                ),
              MlKeyValueRow(
                label: 'Trạng thái duyệt',
                value: _reviewStatusLabel(reviewStatus),
              ),
            ],
          ),
          if (latest['unavailableReason'] != null) ...[
            const SizedBox(height: MlSpacing.md),
            MlBanner(
              title: 'Lý do kỹ thuật báo',
              message: '${latest['unavailableReason']}',
              kind: MlStatusKind.warning,
            ),
          ],
          if (isPending) ...[
            const SizedBox(height: MlSpacing.md),
            MlTextField(
              controller: _reasonController,
              label: 'Ghi chú / Lý do quyết định',
              hint: 'Bắt buộc khi ghi đè hoặc từ chối vị trí.',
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
        if (isPending) ...[
          MlButton(
            label: 'Duyệt ngoại lệ',
            icon: Icons.check_rounded,
            isBusy: _submitting,
            expand: true,
            onPressed: () => _decide('APPROVE'),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: MlButton(
                  label: 'Ghi đè',
                  variant: MlButtonVariant.secondary,
                  onPressed: _submitting ? null : () => _decide('OVERRIDE'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: MlButton(
                  label: 'Từ chối',
                  variant: MlButtonVariant.destructive,
                  onPressed: _submitting ? null : () => _decide('REJECT'),
                ),
              ),
            ],
          ),
        ] else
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

String _reviewStatusLabel(String status) => switch (status.toUpperCase()) {
  'PENDING' => 'Chờ duyệt',
  'APPROVED' => 'Đã duyệt',
  'OVERRIDDEN' => 'Đã ghi đè',
  'REJECTED' => 'Từ chối',
  _ => status.isEmpty ? 'Không rõ' : status,
};
