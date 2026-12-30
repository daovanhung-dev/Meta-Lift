import 'package:flutter/material.dart';
import 'package:metalift_mobile/core/constants/meta_lift_design_tokens.dart';
import 'package:metalift_mobile/modules/customer/maintenance/controller.dart';
import 'package:metalift_mobile/modules/shared/meta_lift_components.dart';
import 'package:metalift_mobile/modules/shared/workspace_data.dart';
import 'package:metalift_mobile/modules/shared/workspace_feature_screen.dart';

/// Danh sách công trình và lịch sử bảo trì thuộc tài khoản khách.
class CustomerMaintenanceScreen extends StatelessWidget {
  const CustomerMaintenanceScreen({
    required this.controller,
    this.projectId,
    required this.onOpenProject,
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
        subtitle: 'Lịch hẹn, kỹ thuật phụ trách và kết quả đã ghi nhận.',
        screenId: 'G05',
        endpointKey: 'guest.projects',
        emptyMessage: 'Chưa có dữ liệu dự án được liên kết.',
        unavailableMessage: 'Chưa thể tải danh sách công trình bảo trì.',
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

/// Hiển thị danh sách lượt bảo trì của một công trình để mở chi tiết/đánh giá.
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
    _load();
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
  Widget build(BuildContext context) => MetaLiftPage(
    title: 'Lịch sử bảo trì',
    subtitle: 'Chọn một lượt bảo trì để xem chi tiết và đánh giá kỹ thuật viên.',
    onBack: Navigator.of(context).canPop()
        ? () => Navigator.of(context).maybePop()
        : null,
    children: [
      if (_loading)
        const MetaLiftLoadingState(label: 'Đang tải lịch sử bảo trì…')
      else if (_error != null) ...[
        MetaLiftNotice(
          title: 'Không thể tải lịch sử bảo trì',
          message: _error!,
          icon: Icons.error_outline_rounded,
          kind: MetaLiftStatusKind.error,
        ),
        const SizedBox(height: 12),
        MetaLiftPrimaryButton(
          label: 'Thử lại',
          icon: Icons.refresh_rounded,
          onPressed: _load,
        ),
      ] else if (_records.isEmpty)
        const MetaLiftEmptyState(
          title: 'Chưa có lượt bảo trì',
          message: 'Công trình này chưa có lịch bảo trì được tạo.',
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
          const SizedBox(height: 12),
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
    return MetaLiftCard(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  serviceDate.isEmpty ? 'Lượt bảo trì' : 'Ngày hẹn: $serviceDate',
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                  ),
                ),
              ),
              MetaLiftStatusBadge(label: statusLabel, kind: statusKind),
            ],
          ),
          if (technician.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text('Kỹ thuật viên: $technician'),
          ],
          if (address.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              address,
              style: const TextStyle(color: MetaLiftDesignTokens.secondaryText),
            ),
          ],
          if (notes.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(notes, maxLines: 2, overflow: TextOverflow.ellipsis),
          ],
          const SizedBox(height: 10),
          Row(
            children: [
              if (hasFeedback)
                MetaLiftStatusBadge(
                  label: 'Đã đánh giá $rating/5 sao',
                  kind: MetaLiftStatusKind.success,
                )
              else if (status == 'COMPLETED')
                const MetaLiftStatusBadge(
                  label: 'Chưa đánh giá',
                  kind: MetaLiftStatusKind.warning,
                ),
              const Spacer(),
              Text(
                status == 'COMPLETED' && !hasFeedback
                    ? 'Xem và đánh giá'
                    : 'Xem chi tiết',
                style: const TextStyle(
                  color: MetaLiftDesignTokens.link,
                  fontWeight: FontWeight.w700,
                  fontSize: 12,
                ),
              ),
              const SizedBox(width: 4),
              const Icon(
                Icons.chevron_right_rounded,
                size: 18,
                color: MetaLiftDesignTokens.link,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Màn hình chi tiết lượt bảo trì và form đánh giá kỹ thuật viên bảo trì.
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
    _load();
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
      setState(() {
        _formError = 'Vui lòng chọn mức hài lòng từ 1 đến 5 sao.';
      });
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

    return MetaLiftPage(
      title: 'Chi tiết bảo trì',
      subtitle: serviceDate.isEmpty
          ? 'Thông tin lượt bảo trì và đánh giá kỹ thuật viên.'
          : 'Lịch bảo trì ngày $serviceDate',
      onBack: Navigator.of(context).canPop()
          ? () => Navigator.of(context).maybePop()
          : null,
      children: [
        if (_loading)
          const MetaLiftLoadingState(label: 'Đang tải chi tiết bảo trì…')
        else if (_error != null) ...[
          MetaLiftNotice(
            title: 'Không thể tải chi tiết bảo trì',
            message: _error!,
            icon: Icons.error_outline_rounded,
            kind: MetaLiftStatusKind.error,
          ),
          const SizedBox(height: 12),
          MetaLiftPrimaryButton(
            label: 'Thử lại',
            icon: Icons.refresh_rounded,
            onPressed: _load,
          ),
        ] else ...[
          if (_successMessage != null) ...[
            MetaLiftNotice(
              title: 'Thành công',
              message: _successMessage!,
              icon: Icons.check_circle_outline_rounded,
              kind: MetaLiftStatusKind.success,
            ),
            const SizedBox(height: 12),
          ],
          MetaLiftCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Thông tin lượt bảo trì',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 16,
                        ),
                      ),
                    ),
                    MetaLiftStatusBadge(label: statusLabel, kind: statusKind),
                  ],
                ),
                const SizedBox(height: 12),
                _DetailRow(label: 'Ngày hẹn', value: serviceDate),
                _DetailRow(label: 'Kỹ thuật viên', value: technician),
                _DetailRow(label: 'Địa chỉ', value: address),
                if (completedAt.isNotEmpty)
                  _DetailRow(label: 'Hoàn tất lúc', value: completedAt),
                if (notes.isNotEmpty)
                  _DetailRow(label: 'Ghi chú kết quả', value: notes),
              ],
            ),
          ),
          const SizedBox(height: 16),
          if (hasFeedback)
            _SubmittedFeedbackCard(feedback: myFeedback)
          else if (status != 'COMPLETED')
            const MetaLiftNotice(
              title: 'Chưa thể đánh giá',
              message: 'Chỉ có thể đánh giá sau khi lượt bảo trì hoàn tất.',
              icon: Icons.schedule_rounded,
              kind: MetaLiftStatusKind.warning,
            )
          else
            MetaLiftCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Đánh giá kỹ thuật viên bảo trì',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Mỗi khách hàng chỉ gửi một đánh giá cho mỗi lượt bảo trì đã hoàn tất.',
                    style: TextStyle(
                      color: MetaLiftDesignTokens.secondaryText,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      for (var star = 1; star <= 5; star++)
                        Semantics(
                          button: true,
                          selected: star <= _selectedRating,
                          label: '$star sao',
                          child: InkWell(
                            borderRadius: BorderRadius.circular(24),
                            onTap: _submitting
                                ? null
                                : () => setState(() {
                                    _selectedRating = star;
                                    _formError = null;
                                  }),
                            child: SizedBox(
                              width: 48,
                              height: 48,
                              child: Icon(
                                star <= _selectedRating
                                    ? Icons.star_rounded
                                    : Icons.star_border_rounded,
                                size: 36,
                                color: star <= _selectedRating
                                    ? MetaLiftDesignTokens.gold
                                    : MetaLiftDesignTokens.secondaryText,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  MetaLiftTextField(
                    controller: _commentController,
                    label: 'Nhận xét',
                    hint: 'Chia sẻ về thái độ và chất lượng bảo trì…',
                    maxLines: 4,
                  ),
                  if (_formError != null) ...[
                    const SizedBox(height: 10),
                    Text(
                      _formError!,
                      style: const TextStyle(color: MetaLiftDesignTokens.error),
                    ),
                  ],
                  const SizedBox(height: 16),
                  MetaLiftPrimaryButton(
                    label: 'Gửi đánh giá',
                    icon: Icons.send_rounded,
                    isBusy: _submitting,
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
    final rating = int.tryParse(
          WorkspaceData.firstValue(feedback, const ['rating']),
        ) ??
        0;
    final comment = WorkspaceData.firstValue(feedback, const ['comment']);
    final submittedAt = _formatDateTime(
      WorkspaceData.firstValue(feedback, const ['submittedAt']),
    );
    return MetaLiftCard(
      color: Color.alphaBlend(
        MetaLiftDesignTokens.success.withAlpha(12),
        Colors.white,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Đánh giá của bạn',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
                ),
              ),
              MetaLiftStatusBadge(
                label: '$rating/5 sao',
                kind: MetaLiftStatusKind.success,
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              for (var star = 1; star <= 5; star++)
                Icon(
                  star <= rating ? Icons.star_rounded : Icons.star_border_rounded,
                  color: star <= rating
                      ? MetaLiftDesignTokens.gold
                      : MetaLiftDesignTokens.secondaryText,
                  size: 26,
                ),
            ],
          ),
          if (comment.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(comment, style: const TextStyle(height: 1.4)),
          ],
          if (submittedAt.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              'Đã gửi lúc: $submittedAt',
              style: const TextStyle(
                color: MetaLiftDesignTokens.secondaryText,
                fontSize: 12,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 118,
          child: Text(
            label,
            style: const TextStyle(
              color: MetaLiftDesignTokens.secondaryText,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        Expanded(child: Text(value.isEmpty ? 'Chưa cập nhật' : value)),
      ],
    ),
  );
}

List<Map<String, Object?>> _extractList(Object? raw) {
  if (raw is List) {
    return raw.map(WorkspaceData.asMap).where((m) => m.isNotEmpty).toList();
  }
  return const [];
}

(String, MetaLiftStatusKind) _statusPresentation(String status) =>
    switch (status) {
      'COMPLETED' => ('Đã hoàn tất', MetaLiftStatusKind.success),
      'SCHEDULED' => ('Đã lên lịch', MetaLiftStatusKind.warning),
      'RESCHEDULED' => ('Đã đổi lịch', MetaLiftStatusKind.warning),
      'CANCELLED' => ('Đã hủy', MetaLiftStatusKind.error),
      _ => (status.isEmpty ? 'Chưa rõ' : status, MetaLiftStatusKind.neutral),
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
