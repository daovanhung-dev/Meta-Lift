import 'dart:async';

import 'package:flutter/material.dart';
import 'package:metalift_mobile/design_system/design_system.dart';
import 'package:metalift_mobile/modules/customer/project_progress/controller.dart';
import 'package:metalift_mobile/modules/shared/site_workflow_controller.dart';
import 'package:metalift_mobile/modules/shared/site_workflow_sites_panel.dart';
import 'package:metalift_mobile/modules/shared/workspace_data.dart';

/// Màn tiến độ công trình dành cho chủ nhà — địa chỉ, lịch khảo sát, QT-KT-01 và timeline.
class CustomerProjectProgressScreen extends StatefulWidget {
  /// Tạo màn chọn dự án hoặc xem chi tiết tiến độ theo [projectId].
  const CustomerProjectProgressScreen({
    required this.controller,
    this.projectId,
    required this.onOpenProject,
    required this.onOpenFeedback,
    required this.siteWorkflow,
    required this.onOpenWorkflow,
    super.key,
  });

  final CustomerProjectProgressController controller;
  final String? projectId;
  final ValueChanged<String> onOpenProject;
  final ValueChanged<String> onOpenFeedback;
  final SiteWorkflowController siteWorkflow;
  final ValueChanged<Map<String, Object?>> onOpenWorkflow;

  @override
  State<CustomerProjectProgressScreen> createState() =>
      _CustomerProjectProgressScreenState();
}

class _CustomerProjectProgressScreenState
    extends State<CustomerProjectProgressScreen> {
  List<Map<String, Object?>> _records = const [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  @override
  void didUpdateWidget(covariant CustomerProjectProgressScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.projectId != widget.projectId) {
      unawaited(_load());
    }
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final result = await widget.controller.loadFeature(
        widget.projectId == null ? 'guest.projects' : 'guest.project.progress',
        pathParameters: widget.projectId == null
            ? const {}
            : {'projectId': widget.projectId!},
        queryParameters: const {'page': 1, 'pageSize': 100},
      );
      if (!mounted) return;
      setState(() {
        _records = result.records;
        _error = result.error;
      });
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final projectId = widget.projectId;
    return MlPageScaffold(
      title: 'Tiến độ công trình',
      subtitle: projectId == null
          ? 'Chọn công trình để xem chi tiết từng mốc thực hiện.'
          : 'Theo dõi lịch khảo sát, quy trình thi công và gửi đánh giá.',
      showBackButton: projectId != null,
      onRefresh: _load,
      children: [
        if (projectId != null) ...[
          AddressPanel(controller: widget.controller, id: projectId),
          const SizedBox(height: MlSpacing.md),
          _CustomerVisitSchedulesPanel(
            controller: widget.controller,
            projectId: projectId,
          ),
          const SizedBox(height: MlSpacing.md),
          SiteWorkflowSitesPanel(
            controller: widget.siteWorkflow,
            projectId: projectId,
            onOpenSite: widget.onOpenWorkflow,
          ),
          const SizedBox(height: MlSpacing.xl),
          const MlSectionHeader('Dòng thời gian công trình'),
        ],
        if (_loading)
          const MlLoadingState(label: 'Đang tải mốc tiến độ…')
        else if (_error != null)
          MlErrorState(message: _error!, onRetry: _load)
        else if (_records.isEmpty)
          MlEmptyState(
            title: projectId == null
                ? 'Chưa có công trình được liên kết'
                : 'Chưa có mốc cập nhật',
            message: projectId == null
                ? 'Tiến độ khảo sát và thi công sẽ xuất hiện sau khi công trình được bàn giao.'
                : 'Các mốc khảo sát và thi công sẽ cập nhật tự động tại đây.',
            icon: Icons.timeline_rounded,
          )
        else if (projectId == null)
          MlInsetGroup(
            children: [
              for (final row in _records)
                MlListRow(
                  title:
                      WorkspaceData.firstValue(row, const [
                        'projectName',
                        'address',
                        'name',
                      ]).isEmpty
                      ? 'Công trình Meta Lift'
                      : WorkspaceData.firstValue(row, const [
                          'projectName',
                          'address',
                          'name',
                        ]),
                  subtitle: WorkspaceData.firstValue(row, const ['address']),
                  icon: Icons.elevator_rounded,
                  trailing:
                      WorkspaceData.firstValue(row, const [
                        'stage',
                        'status',
                      ]).isEmpty
                      ? null
                      : MlStatusBadge(
                          label: WorkspaceData.humanizeValue(
                            WorkspaceData.firstValue(row, const [
                              'stage',
                              'status',
                            ]),
                          ),
                          kind: mlStatusKindFrom(
                            WorkspaceData.firstValue(row, const [
                              'stage',
                              'status',
                            ]),
                          ),
                        ),
                  showChevron: true,
                  onTap: () {
                    final id = WorkspaceData.idFrom(row, 'projectId');
                    if (id.isNotEmpty) widget.onOpenProject(id);
                  },
                ),
            ],
          )
        else
          MlTimeline(entries: [for (final row in _records) _buildEntry(row)]),
      ],
    );
  }

  MlTimelineEntry _buildEntry(Map<String, Object?> row) {
    final title = WorkspaceData.humanizeValue(
      WorkspaceData.firstValue(row, const [
        'title',
        'purpose',
        'stage',
        'eventType',
        'status',
      ]),
    );
    final timestamp = WorkspaceData.humanizeValue(
      WorkspaceData.firstValue(row, const [
        'occurredAt',
        'completedAt',
        'scheduledAt',
        'createdAt',
      ]),
    );
    final desc = WorkspaceData.firstValue(row, const [
      'description',
      'notes',
      'conditionNotes',
    ]);
    final actor = WorkspaceData.firstValue(row, const [
      'technicianName',
      'actorName',
    ]);
    final status = WorkspaceData.firstValue(row, const ['status', 'stage']);
    final siteVisitId = WorkspaceData.idFrom(row, 'siteVisitId');
    final feedbackStatus = WorkspaceData.firstValue(row, const [
      'feedbackStatus',
    ]).toUpperCase();
    final canRate = siteVisitId.isNotEmpty && feedbackStatus != 'SUBMITTED';

    return MlTimelineEntry(
      title: title.isEmpty ? 'Mốc tiến độ' : title,
      subtitle: desc.isEmpty ? null : desc,
      timestamp: timestamp.isEmpty ? null : timestamp,
      actor: actor.isEmpty ? null : actor,
      statusLabel: status.isEmpty ? null : WorkspaceData.humanizeValue(status),
      statusKind: mlStatusKindFrom(status),
      actionLabel: canRate ? 'Đánh giá buổi làm việc' : null,
      onTap: canRate ? () => widget.onOpenFeedback(siteVisitId) : null,
    );
  }
}

/// Hiển thị danh sách lịch khảo sát công trình cho khách hàng (SV-07).
class _CustomerVisitSchedulesPanel extends StatefulWidget {
  const _CustomerVisitSchedulesPanel({
    required this.controller,
    required this.projectId,
  });

  final CustomerProjectProgressController controller;
  final String projectId;

  @override
  State<_CustomerVisitSchedulesPanel> createState() =>
      _CustomerVisitSchedulesPanelState();
}

class _CustomerVisitSchedulesPanelState
    extends State<_CustomerVisitSchedulesPanel> {
  List<Map<String, Object?>> _schedules = const [];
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
      final result = await widget.controller.loadFeature(
        'guest.visit.schedules',
        pathParameters: {'projectId': widget.projectId},
        queryParameters: const {'page': 1, 'pageSize': 50},
      );
      if (mounted) {
        setState(() {
          _schedules = result.records;
          _error = result.error;
        });
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.ml.colors;
    return MlCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          MlSectionHeader(
            'Lịch khảo sát công trình',
            padding: const EdgeInsets.only(bottom: 8),
            trailing: MlIconChip(
              icon: Icons.refresh_rounded,
              tooltip: 'Làm mới lịch khảo sát',
              useGlass: false,
              onPressed: _loading ? null : _load,
            ),
          ),
          if (_loading)
            LinearProgressIndicator(color: colors.accent)
          else if (_error != null)
            MlBanner(message: _error!, kind: MlStatusKind.error)
          else if (_schedules.isEmpty)
            Text(
              'Chưa có lịch khảo sát nào cho công trình này.',
              style: context.ml.typography.footnote.copyWith(
                color: colors.secondaryLabel,
              ),
            )
          else
            Column(
              children: [
                for (final item in _schedules)
                  MlListRow(
                    title: WorkspaceData.humanizeValue(item['purpose']),
                    subtitle: [
                      WorkspaceData.humanizeValue(item['scheduledAt']),
                      if (WorkspaceData.firstValue(item, const [
                        'siteAddress',
                      ]).isNotEmpty)
                        WorkspaceData.firstValue(item, const ['siteAddress']),
                    ].join(' • '),
                    icon: Icons.event_note_rounded,
                    trailing: MlStatusBadge(
                      label: WorkspaceData.humanizeValue(item['status']),
                      kind: mlStatusKindFrom(item['status']),
                    ),
                    showChevron: false,
                  ),
              ],
            ),
        ],
      ),
    );
  }
}

/// Khối xác nhận địa chỉ công trình dành cho chủ nhà.
class AddressPanel extends StatefulWidget {
  /// Tạo panel đọc và xác nhận/yêu cầu sửa địa chỉ công trình.
  const AddressPanel({super.key, required this.controller, required this.id});

  final CustomerProjectProgressController controller;
  final String id;

  @override
  State<AddressPanel> createState() => _AddressPanelState();
}

class _AddressPanelState extends State<AddressPanel> {
  late final params = {'projectId': widget.id};
  late var request = widget.controller.loadFeature(
    'guest.address',
    pathParameters: params,
  );
  bool busy = false;

  Future<void> decide(int revision, bool confirmed) async {
    String? note;
    if (!confirmed) {
      final input = TextEditingController();
      note = await showMlGlassSheet<String>(
        context: context,
        title: 'Yêu cầu chỉnh sửa địa chỉ',
        builder: (ctx) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            MlCard(
              padding: const EdgeInsets.all(MlSpacing.lg),
              child: MlTextField(
                controller: input,
                label: 'Địa chỉ chính xác hoặc ghi chú',
                maxLines: 3,
              ),
            ),
            const SizedBox(height: MlSpacing.md),
            MlButton(
              label: 'Gửi yêu cầu sửa',
              expand: true,
              onPressed: () => Navigator.pop(ctx, input.text.trim()),
            ),
          ],
        ),
      );
      input.dispose();
      if (!mounted || note == null || note.isEmpty) return;
    }
    setState(() => busy = true);
    final result = await widget.controller.submitModel(
      'guest.address.decision',
      pathParameters: params,
      data: {'revision': revision, 'confirmed': confirmed, 'note': note ?? ''},
    );
    if (!mounted) return;
    if (result.error != null) {
      showMlToast(context, result.error!, kind: MlStatusKind.error);
    } else {
      showMlToast(
        context,
        confirmed
            ? 'Đã xác nhận địa chỉ công trình.'
            : 'Đã gửi yêu cầu chỉnh sửa địa chỉ.',
        kind: MlStatusKind.success,
      );
    }
    setState(() {
      busy = false;
      request = widget.controller.loadFeature(
        'guest.address',
        pathParameters: params,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.ml;
    final colors = theme.colors;
    return FutureBuilder(
      future: request,
      builder: (context, snapshot) {
        final result = snapshot.data;
        if (result == null) {
          return const MlLoadingState(
            label: 'Đang kiểm tra địa chỉ công trình…',
            skeletonCount: 0,
          );
        }
        if (result.error != null) {
          return MlBanner(message: result.error!, kind: MlStatusKind.error);
        }
        final row = WorkspaceData.asMap(result.data);
        final status = (row['status'] ?? '').toString();
        return MlCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    Icons.location_on_rounded,
                    size: 18,
                    color: colors.accent,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Địa chỉ công trình',
                      style: theme.typography.subheadEmphasized.copyWith(
                        color: colors.label,
                      ),
                    ),
                  ),
                  if (status == 'CONFIRMED')
                    const MlStatusBadge(
                      label: 'Đã xác nhận',
                      kind: MlStatusKind.success,
                    )
                  else if (status == 'CHANGES_REQUESTED')
                    const MlStatusBadge(
                      label: 'Chờ Sale cập nhật',
                      kind: MlStatusKind.warning,
                    )
                  else if (status == 'PENDING')
                    const MlStatusBadge(
                      label: 'Chờ xác nhận',
                      kind: MlStatusKind.info,
                    ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                (row['address'] ?? '').toString(),
                style: theme.typography.subhead.copyWith(
                  color: colors.secondaryLabel,
                ),
              ),
              if (status == 'PENDING') ...[
                const SizedBox(height: MlSpacing.md),
                Row(
                  children: [
                    Expanded(
                      child: MlButton(
                        label: 'Xác nhận',
                        icon: Icons.check_rounded,
                        size: MlButtonSize.compact,
                        isBusy: busy,
                        expand: true,
                        onPressed: () => decide(row['revision'] as int, true),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: MlButton(
                        label: 'Yêu cầu sửa',
                        variant: MlButtonVariant.secondary,
                        size: MlButtonSize.compact,
                        expand: true,
                        onPressed: busy
                            ? null
                            : () => decide(row['revision'] as int, false),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}
