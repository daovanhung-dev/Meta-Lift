import 'dart:async';

import 'package:flutter/material.dart';
import 'package:metalift_mobile/design_system/design_system.dart';
import 'package:metalift_mobile/modules/customer/maintenance/controller.dart';
import 'package:metalift_mobile/modules/shared/workspace_data.dart';
import 'package:metalift_mobile/modules/shared/workspace_feature_screen.dart';

/// Danh sách công trình và lịch sử bảo trì thuộc tài khoản khách hàng.
class CustomerMaintenanceScreen extends StatelessWidget {
  const CustomerMaintenanceScreen({
    required this.controller,
    required this.onOpenProject,
    this.projectId,
    this.onOpenSchedule,
    super.key,
  });

  final CustomerMaintenanceController controller;
  final String? projectId;
  final ValueChanged<String> onOpenProject;
  final ValueChanged<String>? onOpenSchedule;

  @override
  Widget build(BuildContext context) {
    if (projectId == null) {
      return RoleFeatureScreen(
        controller: controller,
        title: 'Bảo trì',
        subtitle: 'Lịch hẹn, kỹ thuật phụ trách và kết quả bảo trì định kỳ.',
        screenId: 'G05',
        endpointKey: 'guest.projects',
        emptyMessage: 'Chưa có dữ liệu dự án được liên kết.',
        onOpenRecord: (row) {
          final id = WorkspaceData.idFrom(row, 'projectId');
          if (id.isNotEmpty) onOpenProject(id);
        },
      );
    }
    return _CustomerMaintenanceListView(
      controller: controller,
      projectId: projectId!,
      onOpenSchedule: onOpenSchedule,
    );
  }
}

class _CustomerMaintenanceListView extends StatefulWidget {
  const _CustomerMaintenanceListView({
    required this.controller,
    required this.projectId,
    this.onOpenSchedule,
  });

  final CustomerMaintenanceController controller;
  final String projectId;
  final ValueChanged<String>? onOpenSchedule;

  @override
  State<_CustomerMaintenanceListView> createState() =>
      _CustomerMaintenanceListViewState();
}

class _CustomerMaintenanceListViewState
    extends State<_CustomerMaintenanceListView> {
  bool _loading = true;
  String? _error;
  List<Map<String, Object?>> _records = const [];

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
    final model = await widget.controller.loadFeature(
      'guest.maintenance',
      pathParameters: {'projectId': widget.projectId},
    );
    if (!mounted) return;
    final items = model.records.isNotEmpty
        ? model.records
        : _extractList(model.data);
    setState(() {
      _loading = false;
      _error = model.error;
      _records = items;
    });
  }

  @override
  Widget build(BuildContext context) => MlPageScaffold(
    title: 'Lịch sử bảo trì',
    subtitle: 'Chọn một lượt bảo trì để xem chi tiết và đánh giá kỹ thuật viên.',
    onRefresh: _load,
    children: [
      if (_loading)
        const MlLoadingState(label: 'Đang tải lịch sử bảo trì…')
      else if (_error != null)
        MlErrorState(message: _error!, onRetry: _load)
      else if (_records.isEmpty)
        const MlEmptyState(
          title: 'Chưa có lượt bảo trì',
          message: 'Công trình này chưa có lịch bảo trì định kỳ được tạo.',
          icon: Icons.build_circle_outlined,
        )
      else
        for (final row in _records) ...[
          _MaintenanceRecordCard(
            row: row,
            onTap: () {
              final scheduleId = WorkspaceData.idFrom(row, 'serviceScheduleId');
              if (scheduleId.isNotEmpty) {
                widget.onOpenSchedule?.call(scheduleId);
              }
            },
          ),
          const SizedBox(height: MlSpacing.sm),
        ],
    ],
  );
}

class _MaintenanceRecordCard extends StatelessWidget {
  const _MaintenanceRecordCard({required this.row, required this.onTap});

  final Map<String, Object?> row;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = context.ml;
    final colors = theme.colors;
    final status = WorkspaceData.firstValue(row, const ['status']);
    final serviceDate = _formatDate(
      WorkspaceData.firstValue(row, const ['serviceDate']),
    );
    final technician = WorkspaceData.firstValue(row, const ['technicianName']);
    final address = WorkspaceData.firstValue(row, const ['address']);
    final notes = WorkspaceData.firstValue(row, const ['notes']);
    final myFeedback = WorkspaceData.asMap(row['myFeedback']);
    final hasFeedback = myFeedback.isNotEmpty;
    final rating = WorkspaceData.firstValue(myFeedback, const ['rating']);
    final (statusLabel, statusKind) = _statusPresentation(status);

    return MlCard(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  serviceDate.isEmpty
                      ? 'Lượt bảo trì'
                      : 'Ngày hẹn: $serviceDate',
                  style: theme.typography.headline.tabular.copyWith(
                    color: colors.label,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              MlStatusBadge(label: statusLabel, kind: statusKind),
            ],
          ),
          if (technician.isNotEmpty) ...[
            const SizedBox(height: 5),
            Text(
              'Kỹ thuật viên: $technician',
              style: theme.typography.subhead.copyWith(color: colors.label),
            ),
          ],
          if (address.isNotEmpty) ...[
            const SizedBox(height: 3),
            Text(
              address,
              style: theme.typography.footnote.copyWith(
                color: colors.secondaryLabel,
              ),
            ),
          ],
          if (notes.isNotEmpty) ...[
            const SizedBox(height: 5),
            Text(
              notes,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: theme.typography.footnote.copyWith(
                color: colors.secondaryLabel,
              ),
            ),
          ],
          const SizedBox(height: MlSpacing.md),
          Row(
            children: [
              if (hasFeedback)
                MlStatusBadge(
                  label: 'Đã đánh giá $rating/5 sao',
                  kind: MlStatusKind.success,
                )
              else if (status == 'COMPLETED')
                const MlStatusBadge(
                  label: 'Chưa đánh giá',
                  kind: MlStatusKind.warning,
                ),
              const Spacer(),
              Text(
                status == 'COMPLETED' && !hasFeedback
                    ? 'Xem và đánh giá'
                    : 'Xem chi tiết',
                style: theme.typography.caption1Emphasized.copyWith(
                  color: colors.accent,
                ),
              ),
              const SizedBox(width: 2),
              Icon(
                Icons.chevron_right_rounded,
                size: 18,
                color: colors.accent,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Chi tiết lượt bảo trì và form đánh giá kỹ thuật viên bảo trì chuẩn Apple Liquid Glass.
class CustomerMaintenanceDetailScreen extends StatefulWidget {
  const CustomerMaintenanceDetailScreen({
    required this.controller,
    required this.projectId,
    required this.serviceScheduleId,
    super.key,
  });

  final CustomerMaintenanceController controller;
  final String projectId;
  final String serviceScheduleId;

  @override
  State<CustomerMaintenanceDetailScreen> createState() =>
      _CustomerMaintenanceDetailScreenState();
}

class _CustomerMaintenanceDetailScreenState
    extends State<CustomerMaintenanceDetailScreen> {
  final TextEditingController _commentController = TextEditingController();
  bool _loading = true;
  bool _submitting = false;
  String? _error;
  String? _formError;
  String? _successMessage;
  int _selectedRating = 0;
  Map<String, Object?> _detail = const {};

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    final model = await widget.controller.loadFeature(
      'guest.maintenance.detail',
      pathParameters: {
        'projectId': widget.projectId,
        'serviceScheduleId': widget.serviceScheduleId,
      },
    );
    if (!mounted) return;
    setState(() {
      _loading = false;
      _error = model.error;
      _detail = WorkspaceData.asMap(model.data);
    });
  }

  Future<void> _submitFeedback() async {
    if (_selectedRating < 1 || _selectedRating > 5) {
      setState(
        () => _formError = 'Vui lòng chọn mức hài lòng từ 1 đến 5 sao.',
      );
      return;
    }
    setState(() {
      _submitting = true;
      _formError = null;
      _successMessage = null;
    });
    final comment = _commentController.text.trim();
    final result = await widget.controller.submitModel(
      'guest.maintenance.feedback',
      pathParameters: {
        'projectId': widget.projectId,
        'serviceScheduleId': widget.serviceScheduleId,
      },
      data: {
        'rating': _selectedRating,
        if (comment.isNotEmpty) 'comment': comment,
      },
    );
    if (!mounted) return;
    if (result.error != null) {
      setState(() {
        _submitting = false;
        _formError = result.error;
      });
      return;
    }
    setState(() {
      _submitting = false;
      _successMessage = 'Đã gửi đánh giá kỹ thuật viên bảo trì.';
    });
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.ml;
    final colors = theme.colors;
    final status = WorkspaceData.firstValue(_detail, const ['status']);
    final serviceDate = _formatDate(
      WorkspaceData.firstValue(_detail, const ['serviceDate']),
    );
    final completedAt = _formatDateTime(
      WorkspaceData.firstValue(_detail, const ['completedAt']),
    );
    final technician = WorkspaceData.firstValue(_detail, const [
      'technicianName',
    ]);
    final address = WorkspaceData.firstValue(_detail, const ['address']);
    final notes = WorkspaceData.firstValue(_detail, const ['notes']);
    final myFeedback = WorkspaceData.asMap(_detail['myFeedback']);
    final hasFeedback = myFeedback.isNotEmpty;
    final (statusLabel, statusKind) = _statusPresentation(status);

    return MlPageScaffold(
      title: 'Chi tiết bảo trì',
      subtitle: serviceDate.isEmpty
          ? 'Thông tin lượt bảo trì và đánh giá kỹ thuật viên.'
          : 'Lịch bảo trì ngày $serviceDate',
      onRefresh: _load,
      children: [
        if (_loading)
          const MlLoadingState(label: 'Đang tải chi tiết bảo trì…')
        else if (_error != null)
          MlErrorState(message: _error!, onRetry: _load)
        else ...[
          if (_successMessage != null) ...[
            MlBanner(message: _successMessage!, kind: MlStatusKind.success),
            const SizedBox(height: MlSpacing.md),
          ],
          MlCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Thông tin lượt bảo trì',
                        style: theme.typography.headline.copyWith(
                          color: colors.label,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    MlStatusBadge(label: statusLabel, kind: statusKind),
                  ],
                ),
                const SizedBox(height: MlSpacing.md),
                MlInsetGroup(
                  children: [
                    MlKeyValueRow(
                      label: 'Ngày hẹn',
                      value: serviceDate.isEmpty
                          ? 'Chưa cập nhật'
                          : serviceDate,
                    ),
                    MlKeyValueRow(
                      label: 'Kỹ thuật viên',
                      value: technician.isEmpty ? 'Chưa cập nhật' : technician,
                    ),
                    MlKeyValueRow(
                      label: 'Địa chỉ',
                      value: address.isEmpty ? 'Chưa cập nhật' : address,
                    ),
                    if (completedAt.isNotEmpty)
                      MlKeyValueRow(label: 'Hoàn tất lúc', value: completedAt),
                    if (notes.isNotEmpty)
                      MlKeyValueRow(label: 'Ghi chú kết quả', value: notes),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: MlSpacing.lg),
          if (hasFeedback)
            _SubmittedFeedbackCard(feedback: myFeedback)
          else if (status != 'COMPLETED')
            const MlBanner(
              title: 'Chưa thể đánh giá',
              message: 'Chỉ có thể đánh giá sau khi lượt bảo trì hoàn tất.',
              icon: Icons.schedule_rounded,
              kind: MlStatusKind.warning,
            )
          else
            MlCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Đánh giá kỹ thuật viên bảo trì',
                    style: theme.typography.headline.copyWith(
                      color: colors.label,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    'Mỗi khách hàng chỉ gửi một đánh giá cho mỗi lượt bảo trì đã hoàn tất.',
                    style: theme.typography.footnote.copyWith(
                      color: colors.secondaryLabel,
                    ),
                  ),
                  const SizedBox(height: MlSpacing.lg),
                  MlStarRatingInput(
                    rating: _selectedRating,
                    onChanged: _submitting
                        ? null
                        : (star) => setState(() {
                            _selectedRating = star;
                            _formError = null;
                          }),
                  ),
                  const SizedBox(height: MlSpacing.md),
                  MlTextField(
                    controller: _commentController,
                    label: 'Nhận xét',
                    hint: 'Chia sẻ về thái độ và chất lượng bảo trì…',
                    maxLines: 4,
                    minLines: 3,
                  ),
                  if (_formError != null) ...[
                    const SizedBox(height: MlSpacing.sm),
                    MlBanner(message: _formError!, kind: MlStatusKind.error),
                  ],
                  const SizedBox(height: MlSpacing.lg),
                  MlButton(
                    label: 'Gửi đánh giá',
                    icon: Icons.send_rounded,
                    isBusy: _submitting,
                    expand: true,
                    onPressed: _submitFeedback,
                  ),
                ],
              ),
            ),
        ],
      ],
    );
  }
}

class _SubmittedFeedbackCard extends StatelessWidget {
  const _SubmittedFeedbackCard({required this.feedback});

  final Map<String, Object?> feedback;

  @override
  Widget build(BuildContext context) {
    final theme = context.ml;
    final colors = theme.colors;
    final rating =
        int.tryParse(WorkspaceData.firstValue(feedback, const ['rating'])) ?? 0;
    final comment = WorkspaceData.firstValue(feedback, const ['comment']);
    final submittedAt = _formatDateTime(
      WorkspaceData.firstValue(feedback, const ['submittedAt']),
    );
    return MlCard(
      backgroundColor: Color.alphaBlend(colors.successSoft, colors.surface),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Đánh giá của bạn',
                  style: theme.typography.headline.copyWith(
                    color: colors.label,
                  ),
                ),
              ),
              MlStatusBadge(
                label: '$rating/5 sao',
                kind: MlStatusKind.success,
              ),
            ],
          ),
          const SizedBox(height: MlSpacing.sm),
          Row(
            children: [
              for (var star = 1; star <= 5; star++)
                Icon(
                  star <= rating
                      ? Icons.star_rounded
                      : Icons.star_outline_rounded,
                  color: star <= rating ? colors.gold : colors.tertiaryLabel,
                  size: 26,
                ),
            ],
          ),
          if (comment.isNotEmpty) ...[
            const SizedBox(height: MlSpacing.sm),
            Text(
              comment,
              style: theme.typography.subhead.copyWith(color: colors.label),
            ),
          ],
          if (submittedAt.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              'Đã gửi lúc: $submittedAt',
              style: theme.typography.caption1.tabular.copyWith(
                color: colors.secondaryLabel,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

List<Map<String, Object?>> _extractList(Object? raw) {
  if (raw is List) {
    return raw.map(WorkspaceData.asMap).where((m) => m.isNotEmpty).toList();
  }
  return const [];
}

(String, MlStatusKind) _statusPresentation(String status) => switch (status) {
  'COMPLETED' => ('Đã hoàn tất', MlStatusKind.success),
  'SCHEDULED' => ('Đã lên lịch', MlStatusKind.warning),
  'RESCHEDULED' => ('Đã đổi lịch', MlStatusKind.warning),
  'CANCELLED' => ('Đã hủy', MlStatusKind.error),
  _ => (status.isEmpty ? 'Chưa rõ' : status, MlStatusKind.neutral),
};

String _formatDate(String raw) {
  final parsed = DateTime.tryParse(raw);
  if (parsed == null) return raw;
  final dd = parsed.day.toString().padLeft(2, '0');
  final mm = parsed.month.toString().padLeft(2, '0');
  return '$dd/$mm/${parsed.year}';
}

String _formatDateTime(String raw) {
  final parsed = DateTime.tryParse(raw)?.toLocal();
  if (parsed == null) return raw;
  final dd = parsed.day.toString().padLeft(2, '0');
  final mm = parsed.month.toString().padLeft(2, '0');
  final hh = parsed.hour.toString().padLeft(2, '0');
  final min = parsed.minute.toString().padLeft(2, '0');
  return '$dd/$mm/${parsed.year} $hh:$min';
}
