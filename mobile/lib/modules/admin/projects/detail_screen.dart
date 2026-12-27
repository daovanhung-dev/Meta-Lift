import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:metalift_mobile/modules/admin/admin_models.dart';
import 'package:metalift_mobile/modules/admin/projects/controller.dart';
import 'package:metalift_mobile/modules/admin/shared/widgets.dart';

/// Chi tiết một dự án và timeline dữ liệu đã được backend ghi nhận.
class AdminProjectDetailScreen extends StatefulWidget {
  /// Tạo màn chi tiết dự án.
  const AdminProjectDetailScreen({
    required this.controller,
    required this.projectId,
    required this.onOpenWorkflow,
    super.key,
  });

  /// Controller API Admin.
  final AdminProjectsController controller;

  /// ID opaque của dự án.
  final String projectId;

  /// Mở quy trình riêng theo từng công trình.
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

  /// Tải lại chi tiết dự án sau khi assignment được lưu.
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
    final assigned = await showDialog<bool>(
      context: context,
      builder: (_) => _AssignMaintenanceDialog(
        controller: widget.controller,
        siteId: siteId,
      ),
    );
    if (assigned == true && mounted) {
      await _load();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Đã giao kỹ thuật và tạo lịch bảo trì.'),
          ),
        );
      }
    }
  }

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
      final data = await widget.controller.loadProject(widget.projectId);
      if (mounted) {
        setState(() => _data = data);
      }
    } catch (error) {
      if (mounted) {
        setState(() => _error = error.toString());
      }
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final data = _data;
    final detail = data?.detail;
    final project = detail?.project;
    final owner = detail?.owner ?? const <String, Object?>{};
    final ownerName =
        adminOptionalString(owner['fullName']) ?? project?.ownerName;
    final ownerAddress = adminOptionalString(owner['address']);
    final requestId = project?.requestId;
    return AdminPageContainer(
      children: [
        AdminDetailHeader(
          onBack: () => context.pop(_assignmentChanged),
          trailing: project == null
              ? null
              : AdminStatusBadge(
                  label: project.isOverdue
                      ? 'Quá hạn lịch'
                      : adminStageLabel(project.stage),
                  kind: adminStageKind(
                    project.stage,
                    isOverdue: project.isOverdue,
                  ),
                ),
        ),
        const SizedBox(height: 16),
        if (_loading && data == null)
          const AdminStateMessage(
            message: 'Đang tải hồ sơ dự án…',
            isLoading: true,
          )
        else if (_error != null && data == null)
          AdminStateMessage(message: _error!, onRetry: _load)
        else if (data != null && detail != null && project != null) ...[
          Text(
            '${ownerName?.isNotEmpty == true ? ownerName : 'Dự án'} · ${_shortId(project.projectId)}',
            style: const TextStyle(
              color: AdminDesignColors.text,
              fontSize: 25,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 12),
          _ProjectHeroCard(
            project: project,
            ownerName: ownerName,
            ownerAddress: ownerAddress,
            serviceName: adminOptionalString(owner['serviceName']),
            onChangeTechnician: requestId == null || requestId.isEmpty
                ? null
                : () => _openAssignment(requestId),
          ),
          const SizedBox(height: 20),
          const AdminSectionHeader(title: 'Nhân sự phụ trách'),
          const SizedBox(height: 9),
          AdminCard(
            child: Column(
              children: [
                _ProjectPersonRow(
                  initials: _initials(project.technicianName),
                  name: project.technicianName ?? 'Chưa phân công kỹ thuật',
                  subtitle: 'Kỹ thuật phụ trách',
                  isLast: project.saleName == null,
                ),
                if (project.saleName != null)
                  _ProjectPersonRow(
                    initials: _initials(project.saleName),
                    name: project.saleName!,
                    subtitle: 'Sale bàn giao dự án',
                    isLast: true,
                  ),
              ],
            ),
          ),
          if (detail.sites.isNotEmpty) ...[
            const SizedBox(height: 18),
            const AdminSectionHeader(title: 'Công trình'),
            const SizedBox(height: 9),
            for (final site in detail.sites) ...[
              AdminCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.location_on_outlined,
                          color: AdminDesignColors.gold,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            adminOptionalString(site['address']) ??
                                'Chưa có địa chỉ Site',
                            style: const TextStyle(
                              color: AdminDesignColors.text,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    OutlinedButton.icon(
                      onPressed: adminOptionalString(site['siteId']) == null
                          ? null
                          : () => widget.onOpenWorkflow(
                              adminOptionalString(site['siteId'])!,
                            ),
                      icon: const Icon(Icons.alt_route),
                      label: const Text('Quy trình QT-KT-01'),
                    ),
                    if (project.stage == 'COMPLETED') ...[
                      const SizedBox(height: 8),
                      OutlinedButton.icon(
                        onPressed: adminOptionalString(site['siteId']) == null
                            ? null
                            : () => _openMaintenance(
                                adminOptionalString(site['siteId'])!,
                              ),
                        icon: const Icon(Icons.build_circle_outlined),
                        label: const Text('Giao lịch bảo trì'),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 8),
            ],
          ],
          const SizedBox(height: 14),
          AdminSectionHeader(
            title: 'Hồ sơ & bằng chứng xuyên suốt',
            trailing: '${data.timeline.length} sự kiện',
          ),
          const SizedBox(height: 4),
          const Text(
            'Các mốc dưới đây là hoạt động đã được backend ghi nhận.',
            style: TextStyle(
              color: AdminDesignColors.secondaryText,
              fontSize: 11,
            ),
          ),
          const SizedBox(height: 9),
          if (data.timeline.isEmpty)
            const AdminStateMessage(
              message: 'Chưa có sự kiện được backend ghi nhận.',
            )
          else
            AdminCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  for (var index = 0; index < data.timeline.length; index++)
                    _TimelineRow(
                      event: data.timeline[index],
                      isLast: index == data.timeline.length - 1,
                    ),
                ],
              ),
            ),
          if (requestId == null || requestId.isEmpty) ...[
            const SizedBox(height: 12),
            const Text(
              'Không có yêu cầu bàn giao để mở luồng phân công.',
              style: TextStyle(
                color: AdminDesignColors.secondaryText,
                fontSize: 12,
              ),
            ),
          ],
          if (_error != null) ...[
            const SizedBox(height: 12),
            Text(
              'Làm mới thất bại: $_error',
              style: const TextStyle(color: AdminDesignColors.danger),
            ),
          ],
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              onPressed: _load,
              icon: const Icon(Icons.refresh, size: 18),
              label: const Text('Làm mới hồ sơ'),
            ),
          ),
        ],
      ],
    );
  }
}

class _AssignMaintenanceDialog extends StatefulWidget {
  const _AssignMaintenanceDialog({
    required this.controller,
    required this.siteId,
  });

  final AdminProjectsController controller;
  final String siteId;

  @override
  State<_AssignMaintenanceDialog> createState() =>
      _AssignMaintenanceDialogState();
}

class _AssignMaintenanceDialogState extends State<_AssignMaintenanceDialog> {
  List<AdminTechnicianModel> _technicians = const [];
  AdminTechnicianModel? _selected;
  bool _loading = true;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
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
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Lập lịch bảo trì'),
    content: _loading
        ? const SizedBox(
            height: 70,
            child: Center(child: CircularProgressIndicator()),
          )
        : Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (_technicians.isEmpty)
                const Text('Không có kỹ thuật đang hoạt động.')
              else
                DropdownButtonFormField<AdminTechnicianModel>(
                  initialValue: _selected,
                  decoration: const InputDecoration(labelText: 'Kỹ thuật'),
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
              const ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(Icons.event_repeat_outlined),
                title: Text('Chu kỳ cố định: hai tháng/lần'),
                subtitle: Text('Lịch kế tiếp tính từ ngày bảo trì thực tế.'),
              ),
              if (_error != null) ...[
                const SizedBox(height: 8),
                Text(_error!, style: const TextStyle(color: Colors.red)),
              ],
            ],
          ),
    actions: [
      TextButton(
        onPressed: _saving ? null : () => Navigator.pop(context, false),
        child: const Text('Đóng'),
      ),
      FilledButton(
        onPressed: _loading || _saving || _technicians.isEmpty ? null : _save,
        child: Text(_saving ? 'Đang lưu…' : 'Tạo lịch'),
      ),
    ],
  );
}

class _ProjectHeroCard extends StatelessWidget {
  const _ProjectHeroCard({
    required this.project,
    required this.ownerName,
    required this.ownerAddress,
    required this.serviceName,
    required this.onChangeTechnician,
  });

  final AdminProjectModel project;
  final String? ownerName;
  final String? ownerAddress;
  final String? serviceName;
  final VoidCallback? onChangeTechnician;

  @override
  Widget build(BuildContext context) {
    final addressParts = [
      if (ownerAddress != null && ownerAddress!.isNotEmpty) ownerAddress!,
      if (serviceName != null && serviceName!.isNotEmpty) serviceName!,
    ];
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: AdminDesignColors.darkSurface,
        borderRadius: BorderRadius.circular(22),
        boxShadow: const [
          BoxShadow(
            color: Color(0x22000000),
            blurRadius: 8,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  ownerName?.isNotEmpty == true
                      ? ownerName!
                      : 'Project ${_shortId(project.projectId)}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Text(
                adminStageLabel(project.stage),
                style: const TextStyle(
                  color: AdminDesignColors.gold,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 7),
          Text(
            addressParts.isEmpty
                ? 'Chưa có thông tin bổ sung từ server.'
                : addressParts.join(' • '),
            style: const TextStyle(
              color: Color(0xFFCACACE),
              fontSize: 12,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _ProjectHeroMetric(
                icon: Icons.location_city_outlined,
                label: '${project.siteCount} công trình',
              ),
              if (project.nextVisitAt != null)
                _ProjectHeroMetric(
                  icon: Icons.event_outlined,
                  label: adminFormatDate(project.nextVisitAt),
                ),
            ],
          ),
          const SizedBox(height: 13),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: null,
                  style: OutlinedButton.styleFrom(
                    disabledForegroundColor: const Color(0xFFB9B9BE),
                    side: const BorderSide(color: Color(0xFF656569)),
                    shape: const StadiumBorder(),
                  ),
                  icon: const Icon(Icons.lock_outline_rounded, size: 17),
                  label: const Text('Nhắc kỹ thuật'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: FilledButton(
                  onPressed: onChangeTechnician,
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFF424246),
                    foregroundColor: Colors.white,
                    shape: const StadiumBorder(),
                  ),
                  child: Text(
                    project.technicianName == null ? 'Giao thợ' : 'Đổi thợ',
                  ),
                ),
              ),
            ],
          ),
          const Padding(
            padding: EdgeInsets.only(top: 7),
            child: Text(
              'Backend chưa có API gửi nhắc kỹ thuật.',
              style: TextStyle(color: Color(0xFFFFD976), fontSize: 11),
            ),
          ),
        ],
      ),
    );
  }
}

class _ProjectHeroMetric extends StatelessWidget {
  const _ProjectHeroMetric({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
    decoration: BoxDecoration(
      color: const Color(0xFF343438),
      borderRadius: BorderRadius.circular(999),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, color: AdminDesignColors.gold, size: 15),
        const SizedBox(width: 5),
        Text(label, style: const TextStyle(color: Colors.white, fontSize: 11)),
      ],
    ),
  );
}

class _ProjectPersonRow extends StatelessWidget {
  const _ProjectPersonRow({
    required this.initials,
    required this.name,
    required this.subtitle,
    required this.isLast,
  });

  final String initials;
  final String name;
  final String subtitle;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(
        border: isLast
            ? null
            : const Border(bottom: BorderSide(color: AdminDesignColors.border)),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 19,
            backgroundColor: const Color(0xFFE8E8EB),
            child: Text(
              initials,
              style: const TextStyle(
                color: AdminDesignColors.text,
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: const TextStyle(
                    color: AdminDesignColors.text,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  subtitle,
                  style: const TextStyle(
                    color: AdminDesignColors.secondaryText,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _TimelineRow extends StatelessWidget {
  const _TimelineRow({required this.event, required this.isLast});

  final AdminProjectTimelineEventModel event;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            _timelineIcon(event.eventType),
            color: AdminDesignColors.gold,
            size: 18,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${adminFormatDate(event.occurredAt)} · ${_timelineLabel(event.eventType)}',
                  style: const TextStyle(
                    color: Color(0xFF8A5A00),
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  event.summary,
                  style: const TextStyle(
                    color: AdminDesignColors.text,
                    fontSize: 13,
                    height: 1.4,
                  ),
                ),
                if (event.actorName != null && event.actorName!.isNotEmpty) ...[
                  const SizedBox(height: 3),
                  Text(
                    event.actorName!,
                    style: const TextStyle(
                      color: AdminDesignColors.secondaryText,
                      fontSize: 11,
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (!isLast) const SizedBox.shrink(),
        ],
      ),
    );
  }
}

String _initials(String? value) {
  if (value == null || value.trim().isEmpty) {
    return '—';
  }
  final parts = value.trim().split(RegExp(r'\s+'));
  if (parts.length == 1) {
    return parts.first.characters.first.toUpperCase();
  }
  return '${parts.first.characters.first}${parts.last.characters.first}'
      .toUpperCase();
}

IconData _timelineIcon(String type) => switch (type) {
  'TECHNICIAN_ASSIGNED' => Icons.assignment_ind_outlined,
  'VISIT_SCHEDULED' => Icons.event_outlined,
  'SITE_VISIT_RECORDED' => Icons.location_on_outlined,
  'CONSTRUCTION_REPORT_CREATED' => Icons.fact_check_outlined,
  'INSTALLATION_COMPLETED' => Icons.check_circle_outline,
  _ => Icons.timeline,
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

String _shortId(String value) =>
    value.length <= 8 ? value : value.substring(value.length - 8).toUpperCase();
