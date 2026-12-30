import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:metalift_mobile/design_system/design_system.dart';
import 'package:metalift_mobile/modules/admin/admin_models.dart';
import 'package:metalift_mobile/modules/admin/assignment/controller.dart';

/// Màn xem hồ sơ bàn giao, chọn mẫu lắp đặt và phân công Kỹ thuật viên.
class AdminAssignmentScreen extends StatefulWidget {
  /// Tạo màn phân công kỹ thuật.
  const AdminAssignmentScreen({
    required this.controller,
    required this.requestId,
    super.key,
  });

  final AdminAssignmentController controller;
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
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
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
        () => _error =
            'Kỹ thuật này đang phụ trách dự án. Hãy chọn người khác để thay thế.',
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
      if (mounted) context.pop(true);
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.ml.colors;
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

    return MlPageScaffold(
      title: 'Phân công kỹ thuật',
      subtitle: request?.saleName == null
          ? 'Chọn kỹ thuật viên và mẫu checklist lắp đặt phù hợp.'
          : 'Hồ sơ bàn giao từ Sale ${request!.saleName}.',
      onBack: () => context.pop(),
      stickyBottom: data == null || request == null
          ? null
          : MlGlassSurface(
              variant: MlGlassVariant.text,
              borderRadius: MlShapes.pillRadius,
              padding: const EdgeInsets.all(6),
              child: MlButton(
                label: isReplacement
                    ? 'Xác nhận thay đổi kỹ thuật'
                    : 'Xác nhận phân công',
                icon: Icons.check_circle_outline_rounded,
                isBusy: _submitting,
                expand: true,
                onPressed: alreadyAssigned ? null : _submit,
              ),
            ),
      children: [
        if (_loading && data == null)
          const MlLoadingState(label: 'Đang tải hồ sơ bàn giao…')
        else if (_error != null && data == null)
          MlErrorState(message: _error!, onRetry: _load)
        else if (data != null && request != null) ...[
          MlHeroCard(
            eyebrow: request.saleName == null
                ? 'Hồ sơ bàn giao'
                : 'Hồ sơ từ Sale ${request.saleName}',
            title: request.ownerName.isEmpty
                ? 'Chủ nhà chưa cập nhật'
                : request.ownerName,
            subtitle: [
              if (serviceName != null && serviceName.isNotEmpty) serviceName,
              if (phone != null && phone.isNotEmpty) phone,
              if (request.address.isNotEmpty) request.address,
              if (notes != null && notes.isNotEmpty) notes,
            ].join('\n'),
            trailing: MlStatusBadge(
              label: request.status == 'ASSIGNED' ? 'Đã phân công' : 'Chờ thợ',
              kind: request.status == 'ASSIGNED'
                  ? MlStatusKind.success
                  : MlStatusKind.warning,
            ),
          ),
          if (request.activeTechnicianId == null) ...[
            const SizedBox(height: MlSpacing.lg),
            const MlSectionHeader('Mẫu checklist lắp đặt'),
            if (data.templates.isEmpty)
              const MlBanner(
                message:
                    'Chưa có mẫu lắp đặt hoạt động. Bạn vẫn có thể phân công Kỹ thuật; checklist lắp đặt chưa khả dụng.',
                kind: MlStatusKind.info,
              )
            else
              MlCard(
                padding: const EdgeInsets.all(MlSpacing.md),
                child: DropdownButtonFormField<String>(
                  key: ValueKey(data),
                  initialValue: _template,
                  dropdownColor: colors.surface,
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
              ),
          ],
          const SizedBox(height: MlSpacing.xl),
          MlSectionHeader(
            'Chọn kỹ thuật phụ trách',
            trailingText: '${data.technicians.length} người',
          ),
          if (data.technicians.isEmpty)
            const MlEmptyState(
              title: 'Chưa có kỹ thuật khả dụng',
              message: 'Không có kỹ thuật viên đang hoạt động để phân công.',
              icon: Icons.engineering_outlined,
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
              const SizedBox(height: MlSpacing.sm),
            ],
          if (isReplacement) ...[
            const SizedBox(height: MlSpacing.md),
            MlCard(
              child: MlTextField(
                controller: _reasonController,
                label: 'Lý do thay đổi kỹ thuật *',
                hint: 'Nhập lý do để lưu vào lịch sử phân công',
                minLines: 2,
                maxLines: 4,
              ),
            ),
          ],
          if (_error != null) ...[
            const SizedBox(height: MlSpacing.md),
            MlBanner(message: _error!, kind: MlStatusKind.error),
          ],
        ],
      ],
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
    final theme = context.ml;
    final colors = theme.colors;
    final average = technician.feedbackAverage;
    final subtitle = [
      if (average != null) '${average.toStringAsFixed(1)}★',
      '${technician.activeProjectCount} dự án',
      if (technician.overdueVisitCount > 0)
        '${technician.overdueVisitCount} lịch quá hạn'
      else
        '${technician.upcomingVisitCount} lịch sắp tới',
    ].join(' • ');

    return MlCard(
      onTap: onTap,
      backgroundColor: isSelected
          ? Color.alphaBlend(colors.accentSoft, colors.surface)
          : null,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      child: Row(
        children: [
          MlAvatar(
            initials: MlAvatar.initialsFrom(technician.displayName),
            size: 40,
            backgroundColor: isSelected ? colors.accent : null,
            foregroundColor: isSelected ? colors.onAccent : null,
          ),
          const SizedBox(width: MlSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  technician.displayName,
                  style: theme.typography.subheadEmphasized.copyWith(
                    color: colors.label,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.typography.caption1.copyWith(
                    color: technician.overdueVisitCount > 0
                        ? colors.warning
                        : colors.secondaryLabel,
                  ),
                ),
              ],
            ),
          ),
          Icon(
            isSelected
                ? Icons.check_circle_rounded
                : Icons.radio_button_unchecked_rounded,
            color: isSelected ? colors.accent : colors.tertiaryLabel,
            size: 22,
          ),
        ],
      ),
    );
  }
}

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
