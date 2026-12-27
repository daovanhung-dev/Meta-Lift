import 'package:flutter/material.dart';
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

/// Nạp quyền, chờ API ghi xong và chỉ sau đó cập nhật danh sách hiển thị.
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
    _load();
  }

  /// Tải chức trách hiện hành theo userId của hồ sơ Admin.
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

  /// Cấp hoặc khôi phục một chức trách bằng endpoint Admin.
  Future<void> _grant() async {
    await _mutate(
      () => widget.controller.submit(
        'workflow.staff.responsibilities',
        pathParameters: {'userId': widget.employeeId},
        data: {'responsibility': _selected},
      ),
    );
  }

  /// Thu hồi chức trách và giữ sự kiện kiểm toán ở backend.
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

  /// Chạy một lệnh rồi tải lại danh sách từ nguồn dữ liệu chuẩn.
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
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Chức trách nội bộ',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          if (!widget.canManage)
            const Text('Chỉ Admin GLOBAL được thay đổi chức trách.')
          else if (_loading)
            const LinearProgressIndicator()
          else if (_error != null)
            Text(
              _error!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            )
          else ...[
            if (_responsibilities.isEmpty)
              const Text('Chưa được cấp chức trách nghiệp vụ.')
            else
              for (final responsibility in _responsibilities)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(_labels[responsibility] ?? responsibility),
                  trailing: IconButton(
                    tooltip: 'Thu hồi chức trách',
                    onPressed: _saving ? null : () => _revoke(responsibility),
                    icon: const Icon(Icons.remove_circle_outline),
                  ),
                ),
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<String>(
                    initialValue: _selected,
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
                FilledButton(
                  onPressed:
                      _saving || _responsibilities.length == _labels.length
                      ? null
                      : _grant,
                  child: const Text('Cấp'),
                ),
              ],
            ),
          ],
        ],
      ),
    ),
  );
}
