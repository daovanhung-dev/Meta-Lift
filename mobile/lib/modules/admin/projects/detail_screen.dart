import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:metalift_mobile/design_system/design_system.dart';
import 'package:metalift_mobile/modules/admin/admin_models.dart';
import 'package:metalift_mobile/modules/admin/projects/controller.dart';
import 'package:metalift_mobile/modules/admin/shared/widgets.dart';

/// Chi tiết dự án, nhân sự phụ trách, công trình QT-KT-01, bảo trì và dòng thời gian.
class AdminProjectDetailScreen extends StatefulWidget {
  /// Tạo màn chi tiết dự án.
  const AdminProjectDetailScreen({
    required this.controller,
    required this.projectId,
    required this.onOpenWorkflow,
    super.key,
  });

  final AdminProjectsController controller;
  final String projectId;
  final ValueChanged<String> onOpenWorkflow;

  @override
  State<AdminProjectDetailScreen> createState() =>
      _AdminProjectDetailScreenState();
}

class _AdminProjectDetailScreenState extends State<AdminProjectDetailScreen> {
  AdminProjectPageData? _data;
  String? _error;
  bool _loading = true;
  bool _assignmentChanged = false;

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
      final data = await widget.controller.loadProject(widget.projectId);
      if (mounted) setState(() => _data = data);
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _openAssignment(String requestId) async {
    final assigned = await context.push<bool>(
      '/admin/projects/assignment/$requestId',
    );
    if (assigned == true && mounted) {
      await _load();
      if (mounted) setState(() => _assignmentChanged = true);
    }
  }

  Future<void> _openMaintenance(String siteId) async {
    final assigned = await showMlGlassSheet<bool>(
      context: context,
      title: 'Lập lịch bảo trì',
      subtitle: 'Chu kỳ cố định 2 tháng/lần tính từ ngày bảo trì thực tế.',
      builder: (_) => _AssignMaintenanceSheet(
        controller: widget.controller,
        siteId: siteId,
      ),
    );
    if (assigned == true && mounted) {
      await _load();
      if (mounted) {
        showMlToast(
          context,
          'Đã giao kỹ thuật và tạo lịch bảo trì.',
          kind: MlStatusKind.success,
        );
      }
    }
  }

  Future<void> _openEvidenceImage(String title, String mediaRef) async {
    try {
      final url = await widget.controller.loadMediaUrl(mediaRef);
      if (!mounted) return;
      await showMlPhotoLightbox(
        context: context,
        imageUrl: url,
        title: title,
      );
    } catch (error) {
      if (mounted) {
        showMlToast(
          context,
          'Không mở được ảnh: $error',
          kind: MlStatusKind.error,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.ml;
    final colors = theme.colors;
    final data = _data;
    final detail = data?.detail;
    final project = detail?.project;
    final owner = detail?.owner ?? const <String, Object?>{};
    final ownerName =
        adminOptionalString(owner['fullName']) ?? project?.ownerName;
    final ownerAddress = adminOptionalString(owner['address']);
    final serviceName = adminOptionalString(owner['serviceName']);
    final requestId = project?.requestId;

    return MlPageScaffold(
      title: ownerName?.isNotEmpty == true ? ownerName! : 'Hồ sơ dự án',
      subtitle: [
        if (serviceName != null && serviceName.isNotEmpty) serviceName,
        if (ownerAddress != null && ownerAddress.isNotEmpty) ownerAddress,
      ].join(' • '),
      onBack: () => context.pop(_assignmentChanged),
      onRefresh: _load,
      actions: [
        MlIconChip(
          icon: Icons.refresh_rounded,
          tooltip: 'Làm mới hồ sơ',
          onPressed: _loading ? null : _load,
        ),
      ],
      children: [
        if (_loading && data == null)
          const MlLoadingState(label: 'Đang tải hồ sơ dự án…')
        else if (_error != null && data == null)
          MlErrorState(message: _error!, onRetry: _load)
        else if (data != null && detail != null && project != null) ...[
          MlHeroCard(
            eyebrow: 'Hồ sơ dự án',
            title: ownerName?.isNotEmpty == true
                ? ownerName!
                : 'Dự án thi công',
            subtitle: [
              if (ownerAddress != null && ownerAddress.isNotEmpty) ownerAddress,
              if (serviceName != null && serviceName.isNotEmpty) serviceName,
            ].join(' • '),
            trailing: MlStatusBadge(
              label: project.isOverdue
                  ? 'Quá hạn lịch'
                  : adminStageLabel(project.stage),
              kind: _stageKind(project.stage, isOverdue: project.isOverdue),
            ),
            bottom: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _HeroPill(
                      icon: Icons.location_city_outlined,
                      label: '${project.siteCount} công trình',
                    ),
                    if (project.nextVisitAt != null)
                      _HeroPill(
                        icon: Icons.event_outlined,
                        label: adminFormatDate(project.nextVisitAt),
                      ),
                  ],
                ),
                if (requestId != null && requestId.isNotEmpty) ...[
                  const SizedBox(height: MlSpacing.md),
                  MlButton(
                    label: project.technicianName == null
                        ? 'Giao kỹ thuật'
                        : 'Đổi kỹ thuật phụ trách',
                    icon: Icons.assignment_ind_outlined,
                    size: MlButtonSize.compact,
                    onPressed: () => _openAssignment(requestId),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: MlSpacing.xl),
          const MlSectionHeader('Nhân sự phụ trách'),
          MlInsetGroup(
            children: [
              MlListRow(
                title: project.technicianName ?? 'Chưa phân công kỹ thuật',
                subtitle: 'Kỹ thuật phụ trách',
                leading: MlAvatar(
                  initials: MlAvatar.initialsFrom(
                    project.technicianName ?? 'KT',
                  ),
                  size: 38,
                ),
                showChevron: false,
              ),
              if (project.saleName != null)
                MlListRow(
                  title: project.saleName!,
                  subtitle: 'Sale bàn giao dự án',
                  leading: MlAvatar(
                    initials: MlAvatar.initialsFrom(project.saleName!),
                    size: 38,
                  ),
                  showChevron: false,
                ),
            ],
          ),
          if (detail.sites.isNotEmpty) ...[
            const SizedBox(height: MlSpacing.xl),
            MlSectionHeader(
              'Công trình',
              trailingText: '${detail.sites.length} địa điểm',
            ),
            for (final site in detail.sites) ...[
              MlCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 34,
                          height: 34,
                          decoration: BoxDecoration(
                            color: colors.goldSoft,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Icon(
                            Icons.location_on_outlined,
                            color: colors.gold,
                            size: 18,
                          ),
                        ),
                        const SizedBox(width: MlSpacing.md),
                        Expanded(
                          child: Text(
                            adminOptionalString(site['address']) ??
                                'Chưa có địa chỉ công trình',
                            style: theme.typography.subheadEmphasized.copyWith(
                              color: colors.label,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: MlSpacing.md),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        MlButton(
                          label: 'Quy trình QT-KT-01',
                          icon: Icons.alt_route_rounded,
                          variant: MlButtonVariant.tonal,
                          size: MlButtonSize.compact,
                          onPressed: adminOptionalString(site['siteId']) == null
                              ? null
                              : () => widget.onOpenWorkflow(
                                  adminOptionalString(site['siteId'])!,
                                ),
                        ),
                        if (project.stage == 'COMPLETED')
                          MlButton(
                            label: 'Giao lịch bảo trì',
                            icon: Icons.build_circle_outlined,
                            variant: MlButtonVariant.secondary,
                            size: MlButtonSize.compact,
                            onPressed:
                                adminOptionalString(site['siteId']) == null
                                ? null
                                : () => _openMaintenance(
                                    adminOptionalString(site['siteId'])!,
                                  ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: MlSpacing.md),
            ],
          ],
          if (data.maintenanceHistory.isNotEmpty) ...[
            const SizedBox(height: MlSpacing.lg),
            MlSectionHeader(
              'Lịch sử bảo trì & đánh giá',
              trailingText: '${data.maintenanceHistory.length} lượt',
            ),
            for (final record in data.maintenanceHistory) ...[
              _MaintenanceHistoryCard(
                record: record,
                onViewMedia: _openEvidenceImage,
              ),
              const SizedBox(height: MlSpacing.md),
            ],
          ],
          const SizedBox(height: MlSpacing.lg),
          MlSectionHeader(
            'Hồ sơ & bằng chứng xuyên suốt',
            trailingText: '${data.timeline.length} sự kiện',
          ),
          if (data.timeline.isEmpty)
            const MlEmptyState(
              title: 'Chưa có sự kiện',
              message: 'Các mốc khảo sát, thi công và lắp đặt sẽ hiển thị tại đây.',
              icon: Icons.timeline_outlined,
            )
          else
            MlTimeline(
              entries: [
                for (final event in data.timeline)
                  MlTimelineEntry(
                    title: _timelineLabel(event.eventType),
                    timestamp: adminFormatDate(event.occurredAt),
                    subtitle: event.summary,
                    actor: event.actorName,
                    statusKind: _timelineKind(event.eventType),
                  ),
              ],
            ),
          if (_error != null) ...[
            const SizedBox(height: MlSpacing.md),
            MlBanner(
              message: 'Làm mới thất bại: $_error',
              kind: MlStatusKind.error,
            ),
          ],
        ],
      ],
    );
  }
}

class _HeroPill extends StatelessWidget {
  const _HeroPill({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final colors = context.ml.colors;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.onElevatedHero.withValues(alpha: 0.12),
        borderRadius: MlShapes.pillRadius,
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: colors.gold, size: 14),
            const SizedBox(width: 5),
            Text(
              label,
              style: context.ml.typography.caption1Emphasized.tabular.copyWith(
                color: colors.onElevatedHero,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AssignMaintenanceSheet extends StatefulWidget {
  const _AssignMaintenanceSheet({
    required this.controller,
    required this.siteId,
  });

  final AdminProjectsController controller;
  final String siteId;

  @override
  State<_AssignMaintenanceSheet> createState() =>
      _AssignMaintenanceSheetState();
}

class _AssignMaintenanceSheetState extends State<_AssignMaintenanceSheet> {
  List<AdminTechnicianModel> _technicians = const [];
  AdminTechnicianModel? _selected;
  bool _loading = true;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    try {
      final rows = await widget.controller.loadTechnicians();
      if (mounted) setState(() => _technicians = rows);
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _save() async {
    final technician = _selected;
    if (technician == null) {
      setState(() => _error = 'Chọn kỹ thuật bảo trì.');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await widget.controller.assignMaintenance(
        siteId: widget.siteId,
        technicianId: technician.technicianId,
      );
      if (mounted) Navigator.pop(context, true);
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.ml.colors;
    if (_loading) {
      return const MlLoadingState(label: 'Đang tải danh sách kỹ thuật…');
    }
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_technicians.isEmpty)
          const MlEmptyState(
            title: 'Chưa có kỹ thuật khả dụng',
            message: 'Không tìm thấy tài khoản kỹ thuật đang hoạt động.',
            icon: Icons.engineering_outlined,
          )
        else
          DropdownButtonFormField<AdminTechnicianModel>(
            initialValue: _selected,
            dropdownColor: colors.surface,
            decoration: const InputDecoration(
              labelText: 'Kỹ thuật bảo trì *',
            ),
            items: [
              for (final technician in _technicians)
                DropdownMenuItem(
                  value: technician,
                  child: Text(technician.displayName),
                ),
            ],
            onChanged: _saving
                ? null
                : (value) => setState(() => _selected = value),
          ),
        const SizedBox(height: MlSpacing.md),
        const MlBanner(
          message:
              'Chu kỳ bảo trì cố định 2 tháng/lần, lịch kế tiếp tính từ ngày bảo trì thực tế.',
          kind: MlStatusKind.info,
          icon: Icons.event_repeat_outlined,
        ),
        if (_error != null) ...[
          const SizedBox(height: MlSpacing.md),
          MlBanner(message: _error!, kind: MlStatusKind.error),
        ],
        const SizedBox(height: MlSpacing.lg),
        Row(
          children: [
            Expanded(
              child: MlButton(
                label: 'Đóng',
                variant: MlButtonVariant.secondary,
                onPressed: _saving ? null : () => Navigator.pop(context, false),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: MlButton(
                label: 'Tạo lịch',
                isBusy: _saving,
                onPressed: _technicians.isEmpty ? null : _save,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _MaintenanceHistoryCard extends StatelessWidget {
  const _MaintenanceHistoryCard({
    required this.record,
    required this.onViewMedia,
  });

  final AdminJson record;
  final void Function(String title, String mediaRef) onViewMedia;

  @override
  Widget build(BuildContext context) {
    final theme = context.ml;
    final colors = theme.colors;
    final checklist = record['checklist'] is List
        ? adminJsonList(record['checklist'])
        : const <AdminJson>[];
    final doneCount = checklist.where((item) => item['completed'] == true).length;
    final photos = record['photos'] is List
        ? (record['photos'] as List).whereType<String>().toList()
        : const <String>[];
    final homeownerSig = adminOptionalString(record['homeownerSignatureRef']);
    final techSig = adminOptionalString(record['technicianSignatureRef']);
    final feedback = record['feedback'] is Map
        ? adminJsonMap(record['feedback'])
        : null;
    final performedAt = adminOptionalString(record['performedAt']);
    final scheduledAt = adminOptionalString(record['scheduledAt']);
    final techName = adminOptionalString(record['technicianName']);
    final homeownerName = adminOptionalString(record['homeownerName']);
    final notes = adminOptionalString(record['resultSummary']);

    return MlCard(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          tilePadding: EdgeInsets.zero,
          childrenPadding: const EdgeInsets.only(bottom: 12, top: 4),
          title: Text(
            'Bảo trì ${scheduledAt ?? ''}',
            style: theme.typography.subheadEmphasized.copyWith(
              color: colors.label,
            ),
          ),
          subtitle: Text(
            '${techName ?? 'KTV bảo trì'} • Checklist $doneCount/${checklist.length}'
            '${feedback != null ? ' • ${feedback['rating']}★' : ''}',
            style: theme.typography.caption1.copyWith(
              color: colors.secondaryLabel,
            ),
          ),
          trailing: MlStatusBadge(
            label: '${record['status'] ?? ''}',
            kind: mlStatusKindFrom(record['status']),
          ),
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (performedAt != null)
                    Text(
                      'Thực hiện lúc: ${adminFormatDate(performedAt)}',
                      style: theme.typography.footnote.copyWith(
                        color: colors.secondaryLabel,
                      ),
                    ),
                  if (homeownerName != null)
                    Text(
                      'Người ký đại diện: $homeownerName',
                      style: theme.typography.footnote.copyWith(
                        color: colors.secondaryLabel,
                      ),
                    ),
                  if (notes != null && notes.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(
                      'Ghi chú BM-11: $notes',
                      style: theme.typography.footnote.copyWith(
                        color: colors.label,
                      ),
                    ),
                  ],
                  if (checklist.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Text(
                      'Hạng mục BM-11',
                      style: theme.typography.caption1Emphasized.copyWith(
                        color: colors.label,
                      ),
                    ),
                    const SizedBox(height: 4),
                    for (final item in checklist)
                      Padding(
                        padding: const EdgeInsets.only(top: 3),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              item['completed'] == true
                                  ? Icons.check_circle_rounded
                                  : Icons.radio_button_unchecked_rounded,
                              size: 16,
                              color: item['completed'] == true
                                  ? colors.success
                                  : colors.tertiaryLabel,
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                '${item['item'] ?? ''}',
                                style: theme.typography.caption1.copyWith(
                                  color: colors.label,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                  if (photos.isNotEmpty ||
                      homeownerSig != null ||
                      techSig != null) ...[
                    const SizedBox(height: 10),
                    Text(
                      'Ảnh hiện trạng & Chữ ký',
                      style: theme.typography.caption1Emphasized.copyWith(
                        color: colors.label,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (var i = 0; i < photos.length; i++)
                          MlButton(
                            label: 'Ảnh ${i + 1}',
                            icon: Icons.photo_outlined,
                            variant: MlButtonVariant.secondary,
                            size: MlButtonSize.compact,
                            onPressed: () =>
                                onViewMedia('Ảnh bảo trì #${i + 1}', photos[i]),
                          ),
                        if (homeownerSig != null)
                          MlButton(
                            label: 'Chữ ký KH',
                            icon: Icons.draw_outlined,
                            variant: MlButtonVariant.secondary,
                            size: MlButtonSize.compact,
                            onPressed: () =>
                                onViewMedia('Chữ ký chủ nhà', homeownerSig),
                          ),
                        if (techSig != null)
                          MlButton(
                            label: 'Chữ ký KTV',
                            icon: Icons.draw_outlined,
                            variant: MlButtonVariant.secondary,
                            size: MlButtonSize.compact,
                            onPressed: () =>
                                onViewMedia('Chữ ký KTV bảo trì', techSig),
                          ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 10),
                  if (feedback != null)
                    MlBanner(
                      title: 'Đánh giá khách hàng: ${feedback['rating'] ?? 0}/5 sao',
                      message:
                          adminOptionalString(feedback['comment']) ??
                          'Khách hàng đã xác nhận hài lòng.',
                      kind: MlStatusKind.gold,
                      icon: Icons.star_rounded,
                    )
                  else
                    Text(
                      'Khách hàng chưa gửi đánh giá cho lượt bảo trì này.',
                      style: theme.typography.caption1.copyWith(
                        color: colors.secondaryLabel,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

MlStatusKind _stageKind(String stage, {required bool isOverdue}) {
  if (isOverdue) return MlStatusKind.error;
  return switch (stage) {
    'COMPLETED' => MlStatusKind.success,
    'INSTALLATION' => MlStatusKind.info,
    'CONSTRUCTION_TO_OH' => MlStatusKind.warning,
    _ => MlStatusKind.neutral,
  };
}

MlStatusKind _timelineKind(String type) => switch (type) {
  'INSTALLATION_COMPLETED' ||
  'INSTALLATION_MILESTONE_COMPLETED' ||
  'CONTRACT_SIGNED' => MlStatusKind.success,
  'TECHNICIAN_ASSIGNED' || 'VISIT_SCHEDULED' => MlStatusKind.info,
  'CONSTRUCTION_REPORT_CREATED' => MlStatusKind.gold,
  _ => MlStatusKind.neutral,
};

String _timelineLabel(String type) => switch (type) {
  'PROJECT_CREATED' => 'Tạo dự án',
  'TECHNICIAN_ASSIGNED' => 'Phân công kỹ thuật',
  'VISIT_SCHEDULED' => 'Lên lịch khảo sát',
  'SITE_VISIT_RECORDED' => 'Khảo sát công trình',
  'PROJECT_HANDOVER_SUBMITTED' => 'Sale bàn giao',
  'CONTRACT_SIGNED' => 'Xác nhận ký hợp đồng',
  'TECHNICAL_CONTACT_RECORDED' => 'Liên hệ khách hàng',
  'SITE_CONDITION_RECORDED' => 'Cập nhật hiện trạng',
  'CONSTRUCTION_REPORT_CREATED' => 'Báo cáo OH',
  'INSTALLATION_PROGRESS_RECORDED' => 'Cập nhật lắp đặt',
  'INSTALLATION_MILESTONE_COMPLETED' => 'Hoàn tất mốc lắp đặt',
  'INSTALLATION_COMPLETED' => 'Hoàn tất lắp đặt',
  'SERVICE_RECORDED' => 'Bảo trì',
  _ => 'Cập nhật dự án',
};
