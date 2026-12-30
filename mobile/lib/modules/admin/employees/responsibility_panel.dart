import 'dart:async';

import 'package:flutter/material.dart';
import 'package:metalift_mobile/design_system/design_system.dart';
import 'package:metalift_mobile/modules/shared/site_workflow_controller.dart';
import 'package:metalift_mobile/modules/shared/workspace_data.dart';

/// Quản lý chức trách nghiệp vụ trên tài khoản nhân sự bằng quyền Admin GLOBAL.
class AdminEmployeeResponsibilityPanel extends StatefulWidget {
  /// Tạo panel chức trách cho một nhân sự cụ thể.
  const AdminEmployeeResponsibilityPanel({
    required this.controller,
    required this.employeeId,
    required this.canManage,
    super.key,
  });

  final SiteWorkflowController controller;
  final String employeeId;
  final bool canManage;

  @override
  State<AdminEmployeeResponsibilityPanel> createState() =>
      _AdminEmployeeResponsibilityPanelState();
}

class _AdminEmployeeResponsibilityPanelState
    extends State<AdminEmployeeResponsibilityPanel> {
  static const _labels = <String, String>{
    'TECHNICAL_MANAGER': 'Trưởng phòng Kỹ thuật',
    'ACCOUNTING': 'Kế toán',
    'MATERIALS': 'Phụ trách vật tư',
    'MAINTENANCE': 'Phòng Bảo trì',
  };

  Set<String> _responsibilities = const {};
  String _selected = 'TECHNICAL_MANAGER';
  String? _error;
  bool _loading = true;
  bool _saving = false;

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
      final response = WorkspaceData.asMap(
        await widget.controller.read(
          'workflow.my.responsibilities',
          queryParameters: {'user_id': widget.employeeId},
        ),
      );
      final rows = response['responsibilities'];
      if (mounted) {
        setState(() {
          _responsibilities = rows is List
              ? rows
                    .map(WorkspaceData.asMap)
                    .map(
                      (row) => WorkspaceData.firstValue(row, const [
                        'responsibility',
                      ]),
                    )
                    .where((value) => value.isNotEmpty)
                    .toSet()
              : const {};
          if (_responsibilities.contains(_selected)) {
            _selected = _labels.keys.firstWhere(
              (value) => !_responsibilities.contains(value),
              orElse: () => _selected,
            );
          }
        });
      }
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _grant() async {
    await _mutate(
      () => widget.controller.submit(
        'workflow.staff.responsibilities',
        pathParameters: {'userId': widget.employeeId},
        data: {'responsibility': _selected},
      ),
    );
  }

  Future<void> _revoke(String responsibility) async {
    await _mutate(
      () => widget.controller.submit(
        'workflow.staff.responsibilities.revoke',
        pathParameters: {
          'userId': widget.employeeId,
          'responsibility': responsibility,
        },
      ),
    );
  }

  Future<void> _mutate(Future<Object?> Function() command) async {
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await command();
      await _load();
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.ml;
    final colors = theme.colors;
    return MlCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Chức trách nội bộ',
            style: theme.typography.headline.copyWith(color: colors.label),
          ),
          const SizedBox(height: MlSpacing.sm),
          if (!widget.canManage)
            Text(
              'Chỉ Admin cấp toàn hệ thống được thay đổi chức trách.',
              style: theme.typography.footnote.copyWith(
                color: colors.secondaryLabel,
              ),
            )
          else if (_loading)
            const MlLoadingState(label: 'Đang tải chức trách…')
          else if (_error != null)
            MlBanner(message: _error!, kind: MlStatusKind.error)
          else ...[
            if (_responsibilities.isEmpty)
              Text(
                'Chưa được cấp chức trách nghiệp vụ.',
                style: theme.typography.footnote.copyWith(
                  color: colors.secondaryLabel,
                ),
              )
            else
              MlInsetGroup(
                children: [
                  for (final responsibility in _responsibilities)
                    MlListRow(
                      title: _labels[responsibility] ?? responsibility,
                      leading: Icon(
                        Icons.verified_user_outlined,
                        color: colors.accent,
                        size: 20,
                      ),
                      showChevron: false,
                      trailing: IconButton(
                        tooltip: 'Thu hồi chức trách',
                        onPressed: _saving
                            ? null
                            : () => _revoke(responsibility),
                        icon: Icon(
                          Icons.remove_circle_outline_rounded,
                          color: colors.error,
                          size: 20,
                        ),
                      ),
                    ),
                ],
              ),
            const SizedBox(height: MlSpacing.md),
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<String>(
                    initialValue: _selected,
                    dropdownColor: colors.surface,
                    decoration: const InputDecoration(labelText: 'Chức trách'),
                    items: [
                      for (final entry in _labels.entries)
                        DropdownMenuItem(
                          value: entry.key,
                          child: Text(entry.value),
                        ),
                    ],
                    onChanged: _saving
                        ? null
                        : (value) =>
                              setState(() => _selected = value ?? _selected),
                  ),
                ),
                const SizedBox(width: 8),
                MlButton(
                  label: 'Cấp',
                  isBusy: _saving,
                  onPressed: _responsibilities.length == _labels.length
                      ? null
                      : _grant,
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
