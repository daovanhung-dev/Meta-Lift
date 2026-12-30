import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:metalift_mobile/modules/admin/admin_models.dart';
import 'package:metalift_mobile/modules/admin/assignment/controller.dart';
import 'package:metalift_mobile/modules/admin/shared/widgets.dart';

/// Màn xem hồ sơ bàn giao, chọn Kỹ thuật và gửi lệnh phân công.
class AdminAssignmentScreen extends StatefulWidget {
  /// Tạo màn phân công kỹ thuật.
  const AdminAssignmentScreen({
    required this.controller,
    required this.requestId,
    super.key,
  });

  /// Controller API Admin.
  final AdminAssignmentController controller;

  /// ID request bàn giao.
  final String requestId;

  @override
  State<AdminAssignmentScreen> createState() => _AdminAssignmentScreenState();
}

class _AdminAssignmentScreenState extends State<AdminAssignmentScreen> {
  final _reasonController = TextEditingController();
  AdminAssignmentPageData? _data;
  String? _selectedTechnicianId;
  String? _template;
  String? _error;
  bool _loading = true;
  bool _submitting = false;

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
      final data = await widget.controller.loadAssignment(widget.requestId);
      if (mounted) {
        setState(() {
          _data = data;
          _template = data.templates.length == 1
              ? data.templates.first['templateId'].toString()
              : null;
          _selectedTechnicianId ??= data.request.activeTechnicianId;
        });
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

  Future<void> _submit() async {
    final data = _data;
    final technicianId = _selectedTechnicianId;
    if (data == null || technicianId == null) {
      setState(
        () => _error = 'Hãy chọn kỹ thuật phụ trách trước khi xác nhận.',
      );
      return;
    }
    final activeTechnicianId = data.request.activeTechnicianId;
    if (activeTechnicianId != null && activeTechnicianId == technicianId) {
      setState(
        () => _error = 'Kỹ thuật này đang phụ trách dự án. Hãy chọn người khác để thay thế.',
      );
      return;
    }
    final isReplacement = activeTechnicianId != null;
    final reason = _reasonController.text.trim();
    if (isReplacement && reason.isEmpty) {
      setState(
        () => _error = 'Cần nhập lý do khi thay đổi kỹ thuật phụ trách.',
      );
      return;
    }
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      await widget.controller.assignTechnician(
        requestId: widget.requestId,
        technicianId: technicianId,
        reason: isReplacement ? reason : null,
        templateId: isReplacement ? null : _template,
      );
      if (mounted) {
        context.pop(true);
      }
    } catch (error) {
      if (mounted) {
        setState(() => _error = error.toString());
      }
    } finally {
      if (mounted) {
        setState(() => _submitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final data = _data;
    final request = data?.request;
    final owner = request?.ownerDetails ?? const <String, Object?>{};
    final phone = adminOptionalString(owner['phone']);
    final notes = adminOptionalString(owner['notes']);
    final serviceName = adminOptionalString(owner['serviceName']);
    final isReplacement =
        request?.activeTechnicianId != null &&
        _selectedTechnicianId != request?.activeTechnicianId;
    final alreadyAssigned =
        request?.activeTechnicianId != null &&
        _selectedTechnicianId == request?.activeTechnicianId;
    return Scaffold(
      backgroundColor: AdminDesignColors.background,
      body: AdminPageContainer(
        children: [
          AdminDetailHeader(
            onBack: () => context.pop(),
            trailing: request == null
                ? null
                : Text(
                    _shortId(request.projectId),
                    style: const TextStyle(
                      color: Color(0xFF9A6800),
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
          ),
          if (data != null && request?.activeTechnicianId == null) ...[
            if (data.templates.isEmpty)
              const AdminCard(
                child: Row(
                  children: [
                    Icon(
                      Icons.info_outline_rounded,
                      color: AdminDesignColors.blue,
                    ),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Chưa có mẫu lắp đặt hoạt động. Bạn vẫn có thể phân công Kỹ thuật; checklist lắp đặt chưa khả dụng.',
                        style: TextStyle(
                          color: AdminDesignColors.secondaryText,
                        ),
                      ),
                    ),
                  ],
                ),
              )
            else
              DropdownButtonFormField<String>(
                key: ValueKey(data),
                initialValue: _template,
                decoration: const InputDecoration(labelText: 'Mẫu lắp đặt'),
                items: [
                  for (final row in data.templates)
                    DropdownMenuItem(
                      value: row['templateId'].toString(),
                      child: Text(_templateLabel(row)),
                    ),
                ],
                onChanged: (value) => setState(() => _template = value),
              ),
          ],
          const SizedBox(height: 12),
          const Text(
            'Phân công kỹ thuật',
            style: TextStyle(
              color: AdminDesignColors.text,
              fontSize: 27,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 12),
          if (_loading && data == null)
            const AdminStateMessage(
              message: 'Đang tải hồ sơ bàn giao…',
              isLoading: true,
            )
          else if (_error != null && data == null)
            AdminStateMessage(message: _error!, onRetry: _load)
          else if (data != null && request != null) ...[
            _AssignmentProjectCard(
              request: request,
              phone: phone,
              serviceName: serviceName,
              notes: notes,
            ),
            const SizedBox(height: 20),
            AdminSectionHeader(
              title: 'Chọn kỹ thuật phụ trách',
              trailing: '${data.technicians.length} người',
            ),
            const SizedBox(height: 9),
            if (data.technicians.isEmpty)
              const AdminStateMessage(
                message: 'Không có kỹ thuật đang hoạt động để chọn.',
              )
            else
              for (final technician in data.technicians) ...[
                _TechnicianChoiceCard(
                  technician: technician,
                  isSelected: technician.technicianId == _selectedTechnicianId,
                  onTap: () => setState(
                    () => _selectedTechnicianId = technician.technicianId,
                  ),
                ),
                const SizedBox(height: 8),
              ],
            if (isReplacement) ...[
              const SizedBox(height: 9),
              TextField(
                controller: _reasonController,
                minLines: 2,
                maxLines: 4,
                decoration: InputDecoration(
                  labelText: 'Lý do thay đổi kỹ thuật *',
                  hintText: 'Nhập lý do để lưu vào lịch sử phân công',
                  filled: true,
                  fillColor: AdminDesignColors.surface,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(
                      color: AdminDesignColors.border,
                    ),
                  ),
                ),
              ),
            ],
            const SizedBox(height: 16),
            const AdminSectionHeader(title: 'Lịch khảo sát đầu tiên'),
            const SizedBox(height: 8),
            const AdminCard(
              child: Row(
                children: [
                  Icon(
                    Icons.lock_outline_rounded,
                    color: AdminDesignColors.secondaryText,
                  ),
                  SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Đặt lịch khảo sát',
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                        Text(
                          'API phân công chưa nhận thời gian khảo sát.',
                          style: TextStyle(
                            color: AdminDesignColors.secondaryText,
                            fontSize: 11,
                            height: 1.3,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(Icons.lock_outline_rounded, size: 17),
                ],
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 10),
              Text(
                _error!,
                style: const TextStyle(
                  color: AdminDesignColors.danger,
                  fontSize: 12,
                ),
              ),
            ],
            const SizedBox(height: 14),
          ],
        ],
      ),
      bottomNavigationBar: data == null || request == null
          ? null
          : SafeArea(
              top: false,
              child: Container(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
                decoration: const BoxDecoration(
                  color: AdminDesignColors.surface,
                  border: Border(
                    top: BorderSide(color: AdminDesignColors.border),
                  ),
                ),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 568),
                  child: AdminPrimaryButton(
                    label: isReplacement
                        ? 'Xác nhận thay đổi kỹ thuật'
                        : 'Xác nhận phân công',
                    onPressed: alreadyAssigned ? null : _submit,
                    icon: Icons.check_circle_outline,
                    isLoading: _submitting,
                  ),
                ),
              ),
            ),
    );
  }
}

class _AssignmentProjectCard extends StatelessWidget {
  const _AssignmentProjectCard({
    required this.request,
    required this.phone,
    required this.serviceName,
    required this.notes,
  });

  final AdminProjectRequestModel request;
  final String? phone;
  final String? serviceName;
  final String? notes;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: AdminDesignColors.darkSurface,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  request.saleName == null
                      ? 'Hồ sơ bàn giao'
                      : 'Hồ sơ từ Sale ${request.saleName}',
                  style: const TextStyle(
                    color: AdminDesignColors.gold,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              AdminStatusBadge(
                label: request.status == 'ASSIGNED'
                    ? 'Đã phân công'
                    : 'Chờ thợ',
                kind: request.status == 'ASSIGNED'
                    ? AdminStatusKind.success
                    : AdminStatusKind.warning,
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            request.ownerName.isEmpty
                ? 'Chủ nhà chưa cập nhật'
                : request.ownerName,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 17,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            [
              if (serviceName != null && serviceName!.isNotEmpty) serviceName!,
              'Project ${_shortId(request.projectId)}',
            ].join(' • '),
            style: const TextStyle(color: Color(0xFFD1D1D4), fontSize: 12),
          ),
          const SizedBox(height: 11),
          Text(
            [
              if (phone != null && phone!.isNotEmpty) phone!,
              if (request.address.isNotEmpty) request.address,
            ].join('\n'),
            style: const TextStyle(
              color: Color(0xFFD1D1D4),
              fontSize: 12,
              height: 1.5,
            ),
          ),
          if (notes != null && notes!.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              notes!,
              style: const TextStyle(
                color: Color(0xFFD1D1D4),
                fontSize: 12,
                height: 1.4,
              ),
            ),
          ],
        ],
      ),
    );
  }

}

class _TechnicianChoiceCard extends StatelessWidget {
  const _TechnicianChoiceCard({
    required this.technician,
    required this.isSelected,
    required this.onTap,
  });

  final AdminTechnicianModel technician;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final average = technician.feedbackAverage;
    final subtitle = [
      if (average != null) '${average.toStringAsFixed(1)}★',
      '${technician.activeProjectCount} dự án',
      if (technician.overdueVisitCount > 0)
        '${technician.overdueVisitCount} lịch quá hạn'
      else
        '${technician.upcomingVisitCount} lịch sắp tới',
    ].join(' • ');
    return AdminCard(
      onTap: onTap,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      child: Row(
        children: [
          CircleAvatar(
            radius: 18,
            backgroundColor: isSelected
                ? AdminDesignColors.darkSurface
                : const Color(0xFFE8E8EB),
            child: Text(
              _initials(technician.displayName),
              style: TextStyle(
                color: isSelected
                    ? AdminDesignColors.gold
                    : AdminDesignColors.text,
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
                  technician.displayName,
                  style: const TextStyle(
                    color: AdminDesignColors.text,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AdminDesignColors.secondaryText,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
          Icon(
            isSelected ? Icons.radio_button_checked : Icons.radio_button_off,
            color: isSelected
                ? AdminDesignColors.text
                : AdminDesignColors.secondaryText,
          ),
        ],
      ),
    );
  }
}

String _initials(String value) {
  final parts = value.trim().split(RegExp(r'\s+'));
  if (parts.isEmpty || parts.first.isEmpty) {
    return '—';
  }
  if (parts.length == 1) {
    return parts.first.characters.first.toUpperCase();
  }
  return '${parts.first.characters.first}${parts.last.characters.first}'
      .toUpperCase();
}

String _shortId(String value) =>
    value.length <= 8 ? value : value.substring(value.length - 8).toUpperCase();

String _templateLabel(Map<String, Object?> row) {
  final shaftType = row['shaftType']?.toString();
  final displayName = switch (shaftType) {
    'GLASS' => 'Thang kính',
    'MASONRY' => 'Thang hố gạch',
    _ => shaftType ?? 'Mẫu lắp đặt',
  };
  final version = row['version']?.toString();
  return version == null || version.isEmpty
      ? displayName
      : '$displayName · v$version';
}
